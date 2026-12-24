# Phase 3B (1.3.0.9001): Bayesian layer behind the frozen API.
# No public API is added here: every helper is dot-prefixed and
# unexported. The layer makes prior meaning explicit per engine
# (a declared prior component an engine cannot honour is a named
# error, never a silent no-op), computes HDI / probability of
# direction / ROPE from posterior draws or INLA marginals with
# Monte Carlo standard errors where draws exist, and extracts
# mandatory sampling diagnostics (R-hat / ESS / divergences /
# treedepth / BFMI for Stan engines, post-burn-in ESS for the
# single-chain engines, DIC/WAIC/CPO for INLA). Posterior
# quantities are always labelled as posterior; ensemble-frequency
# quantities live in R/decision-conformal.R and are never merged
# with them.

# ---- Prior declaration bookkeeping -----------------------------------

.gs_prior_options <- function(priors) {
  opts <- priors@options %||% list()
  if (!is.list(opts) ||
      (length(opts) && (is.null(names(opts)) || any(!nzchar(names(opts))))))
    .gs_abort("`prior_spec(options = )` must be a named list.",
              "agrigeostat_error_prior")
  allowed <- c("allow_ignored_priors", "sigma_prob")
  unknown <- setdiff(names(opts), allowed)
  if (length(unknown))
    .gs_abort(sprintf(
      "Unknown prior_spec option(s): %s. Declared options are %s; unknown options are refused instead of being silently ignored.",
      paste(unknown, collapse = ", "),
      paste(allowed, collapse = ", ")), "agrigeostat_error_prior")
  if (!is.null(opts$allow_ignored_priors) &&
      (!is.logical(opts$allow_ignored_priors) ||
       length(opts$allow_ignored_priors) != 1L ||
       is.na(opts$allow_ignored_priors)))
    .gs_abort("`options$allow_ignored_priors` must be TRUE or FALSE.",
              "agrigeostat_error_prior")
  if (!is.null(opts$sigma_prob)) {
    sp <- as.numeric(opts$sigma_prob)
    if (length(sp) != 1L || !is.finite(sp) || sp <= 0 || sp >= 1)
      .gs_abort("`options$sigma_prob` must lie in (0, 1): it is P(sigma > declared sigma) for PC-prior engines.",
                "agrigeostat_error_prior")
    opts$sigma_prob <- sp
  }
  opts
}

# Which components did the user declare explicitly, and which only
# exist because reference = TRUE scaled them from the data?
.gs_prior_declared <- function(priors) {
  explicit <- character()
  if (!is.null(priors@range)) explicit <- c(explicit, "range")
  if (length(priors@sigma)) explicit <- c(explicit, "sigma")
  if (length(priors@nugget)) explicit <- c(explicit, "nugget")
  if (length(priors@fixed)) explicit <- c(explicit, "fixed")
  opts <- .gs_prior_options(priors)
  if (!is.null(opts$sigma_prob)) explicit <- c(explicit, "sigma_prob")
  # A range probability other than the 0.05 default is an explicit
  # declaration of P(range < value); engines that cannot use it
  # must say so.
  if (!is.null(priors@range) &&
      is.finite(priors@range$prob %||% NA_real_) &&
      abs(priors@range$prob - 0.05) > 1e-12)
    explicit <- c(explicit, "range_prob")
  list(explicit = explicit, reference = isTRUE(priors@reference),
       options = opts)
}

# Translation table: one row per prior component, with the exact
# meaning the selected engine gives it. status is one of
# "translated" (engine prior is the declared statement),
# "approximate_translation" (declared scale reused in a different
# parametrisation, meaning stated), "engine_default" (component
# absent and no reference preset: the engine default applies and
# is named), "ignored" (declared but the engine cannot use it).
.gs_prior_translation <- function(engine, priors, resolved,
                                  family_name = "gaussian") {
  decl <- .gs_prior_declared(priors)
  explicit <- decl$explicit
  sigma_prob <- decl$options$sigma_prob %||% 0.05
  has <- list(
    range = !is.null(resolved$range),
    sigma = length(resolved$sigma) > 0L,
    nugget = length(resolved$nugget) > 0L,
    fixed = length(resolved$fixed) > 0L)
  origin <- function(comp) {
    if (comp %in% explicit) "user_declared"
    else if (isTRUE(has[[comp]])) "reference_data_scaled"
    else "absent"
  }
  row <- function(component, status, meaning) {
    data.frame(component = component, origin = origin(component),
               status = status, meaning = meaning,
               stringsAsFactors = FALSE)
  }
  gauss <- identical(family_name, "gaussian")
  rows <- switch(engine,
    "inla-spde" = list(
      row("range", if (has$range) "translated" else "ignored",
          if (has$range) sprintf(
            "PC prior on practical range: P(range < %g) = %g (coordinate units)",
            resolved$range$value, resolved$range$prob)
          else "INLA-SPDE requires a range prior; none declared"),
      row("sigma", if (has$sigma) "translated" else "ignored",
          if (has$sigma) sprintf(
            "PC prior on marginal SD: P(sigma > %g) = %g (response units)",
            resolved$sigma, sigma_prob)
          else "INLA-SPDE requires a sigma prior; none declared"),
      row("nugget",
          if (!has$nugget) "engine_default"
          else if (gauss) "translated" else "ignored",
          if (!has$nugget)
            "INLA default prior on Gaussian observation precision"
          else if (gauss) sprintf(
            "PC prior on observation SD: P(nugget SD > %g) = 0.05",
            resolved$nugget)
          else "nugget prior applies to the Gaussian observation SD only; this family has no such component in the adapter"),
      row("fixed",
          if (has$fixed) "translated" else "engine_default",
          if (has$fixed) sprintf(
            "normal(0, %g) on every fixed effect including the intercept (not scaled by covariate units)",
            resolved$fixed)
          else "INLA default fixed-effect prior (mean 0, precision 0)")),
    "brms" = list(
      row("range",
          if (has$range) "approximate_translation" else "engine_default",
          if (has$range) sprintf(
            "lognormal(log(%g), 0.5) on the GP length scale `lscale`; this is NOT the practical range and the declared P(range < value) is not used",
            resolved$range$value)
          else "brms default prior on GP length scale `lscale`"),
      row("sigma",
          if (has$sigma) "approximate_translation" else "engine_default",
          if (has$sigma) sprintf(
            "normal(0, %g) truncated at 0 (half-normal) on GP marginal SD `sdgp`",
            resolved$sigma)
          else "brms default prior on GP marginal SD `sdgp`"),
      row("nugget",
          if (!has$nugget) "engine_default"
          else if (gauss) "approximate_translation" else "ignored",
          if (!has$nugget) "brms default prior on residual SD `sigma`"
          else if (gauss) sprintf(
            "normal(0, %g) truncated at 0 (half-normal) on residual SD `sigma`",
            resolved$nugget)
          else "nugget prior applies to the Gaussian residual SD only; this family has no such component in the adapter"),
      row("fixed",
          if (has$fixed) "translated" else "engine_default",
          if (has$fixed) sprintf(
            "normal(0, %g) on slopes (`b`) and intercept (not scaled by covariate units)",
            resolved$fixed)
          else "brms default priors on slopes and intercept")),
    "spbayes" = list(
      row("range", if (has$range) "ignored" else "engine_default",
          "spBayes adapter uses a uniform prior on the decay phi derived from the observed distance range; the declared range prior is not used"),
      row("sigma",
          if (has$sigma) "approximate_translation" else "engine_default",
          if (has$sigma) sprintf(
            "inverse-gamma(2, %g) on spatial variance sigma.sq (prior mean = %g, i.e. declared sigma squared)",
            resolved$sigma^2, resolved$sigma^2)
          else "inverse-gamma(2, 0.7 * var(y)) on sigma.sq (data-scaled adapter default)"),
      row("nugget",
          if (has$nugget) "approximate_translation" else "engine_default",
          if (has$nugget) sprintf(
            "inverse-gamma(2, %g) on nugget variance tau.sq (prior mean = declared nugget squared)",
            resolved$nugget^2)
          else "inverse-gamma(2, 0.3 * var(y)) on tau.sq (data-scaled adapter default)"),
      row("fixed",
          if (has$fixed) "translated" else "engine_default",
          if (has$fixed) sprintf(
            "normal(0, %g^2 I) on regression coefficients (not scaled by covariate units)",
            resolved$fixed)
          else "normal(0, 10^2 I) on regression coefficients (adapter default)")),
    "sptimer" = list(
      row("range", if (has$range) "ignored" else "engine_default",
          "spTimer adapter uses engine-default priors; the declared range prior is not used"),
      row("sigma", if (has$sigma) "ignored" else "engine_default",
          "spTimer adapter uses engine-default priors; the declared sigma prior is not used"),
      row("nugget", if (has$nugget) "ignored" else "engine_default",
          "spTimer adapter uses engine-default priors; the declared nugget prior is not used"),
      row("fixed", if (has$fixed) "ignored" else "engine_default",
          "spTimer adapter uses engine-default priors; the declared fixed-effect prior is not used")),
    "sdmTMB" = list(
      row("range",
          if (has$range && has$sigma) "translated"
          else if (has$range) "ignored" else "engine_default",
          if (has$range && has$sigma) sprintf(
            "joint PC prior pc_matern: P(range < %g) = %g with P(sigma > %g) = %g",
            resolved$range$value, resolved$range$prob,
            resolved$sigma, sigma_prob)
          else if (has$range)
            "pc_matern is joint in (range, sigma); a range prior without a sigma prior cannot be honoured and would fall back to the sdmTMB default"
          else "sdmTMB default pc_matern prior"),
      row("sigma",
          if (has$range && has$sigma) "translated"
          else if (has$sigma) "ignored" else "engine_default",
          if (has$range && has$sigma) sprintf(
            "joint PC prior pc_matern: P(sigma > %g) = %g with P(range < %g) = %g",
            resolved$sigma, sigma_prob,
            resolved$range$value, resolved$range$prob)
          else if (has$sigma)
            "pc_matern is joint in (range, sigma); a sigma prior without a range prior cannot be honoured and would fall back to the sdmTMB default"
          else "sdmTMB default pc_matern prior"),
      row("nugget", if (has$nugget) "ignored" else "engine_default",
          "sdmTMB adapter has no nugget prior component; observation variance follows the family/engine default"),
      row("fixed",
          if (has$fixed) "translated" else "engine_default",
          if (has$fixed) sprintf(
            "normal(0, %g) on fixed effects (not scaled by covariate units)",
            resolved$fixed)
          else "sdmTMB default (flat) fixed-effect prior")),
    .gs_abort(sprintf("Unknown Bayesian engine '%s'.", engine),
              "agrigeostat_error_bayes"))
  tab <- do.call(rbind, rows)
  # Sub-declarations that only some engines can honour.
  extra <- list()
  if ("range_prob" %in% explicit && !engine %in% c("inla-spde", "sdmTMB"))
    extra[[length(extra) + 1L]] <- data.frame(
      component = "range_prob", origin = "user_declared",
      status = "ignored",
      meaning = sprintf(
        "declared P(range < %g) = %g is not used by engine '%s'",
        resolved$range$value, resolved$range$prob, engine),
      stringsAsFactors = FALSE)
  if ("sigma_prob" %in% explicit && !engine %in% c("inla-spde", "sdmTMB"))
    extra[[length(extra) + 1L]] <- data.frame(
      component = "sigma_prob", origin = "user_declared",
      status = "ignored",
      meaning = sprintf(
        "declared P(sigma > declared sigma) = %g is a PC-prior statement; engine '%s' has no such component",
        sigma_prob, engine),
      stringsAsFactors = FALSE)
  if (length(extra)) tab <- rbind(tab, do.call(rbind, extra))
  rownames(tab) <- NULL
  tab
}

# Enforce the translation table: an explicitly declared component
# the engine ignores is a named error unless the user declared
# allow_ignored_priors = TRUE (then a named warning, recorded).
# Reference-preset components the engine ignores warn by name.
# The reference preset itself is data-scaled (empirical): that
# double use is declared with a warning on every fit that uses it.
.gs_prior_enforce <- function(engine, priors, resolved,
                              family_name = "gaussian") {
  tab <- .gs_prior_translation(engine, priors, resolved, family_name)
  decl <- .gs_prior_declared(priors)
  allow <- isTRUE(decl$options$allow_ignored_priors)
  ignored <- tab[tab$status == "ignored", , drop = FALSE]
  explicit_ignored <- ignored[ignored$origin == "user_declared", ,
                              drop = FALSE]
  reference_ignored <- ignored[ignored$origin == "reference_data_scaled", ,
                               drop = FALSE]
  if (nrow(explicit_ignored) && !allow)
    .gs_abort(sprintf(
      "Prior component(s) %s declared in prior_spec() would be ignored by engine '%s' (%s). Refusing to fit with a silently ignored prior: remove the component(s), choose an engine that honours them, or declare prior_spec(..., options = list(allow_ignored_priors = TRUE)) to proceed with the engine defaults recorded in the provenance.",
      paste(explicit_ignored$component, collapse = ", "), engine,
      paste(explicit_ignored$meaning, collapse = "; ")),
      "agrigeostat_error_prior_ignored")
  if (nrow(explicit_ignored) && allow)
    .gs_warn(sprintf(
      "Prior component(s) %s are IGNORED by engine '%s' and allow_ignored_priors = TRUE was declared: %s. The fit uses engine defaults for these components; this is recorded in provenance$prior_translation.",
      paste(explicit_ignored$component, collapse = ", "), engine,
      paste(explicit_ignored$meaning, collapse = "; ")),
      "agrigeostat_warning_prior_ignored")
  if (nrow(reference_ignored))
    .gs_warn(sprintf(
      "Reference-preset prior component(s) %s cannot be honoured by engine '%s' and are ignored: %s. Declare the components explicitly (with allow_ignored_priors = TRUE if intended) or use an engine that honours them.",
      paste(reference_ignored$component, collapse = ", "), engine,
      paste(reference_ignored$meaning, collapse = "; ")),
      "agrigeostat_warning_prior_ignored")
  if (isTRUE(priors@reference))
    .gs_warn(
      "prior_spec(reference = TRUE) is a data-scaled empirical preset (range = span/3 with P(range < span/3) = 0.05, sigma = sd(y), nugget = sd(y)/2, fixed = 2.5*sd(y), for components not declared explicitly): the data inform the prior, so posterior statements are not prior-independent. Declare components explicitly for a prior that does not use the response.",
      "agrigeostat_warning_prior_reference")
  tab
}

# ---- Bayesian input validation (before any engine is required) ------

.gs_bayes_dots_allowed <- function(engine) {
  switch(engine,
    "inla-spde" = character(),
    "brms" = c("approx", "k", "gp_cov", "chains", "iter", "warmup",
               "cores", "control", "backend"),
    "spbayes" = c("n_samples", "burnin", "cov_model"),
    "sptimer" = c("model", "n_samples", "burnin", "report",
                  "distance_method", "cov_fnc", "knots.coords"),
    "sdmTMB" = c("iter", "chains", "warmup", "control"),
    character())
}

.gs_bayes_validate <- function(data, response, covariates, engine,
                               family, mesh, time, dots) {
  fam <- .gs_bayes_family_name(family)
  unknown <- setdiff(names(dots), .gs_bayes_dots_allowed(engine))
  if (length(unknown))
    .gs_abort(sprintf(
      "Unknown gs_bayes() argument(s) for engine '%s': %s. Declared engine arguments are %s; unknown arguments are refused instead of being silently ignored.",
      engine, paste(unknown, collapse = ", "),
      if (length(.gs_bayes_dots_allowed(engine)))
        paste(.gs_bayes_dots_allowed(engine), collapse = ", ")
      else "(none)"), "agrigeostat_error_bayes")
  if (!is.null(mesh) && !engine %in% c("inla-spde", "sdmTMB"))
    .gs_abort(sprintf(
      "`mesh` has no effect for engine '%s' (only inla-spde/sdmTMB use an SPDE mesh); refusing to ignore it silently.",
      engine), "agrigeostat_error_bayes")
  if (!is.null(mesh) && !.gs_is_s7(mesh, MeshSpec))
    .gs_abort("`mesh` must be created by mesh_auto().",
              "agrigeostat_error_mesh")
  if (!is.null(time) && engine != "sptimer")
    .gs_abort(sprintf(
      "`time` has no effect for engine '%s' (only sptimer is space-time in this adapter); refusing to ignore it silently.",
      engine), "agrigeostat_error_bayes")
  y <- data[[response]]
  if (!is.numeric(y))
    .gs_abort(sprintf("Response `%s` must be numeric for gs_bayes().",
                      response), "agrigeostat_error_bayes")
  if (any(!is.finite(y)))
    .gs_abort(sprintf(
      "Response `%s` contains %d missing/non-finite value(s). Bayesian adapters here refuse NA responses (including INLA, where NA is technically allowed) so the estimand is the same across engines; remove or impute them explicitly.",
      response, sum(!is.finite(y))), "agrigeostat_error_bayes")
  if (fam == "binomial" && any(!y %in% c(0, 1)))
    .gs_abort(sprintf(
      "Binomial response `%s` must be coded 0/1 in this adapter (got values outside {0, 1}, e.g. %s); aggregated counts/trials are not supported and would crash or be misread by the engines.",
      response, format(y[!y %in% c(0, 1)][1])),
      "agrigeostat_error_bayes")
  if (fam == "poisson" && (any(y < 0) || any(abs(y - round(y)) > 1e-8)))
    .gs_abort(sprintf(
      "Poisson response `%s` must contain non-negative counts.",
      response), "agrigeostat_error_bayes")
  for (cv in covariates) {
    v <- data[[cv]]
    if (is.numeric(v) && any(!is.finite(v)))
      .gs_abort(sprintf(
        "Covariate `%s` contains %d missing/non-finite value(s).",
        cv, sum(!is.finite(v))), "agrigeostat_error_bayes")
    if (!is.numeric(v) && !is.factor(v) && !is.logical(v))
      .gs_abort(sprintf(
        "Covariate `%s` must be numeric, factor or logical for gs_bayes(); convert character covariates to factor explicitly.",
        cv), "agrigeostat_error_bayes")
  }
  # Engine argument values, checked before the engine is required
  # so declaration errors never depend on what is installed.
  pos_int <- function(nm, min = 1L) {
    v <- dots[[nm]]
    if (is.null(v)) return(invisible())
    if (length(v) != 1L || !is.finite(as.numeric(v)) ||
        as.numeric(v) < min || as.numeric(v) != round(as.numeric(v)))
      .gs_abort(sprintf("`%s` must be a whole number >= %d.", nm, min),
                "agrigeostat_error_bayes")
  }
  for (nm in intersect(names(dots),
                       c("chains", "iter", "cores", "k", "n_samples",
                         "report")))
    pos_int(nm, 1L)
  for (nm in intersect(names(dots), c("warmup", "burnin")))
    pos_int(nm, 0L)
  if (!is.null(dots$iter) && !is.null(dots$warmup) &&
      as.numeric(dots$warmup) >= as.numeric(dots$iter))
    .gs_abort("`warmup` must be smaller than `iter`.",
              "agrigeostat_error_bayes")
  if (!is.null(dots$n_samples) && !is.null(dots$burnin) &&
      as.numeric(dots$burnin) >= as.numeric(dots$n_samples))
    .gs_abort("`burnin` must be smaller than `n_samples`.",
              "agrigeostat_error_bayes")
  if (engine == "brms") {
    if (!is.null(dots$approx) &&
        !dots$approx %in% c("hsgp", "exact"))
      .gs_abort("`approx` must be \"hsgp\" or \"exact\".",
                "agrigeostat_error_bayes")
    if (!is.null(dots$gp_cov) &&
        !dots$gp_cov %in% c("exp_quad", "exponential", "matern12",
                            "matern32", "matern52"))
      .gs_abort("`gp_cov` must be one of \"exp_quad\", \"exponential\", \"matern12\", \"matern32\", \"matern52\" (brms GP covariance functions).",
                "agrigeostat_error_bayes")
  }
  if (engine == "spbayes" && fam != "gaussian")
    .gs_abort("The common spBayes adapter supports Gaussian spLM models only.",
              "agrigeostat_error_bayes")
  if (engine == "sptimer") {
    if (is.null(time) || length(time) != 1L || !time %in% names(data))
      .gs_abort("`engine = 'sptimer'` requires `time` naming the time column.",
                "agrigeostat_error_bayes")
    if (!is.null(dots$model) && !dots$model %in% c("GP", "AR", "GPP"))
      .gs_abort("`model` must be \"GP\", \"AR\" or \"GPP\" for sptimer.",
                "agrigeostat_error_bayes")
    if (identical(dots$model, "GPP") && is.null(dots$knots.coords))
      .gs_abort("spTimer GPP requires `knots.coords` in the common adapter.",
                "agrigeostat_error_bayes")
  }
  invisible(fam)
}

# ---- Effective sample size and Monte Carlo SE from draws -------------

# ESS by Geyer's initial positive sequence on the autocorrelation
# of a single draw sequence (chains concatenated in draw order by
# the caller only when they are exchangeable replicates; for MCMC
# parameter diagnostics the posterior package is used instead).
.gs_ess <- function(x) {
  x <- x[is.finite(x)]
  n <- length(x)
  if (n < 4L) return(as.numeric(n))
  v <- stats::var(x)
  if (!is.finite(v) || v <= 0) return(as.numeric(n))
  max_lag <- min(n - 1L, 200L)
  rho <- as.numeric(stats::acf(x, lag.max = max_lag, plot = FALSE)$acf)[-1]
  # Sum lag pairs while the pair sum stays positive (Geyer).
  tau <- 1
  lag <- 1L
  while (lag + 1L <= length(rho)) {
    pair <- rho[lag] + rho[lag + 1L]
    if (!is.finite(pair) || pair <= 0) break
    tau <- tau + 2 * pair
    lag <- lag + 2L
  }
  if (lag <= length(rho) && is.finite(rho[lag]) && rho[lag] > 0 &&
      lag %% 2L == 1L)
    tau <- tau + 2 * rho[lag]
  min(n, n / max(tau, 1 / n))
}

.gs_mcse_mean_draws <- function(x) {
  x <- x[is.finite(x)]
  if (length(x) < 2L) return(NA_real_)
  ess <- .gs_ess(x)
  if (!is.finite(ess) || ess <= 0) return(NA_real_)
  stats::sd(x) / sqrt(ess)
}

.gs_mcse_prob_draws <- function(ind) {
  ind <- ind[is.finite(ind)]
  if (!length(ind)) return(NA_real_)
  p <- mean(ind)
  ess <- .gs_ess(as.numeric(ind))
  if (!is.finite(ess) || ess <= 0) return(NA_real_)
  sqrt(p * (1 - p) / ess)
}

# Highest density interval from draws: shortest interval covering
# `level` of the finite draws (Chen & Shao). Ties/constant draws
# return the degenerate interval, labelled by the caller via sd.
.gs_hdi_draws <- function(x, level = 0.95) {
  x <- sort(x[is.finite(x)])
  n <- length(x)
  if (!n) return(c(NA_real_, NA_real_))
  if (n == 1L) return(c(x, x))
  k <- max(1L, ceiling(level * n))
  if (k >= n) return(c(x[1], x[n]))
  widths <- x[(k + 1L):n] - x[1:(n - k)]
  i <- which.min(widths)
  c(x[i], x[i + k])
}

# Validate the declared threshold / delta / ROPE triple shared by
# posterior summaries and decision products. Returns the ROPE
# interval (or NULL). ROPE is never invented: it needs an explicit
# rope = c(lo, hi) or threshold + delta.
.gs_rope_resolve <- function(threshold, delta, rope) {
  if (!is.null(threshold) &&
      (length(threshold) != 1L || !is.finite(as.numeric(threshold))))
    .gs_abort("`threshold` must be a single finite number (in response units).",
              "agrigeostat_error_uncertainty")
  if (!is.null(delta) &&
      (length(delta) != 1L || !is.finite(as.numeric(delta)) ||
       as.numeric(delta) < 0))
    .gs_abort("`delta` must be a single non-negative number (the declared practically-equivalent half-width around `threshold`).",
              "agrigeostat_error_uncertainty")
  if (!is.null(rope)) {
    rope <- as.numeric(rope)
    if (length(rope) != 2L || any(!is.finite(rope)) || rope[1] > rope[2])
      .gs_abort("`rope` must be c(lower, upper) with lower <= upper, in response units.",
                "agrigeostat_error_uncertainty")
    if (!is.null(delta))
      .gs_abort("Declare either `rope = c(lo, hi)` or `threshold` + `delta`, not both: two ROPE definitions would be ambiguous.",
                "agrigeostat_error_uncertainty")
    return(rope)
  }
  if (!is.null(delta)) {
    if (is.null(threshold))
      .gs_abort("`delta` defines a ROPE around `threshold`; declare `threshold` as well, or declare `rope = c(lo, hi)` directly. A ROPE is never centred by default.",
                "agrigeostat_error_uncertainty")
    return(c(as.numeric(threshold) - as.numeric(delta),
             as.numeric(threshold) + as.numeric(delta)))
  }
  NULL
}

# Per-location posterior summary from a locations x draws matrix.
# interval_type is always "posterior_hdi": these are posterior
# statements, not ensemble frequencies.
.gs_posterior_summary <- function(M, level = 0.95, probs = c(.025, .5, .975),
                                  threshold = NULL, delta = NULL,
                                  rope = NULL, source = "posterior_draws") {
  M <- as.matrix(M)
  rope <- .gs_rope_resolve(threshold, delta, rope)
  if (!is.null(threshold)) threshold <- as.numeric(threshold)
  rows <- lapply(seq_len(nrow(M)), function(i) {
    z <- M[i, ]
    zf <- z[is.finite(z)]
    n <- length(zf)
    hdi <- .gs_hdi_draws(zf, level)
    a <- (1 - level) / 2
    eti <- if (n >= 2L)
      as.numeric(stats::quantile(zf, c(a, 1 - a), names = FALSE))
    else c(NA_real_, NA_real_)
    # MCSE of HDI endpoints: quantile MCSE at the empirical
    # probability of each endpoint (declared approximation).
    mcse_hdi <- c(NA_real_, NA_real_)
    if (n >= 10L && is.finite(hdi[1]) && is.finite(hdi[2])) {
      p_lo <- mean(zf <= hdi[1]); p_hi <- mean(zf <= hdi[2])
      mcse_hdi <- c(.gs_quantile_mcse(zf, min(max(p_lo, 0.001), 0.999)),
                    .gs_quantile_mcse(zf, min(max(p_hi, 0.001), 0.999)))
    }
    prob_gt <- prob_le <- pd <- mcse_prob <- NA_real_
    if (!is.null(threshold) && n) {
      prob_gt <- mean(zf > threshold)
      prob_le <- mean(zf <= threshold)
      # Probability of direction vs the declared threshold: mass
      # on the same side as the posterior median.
      pd <- max(prob_gt, prob_le)
      mcse_prob <- .gs_mcse_prob_draws(zf > threshold)
    }
    rope_pct <- mcse_rope <- NA_real_
    if (!is.null(rope) && n) {
      rope_pct <- mean(zf >= rope[1] & zf <= rope[2])
      mcse_rope <- .gs_mcse_prob_draws(zf >= rope[1] & zf <= rope[2])
    }
    out <- data.frame(
      posterior_mean = if (n) mean(zf) else NA_real_,
      posterior_sd = if (n >= 2L) stats::sd(zf) else NA_real_,
      posterior_median = if (n) stats::median(zf) else NA_real_,
      hdi_lower = hdi[1], hdi_upper = hdi[2], hdi_level = level,
      eti_lower = eti[1], eti_upper = eti[2],
      mcse_mean = .gs_mcse_mean_draws(zf),
      mcse_hdi_lower = mcse_hdi[1], mcse_hdi_upper = mcse_hdi[2],
      ess = if (n) .gs_ess(zf) else NA_real_,
      prob_gt_threshold = prob_gt, prob_le_threshold = prob_le,
      pd = pd, mcse_prob_gt = mcse_prob,
      rope_pct = rope_pct, rope_proportion = rope_pct,
      mcse_rope_pct = mcse_rope, mcse_rope_proportion = mcse_rope,
      threshold = threshold %||% NA_real_,
      rope_lower = if (is.null(rope)) NA_real_ else rope[1],
      rope_upper = if (is.null(rope)) NA_real_ else rope[2],
      n_draws = as.integer(n),
      n_missing_draws = as.integer(length(z) - n),
      interval_type = "posterior_hdi", source = source,
      stringsAsFactors = FALSE)
    for (pr in probs)
      out[[paste0("q", trimws(formatC(100 * pr, format = "fg",
                                      digits = 5)))]] <-
        if (n) as.numeric(stats::quantile(zf, pr, names = FALSE))
        else NA_real_
    out
  })
  do.call(rbind, rows)
}

# ---- INLA marginal summaries (deterministic, no draws) ---------------

# A marginal is a density grid (x, density) as returned in
# fit$marginals.fitted.values. Quantiles/HDI/mean/ROPE are computed
# by trapezoid integration of the stored grid: any declared
# probability is honoured, never silently NA because INLA only
# prints 0.025/0.5/0.975 in its summary table.
.gs_marginal_cdf <- function(marg) {
  if (is.null(marg) || !is.matrix(marg) && !is.data.frame(marg))
    return(NULL)
  x <- as.numeric(marg[, 1]); d <- as.numeric(marg[, 2])
  ok <- is.finite(x) & is.finite(d) & d >= 0
  x <- x[ok]; d <- d[ok]
  if (length(x) < 2L) return(NULL)
  o <- order(x); x <- x[o]; d <- d[o]
  keep <- !duplicated(x); x <- x[keep]; d <- d[keep]
  if (length(x) < 2L) return(NULL)
  dx <- diff(x)
  mass <- dx * (d[-length(d)] + d[-1]) / 2
  cdf <- c(0, cumsum(mass))
  total <- cdf[length(cdf)]
  if (!is.finite(total) || total <= 0) return(NULL)
  list(x = x, d = d / total, cdf = cdf / total)
}

.gs_marginal_quantile <- function(mc, probs) {
  vapply(probs, function(p) {
    if (p <= 0) return(mc$x[1])
    if (p >= 1) return(mc$x[length(mc$x)])
    stats::approx(mc$cdf, mc$x, xout = p, ties = "ordered",
                  rule = 2)$y
  }, numeric(1))
}

.gs_marginal_prob_le <- function(mc, threshold) {
  stats::approx(mc$x, mc$cdf, xout = threshold, ties = "ordered",
                rule = 2)$y
}

.gs_marginal_hdi <- function(mc, level) {
  # Shortest interval [x_i, x_j] with CDF mass >= level, on the grid.
  cdf <- mc$cdf; x <- mc$x
  best <- c(x[1], x[length(x)]); best_w <- Inf
  j <- 1L
  for (i in seq_along(x)) {
    if (j < i) j <- i
    while (j <= length(x) && cdf[j] - cdf[i] < level) j <- j + 1L
    if (j > length(x)) break
    w <- x[j] - x[i]
    if (w < best_w) { best_w <- w; best <- c(x[i], x[j]) }
  }
  best
}

.gs_inla_marginal_summary <- function(marginals, level = 0.95,
                                      probs = c(.025, .5, .975),
                                      threshold = NULL, delta = NULL,
                                      rope = NULL) {
  rope <- .gs_rope_resolve(threshold, delta, rope)
  if (!is.null(threshold)) threshold <- as.numeric(threshold)
  rows <- lapply(seq_along(marginals), function(i) {
    mc <- .gs_marginal_cdf(marginals[[i]])
    if (is.null(mc))
      .gs_abort(sprintf(
        "INLA marginal for prediction location %d is missing or degenerate; refusing to return a silent NA quantile. Refit with control.compute config/marginals enabled or use a draws-based engine.",
        i), "agrigeostat_error_bayes")
    dx <- diff(mc$x)
    mean_x <- sum(dx * (mc$x[-length(mc$x)] * mc$d[-length(mc$d)] +
                        mc$x[-1] * mc$d[-1]) / 2)
    var_x <- sum(dx * ((mc$x[-length(mc$x)] - mean_x)^2 *
                       mc$d[-length(mc$d)] +
                       (mc$x[-1] - mean_x)^2 * mc$d[-1]) / 2)
    hdi <- .gs_marginal_hdi(mc, level)
    a <- (1 - level) / 2
    eti <- .gs_marginal_quantile(mc, c(a, 1 - a))
    prob_gt <- prob_le <- pd <- NA_real_
    if (!is.null(threshold)) {
      prob_le <- .gs_marginal_prob_le(mc, threshold)
      prob_gt <- 1 - prob_le
      pd <- max(prob_gt, prob_le)
    }
    rope_pct <- if (!is.null(rope))
      .gs_marginal_prob_le(mc, rope[2]) -
        .gs_marginal_prob_le(mc, rope[1]) else NA_real_
    out <- data.frame(
      posterior_mean = mean_x,
      posterior_sd = sqrt(max(var_x, 0)),
      posterior_median = .gs_marginal_quantile(mc, 0.5),
      hdi_lower = hdi[1], hdi_upper = hdi[2], hdi_level = level,
      eti_lower = eti[1], eti_upper = eti[2],
      mcse_mean = NA_real_, mcse_hdi_lower = NA_real_,
      mcse_hdi_upper = NA_real_, ess = NA_real_,
      prob_gt_threshold = prob_gt, prob_le_threshold = prob_le,
      pd = pd, mcse_prob_gt = NA_real_,
      rope_pct = rope_pct, rope_proportion = rope_pct,
      mcse_rope_pct = NA_real_, mcse_rope_proportion = NA_real_,
      threshold = threshold %||% NA_real_,
      rope_lower = if (is.null(rope)) NA_real_ else rope[1],
      rope_upper = if (is.null(rope)) NA_real_ else rope[2],
      n_draws = NA_integer_, n_missing_draws = NA_integer_,
      interval_type = "posterior_hdi",
      source = "posterior_inla_marginal",
      stringsAsFactors = FALSE)
    qv <- .gs_marginal_quantile(mc, probs)
    for (j in seq_along(probs))
      out[[paste0("q", trimws(formatC(100 * probs[j], format = "fg",
                                      digits = 5)))]] <- qv[j]
    out
  })
  do.call(rbind, rows)
}

# ---- Sampling diagnostics ---------------------------------------------

# Summarise a posterior draws object (posterior package) plus Stan
# sampler diagnostics. NA R-hat/ESS counts as NOT converged: a
# diagnostic that cannot be computed is never a pass.
.gs_stan_checks <- function(draws, sampler, rhat_thr, ess_bulk_thr,
                            ess_tail_thr) {
  .gs_require("posterior", "MCMC diagnostics (posterior package)")
  sm <- posterior::summarise_draws(
    draws, posterior::rhat, posterior::ess_bulk, posterior::ess_tail)
  sm <- as.data.frame(sm)
  names(sm) <- sub("posterior::", "", names(sm), fixed = TRUE)
  bad_rhat <- is.na(sm$rhat) | sm$rhat > rhat_thr
  bad_bulk <- is.na(sm$ess_bulk) | sm$ess_bulk < ess_bulk_thr
  bad_tail <- is.na(sm$ess_tail) | sm$ess_tail < ess_tail_thr
  flag <- sm[bad_rhat | bad_bulk | bad_tail, , drop = FALSE]
  reasons <- character()
  if (any(is.na(sm$rhat)))
    reasons <- c(reasons, sprintf(
      "%d parameter(s) with NA R-hat (counted as not converged, never as a pass)",
      sum(is.na(sm$rhat))))
  if (any(sm$rhat > rhat_thr, na.rm = TRUE))
    reasons <- c(reasons, sprintf("max R-hat %s > %s",
                                  format(max(sm$rhat, na.rm = TRUE),
                                         digits = 4), rhat_thr))
  if (any(bad_bulk))
    reasons <- c(reasons, sprintf(
      "min ESS bulk %s (threshold %s; NA ESS counted as failure)",
      format(suppressWarnings(min(sm$ess_bulk, na.rm = TRUE)),
             digits = 4), ess_bulk_thr))
  if (any(bad_tail))
    reasons <- c(reasons, sprintf(
      "min ESS tail %s (threshold %s; NA ESS counted as failure)",
      format(suppressWarnings(min(sm$ess_tail, na.rm = TRUE)),
             digits = 4), ess_tail_thr))
  divergences <- sampler$divergences %||% NA_integer_
  if (is.finite(divergences %||% NA_real_) && divergences > 0)
    reasons <- c(reasons, sprintf(
      "%d divergent transition(s): posterior geometry not fully explored; increase adapt_delta / reparameterise",
      divergences))
  bfmi <- sampler$bfmi %||% NA_real_
  if (is.finite(bfmi) && bfmi < 0.3)
    reasons <- c(reasons, sprintf(
      "min BFMI %s < 0.3: energy exploration is poor",
      format(bfmi, digits = 3)))
  sampler_status <- sampler$status %||% "ok"
  if (!identical(sampler_status, "ok"))
    reasons <- c(reasons, sampler_status)
  list(
    checks = list(
      max_rhat = if (all(is.na(sm$rhat))) NA_real_
                 else max(sm$rhat, na.rm = TRUE),
      n_rhat_na = sum(is.na(sm$rhat)),
      min_ess_bulk = if (all(is.na(sm$ess_bulk))) NA_real_
                     else min(sm$ess_bulk, na.rm = TRUE),
      min_ess_tail = if (all(is.na(sm$ess_tail))) NA_real_
                     else min(sm$ess_tail, na.rm = TRUE),
      divergences = divergences,
      max_treedepth = sampler$max_treedepth %||% NA_real_,
      bfmi_min = bfmi,
      sampler_diagnostics_status = sampler_status,
      n_parameters = nrow(sm),
      n_flagged = nrow(flag),
      convergence_ok = length(reasons) == 0L,
      convergence_status = if (length(reasons))
        paste(reasons, collapse = "; ") else "ok"),
    details = list(summary = sm, flagged = flag))
}

# Stan sampler diagnostics from a brms fit (nuts_params) or a
# stanfit (rstan). Missing optional packages are a named status,
# never silently absent divergences.
.gs_sampler_diagnostics <- function(object) {
  eng <- object@engine
  if (eng == "brms") {
    if (!requireNamespace("brms", quietly = TRUE))
      return(list(divergences = NA_integer_, max_treedepth = NA_real_,
                  bfmi = NA_real_,
                  status = "sampler_diagnostics_unavailable_brms_missing"))
    np <- tryCatch(brms::nuts_params(object@engine_fit),
                   error = function(e) NULL)
    if (is.null(np) || !nrow(np))
      return(list(divergences = NA_integer_, max_treedepth = NA_real_,
                  bfmi = NA_real_,
                  status = "sampler_diagnostics_unavailable_no_nuts_params"))
    div <- np$Value[np$Parameter == "divergent__"]
    td <- np$Value[np$Parameter == "treedepth__"]
    bfmi <- NA_real_
    if (requireNamespace("rstan", quietly = TRUE)) {
      bfmi <- tryCatch(min(rstan::get_bfmi(object@engine_fit$fit)),
                       error = function(e) NA_real_)
    }
    return(list(
      divergences = if (length(div)) as.integer(sum(div)) else NA_integer_,
      max_treedepth = if (length(td)) max(td) else NA_real_,
      bfmi = bfmi,
      status = if (is.finite(bfmi)) "ok"
               else "bfmi_unavailable_rstan_missing_or_no_energy"))
  }
  if (eng == "sdmTMB") {
    if (!requireNamespace("rstan", quietly = TRUE))
      return(list(divergences = NA_integer_, max_treedepth = NA_real_,
                  bfmi = NA_real_,
                  status = "sampler_diagnostics_unavailable_rstan_missing"))
    fit <- object@engine_fit
    div <- tryCatch(rstan::get_num_divergent(fit),
                    error = function(e) NA_integer_)
    td <- tryCatch(max(rstan::get_num_max_treedepth(fit)),
                   error = function(e) NA_real_)
    bfmi <- tryCatch(min(rstan::get_bfmi(fit)),
                     error = function(e) NA_real_)
    ok <- is.finite(div %||% NA_real_)
    return(list(divergences = div, max_treedepth = td, bfmi = bfmi,
                status = if (ok) "ok"
                         else "sampler_diagnostics_unavailable_not_stanfit"))
  }
  list(divergences = NA_integer_, max_treedepth = NA_real_,
       bfmi = NA_real_, status = "not_a_stan_engine")
}

# Post-burn-in ESS for single-chain engines. Burn-in draws are
# excluded: ESS including burn-in overstates the usable sample.
.gs_single_chain_checks <- function(draws_matrix, burnin, ess_thr,
                                   engine_label) {
  M <- as.matrix(draws_matrix)
  if (!nrow(M) || !ncol(M))
    .gs_abort(sprintf(
      "%s fit does not expose posterior draws for diagnostics under the installed version.",
      engine_label), "agrigeostat_error_engine")
  burnin <- as.integer(burnin %||% 0L)
  if (burnin >= nrow(M))
    .gs_abort(sprintf(
      "Declared burn-in (%d) leaves no post-burn-in draws (total %d); diagnostics cannot be computed.",
      burnin, nrow(M)), "agrigeostat_error_bayes")
  post <- M[(burnin + 1L):nrow(M), , drop = FALSE]
  ess <- apply(post, 2, .gs_ess)
  names(ess) <- colnames(M) %||% paste0("param", seq_len(ncol(M)))
  list(
    checks = list(
      rhat_applicable = FALSE,
      rhat_status = "single_chain_no_rhat",
      min_ess = min(ess, na.rm = TRUE),
      n_draws_post_burnin = nrow(post),
      burnin_excluded = burnin,
      convergence_ok = is.finite(min(ess, na.rm = TRUE)) &&
        min(ess, na.rm = TRUE) >= ess_thr,
      convergence_status = if (is.finite(min(ess, na.rm = TRUE)) &&
                               min(ess, na.rm = TRUE) >= ess_thr)
        "ess_ok_single_chain_rhat_not_applicable"
        else sprintf(
          "min post-burn-in ESS %s below threshold %s (single chain: no R-hat; run longer / multiple chains externally to assess mixing)",
          format(min(ess, na.rm = TRUE), digits = 4), ess_thr)),
    details = list(ess = ess))
}
