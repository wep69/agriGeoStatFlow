#' Fit a Bayesian model-based geostatistical model
#'
#' Prior intent (`prior_spec()`) is translated per engine and the
#' translation table is stored in `provenance$prior_translation`:
#' each component is `translated`, `approximate_translation`
#' (declared scale reused in a different parametrisation, meaning
#' stated), `engine_default`, or `ignored`. An explicitly declared
#' component the engine cannot honour is an error
#' (`agrigeostat_error_prior_ignored`) unless
#' `prior_spec(..., options = list(allow_ignored_priors = TRUE))`
#' is declared, in which case it warns by name and is recorded.
#' `reference = TRUE` priors are data-scaled empirical presets and
#' warn on every fit. Unknown `...` arguments, a `mesh`/`time`
#' declaration the engine cannot use, NA responses, and
#' family-invalid responses (e.g. binomial values outside {0, 1})
#' are errors before any engine is required. Optional engines stay
#' in Suggests: a missing engine is an instructive error naming
#' the package to install, never a silent fallback. Sampling
#' diagnostics are computed at fit time where the engine samples
#' (stored in `provenance$diagnostics`, warned when they fail);
#' see `gs_bayes_diagnostics()`.
#' @export
gs_bayes <- function(data, response, covariates = NULL,
                     engine = c("inla-spde", "brms", "spbayes",
                                "sptimer", "sdmTMB"),
                     family = stats::gaussian(),
                     priors = prior_spec(reference = TRUE),
                     mesh = NULL, time = NULL, seed = NULL, ...) {
  engine <- match.arg(engine)
  data <- .gs_point_sf(data, "gs_bayes()")
  gs_crs_check(data, TRUE, "error")
  rq <- rlang::enquo(response)
  r <- .gs_col_name(data, rq)
  covariates <- as.character(covariates %||% character())
  dots <- list(...)
  fam_name <- .gs_bayes_validate(data, r, covariates, engine, family,
                                 mesh, time, dots)
  df <- .gs_bayes_frame(data, r, covariates)
  p <- .gs_prior_resolve(priors, data, r, covariates)
  # Prior enforcement happens before the engine is required, so a
  # silently-ignored prior is refused regardless of what optional
  # packages happen to be installed.
  prior_translation <- .gs_prior_enforce(engine, priors, p, fam_name)
  fit_impl <- function() {
  if (engine == "inla-spde") {
    .gs_require("INLA", "INLA-SPDE Bayesian geostatistics")
    if (is.null(mesh)) mesh <<- mesh_auto(data)
    z <- .gs_fit_inla(data, r, covariates, family, p, mesh)
    list(raw = z$fit,
         adapter = list(mesh_object = z$mesh, spde = z$spde,
                        stack = z$stack, data = data, response = r,
                        covariates = covariates, family = family,
                        prior_resolved = p, mesh_spec = mesh,
                        fixed_template = z$fixed_template))
  } else if (engine == "brms") {
    .gs_require("brms", "brms Bayesian GP/HSGP")
    approx <- match.arg(dots$approx %||% "hsgp", c("hsgp", "exact"))
    k <- as.integer(dots$k %||% 20L)
    gp_cov <- dots$gp_cov %||% "matern52"
    form <- .gs_bayes_formula(r, covariates, TRUE,
                              if (approx == "hsgp") k else NULL, gp_cov)
    bps <- list()
    if (length(p$fixed)) {
      # class "b" exists only with covariates; an intercept-only GP
      # model has no b parameters and brms rejects that prior.
      if (length(covariates))
        bps <- c(bps, list(brms::set_prior(
          paste0("normal(0,", p$fixed, ")"), class = "b")))
      bps <- c(bps, list(brms::set_prior(
        paste0("normal(0,", p$fixed, ")"), class = "Intercept")))
    }
    if (!is.null(p$range))
      bps <- c(bps, list(brms::set_prior(
        paste0("lognormal(log(", p$range$value, "),0.5)"),
        class = "lscale")))
    if (length(p$sigma))
      bps <- c(bps, list(brms::set_prior(
        paste0("normal(0,", p$sigma, ")"), class = "sdgp")))
    if (length(p$nugget) && fam_name == "gaussian")
      bps <- c(bps, list(brms::set_prior(
        paste0("normal(0,", max(p$nugget, .Machine$double.eps), ")"),
        class = "sigma")))
    bp <- if (length(bps)) Reduce(`+`, bps) else NULL
    iter <- as.integer(dots$iter %||% 2000L)
    args <- list(formula = form, data = df, family = family, prior = bp,
                 sample_prior = "yes", seed = seed,
                 chains = as.integer(dots$chains %||% 4L),
                 iter = iter,
                 warmup = as.integer(dots$warmup %||% floor(iter / 2)),
                 cores = as.integer(dots$cores %||% 1L), refresh = 0)
    if (!is.null(dots$control)) args$control <- dots$control
    if (!is.null(dots$backend)) args$backend <- dots$backend
    raw <- do.call(brms::brm, args)
    list(raw = raw,
         adapter = list(data = df, formula = form, prior = bp,
                        family = family, approx = approx, k = k,
                        gp_cov = gp_cov, fit_args = args, response = r,
                        covariates = covariates,
                        approximation_status = if (approx == "hsgp")
                          sprintf("hsgp_approximation_k_%d", k)
                          else "exact_gp"))
  } else if (engine == "spbayes") {
    .gs_require("spBayes", "spBayes Gaussian spatial regression")
    form <- .gs_bayes_formula(r, covariates, FALSE)
    X <- stats::model.matrix(form, df)
    yv <- df[[r]]
    vv <- stats::var(yv)
    if (!is.finite(vv) || vv <= 0) vv <- 1
    D <- as.matrix(stats::dist(.gs_coords(data)))
    dd <- D[upper.tri(D)]
    maxd <- max(dd)
    mind <- max(stats::quantile(dd[dd > 0], .05, names = FALSE),
                .Machine$double.eps)
    phi0 <- 3 / max(stats::median(dd[dd > 0]), .Machine$double.eps)
    ns <- as.integer(dots$n_samples %||% 6000L)
    burn <- as.integer(dots$burnin %||% floor(ns / 2))
    fixed_sd <- if (length(p$fixed)) p$fixed else 10
    # Starting values come from the data variance, not from the
    # prior scale: the prior must not double as the start.
    start <- list(phi = phi0, sigma.sq = max(vv * .7, .Machine$double.eps),
                  tau.sq = max(vv * .3, .Machine$double.eps))
    tun <- list(phi = max(phi0 * .05, .001),
                sigma.sq = max(start$sigma.sq * .05, .001),
                tau.sq = max(start$tau.sq * .05, .001))
    pr <- list(
      "beta.Norm" = list(rep(0, ncol(X)), diag(fixed_sd^2, ncol(X))),
      "phi.Unif" = c(3 / maxd, 3 / mind),
      "sigma.sq.IG" = c(2, if (length(p$sigma)) p$sigma^2
                        else max(vv * .7, .001)),
      "tau.sq.IG" = c(2, if (length(p$nugget)) p$nugget^2
                      else max(vv * .3, .001)))
    raw <- spBayes::spLM(form, data = df, coords = .gs_coords(data),
                         starting = start, tuning = tun, priors = pr,
                         cov.model = dots$cov_model %||% "exponential",
                         n.samples = ns, verbose = FALSE,
                         n.report = max(ns, 1L))
    list(raw = raw,
         adapter = list(data = df, formula = form,
                        coords = .gs_coords(data), burnin = burn,
                        n_samples = ns, priors_engine = pr,
                        response = r, covariates = covariates))
  } else if (engine == "sptimer") {
    .gs_require("spTimer", "spTimer Bayesian space-time modeling")
    tt <- data[[time]]
    if (inherits(tt, "Date")) tt <- as.POSIXct(tt, tz = "UTC")
    if (!inherits(tt, "POSIXt")) tt <- as.POSIXct(tt, tz = "UTC")
    if (any(is.na(tt)))
      .gs_abort("spTimer time values could not be converted to POSIXct.",
                "agrigeostat_error_bayes")
    site_key <- interaction(round(.gs_coords(data)[, 1], 8),
                            round(.gs_coords(data)[, 2], 8), drop = TRUE)
    times <- sort(unique(tt)); sites <- unique(site_key)
    tab <- table(factor(tt, levels = times),
                 factor(site_key, levels = sites))
    if (any(tab != 1L))
      .gs_abort("The common spTimer adapter requires a complete site-by-time panel with one record per site and time.",
                "agrigeostat_error_bayes")
    ord <- order(tt, site_key)
    dd <- df[ord, , drop = FALSE]
    site_ord <- site_key[ord]
    first_time <- tt[ord] == min(tt)
    coords_unique <- .gs_coords(data)[ord, , drop = FALSE][first_time, ,
                                                            drop = FALSE]
    time_data <- spTimer::spT.time(t.series = length(times), segments = 1)
    model <- match.arg(dots$model %||% "GP", c("GP", "AR", "GPP"))
    form <- .gs_bayes_formula(r, covariates, FALSE)
    ns <- as.integer(dots$n_samples %||% 5000L)
    args <- list(formula = form, data = dd, model = model,
                 time.data = time_data, coords = coords_unique,
                 nItr = ns,
                 nBurn = as.integer(dots$burnin %||% 1000L),
                 report = as.integer(dots$report %||% ns),
                 distance.method = dots$distance_method %||% "euclidean",
                 cov.fnc = dots$cov_fnc %||% "exponential",
                 scale.transform = "NONE")
    if (model == "GPP") args$knots.coords <- dots$knots.coords
    raw <- do.call(spTimer::spT.Gibbs, args)
    list(raw = raw,
         adapter = list(data = dd, formula = form, time = time,
                        time_data = time_data, times = times,
                        coords = coords_unique, order = ord,
                        model = model, response = r,
                        covariates = covariates,
                        burnin = args$nBurn, n_samples = ns))
  } else {
    .gs_require("sdmTMB", "sdmTMB Bayesian SPDE models")
    .gs_require("tmbstan", "sdmTMB Bayesian Stan sampling")
    if (is.null(mesh)) mesh <<- mesh_auto(data)
    xy <- .gs_coords(data)
    df$.gs_x <- xy[, 1]; df$.gs_y <- xy[, 2]
    mesh_obj <- sdmTMB::make_mesh(df, xy_cols = c(".gs_x", ".gs_y"),
                                  cutoff = mesh@cutoff)
    if (is.null(p$range) || !length(p$sigma))
      .gs_abort("sdmTMB pc_matern prior requires range and sigma declared jointly (prior_spec(range = list(value=, prob=), sigma = )); sdmTMB exposes no engine-default PC prior to fall back on.",
                "agrigeostat_error_prior")
    mpr <- sdmTMB::pc_matern(range_gt = p$range$value, sigma_lt = p$sigma,
                        range_prob = p$range$prob,
                        sigma_prob = p$sigma_prob)
    bp <- if (length(p$fixed)) sdmTMB::normal(0, p$fixed)
          else sdmTMB::normal(NA, NA)
    spr <- sdmTMB::sdmTMBpriors(matern_s = mpr, b = bp)
    form <- .gs_bayes_formula(r, covariates, FALSE)
    fam_sdm <- if (is.character(family))
      switch(fam_name, gaussian = stats::gaussian(),
             binomial = stats::binomial(link = "logit"),
             poisson = stats::poisson())
    else family
    mle <- sdmTMB::sdmTMB(form, data = df, mesh = mesh_obj,
                          family = fam_sdm, spatial = "on",
                          priors = spr, bayesian = TRUE)
    raw <- tmbstan::tmbstan(
      mle$tmb_obj, iter = as.integer(dots$iter %||% 2000L),
      chains = as.integer(dots$chains %||% 4L),
      warmup = as.integer(dots$warmup %||% 1000L), seed = seed,
      control = dots$control %||% list(adapt_delta = .9))
    list(raw = raw,
         adapter = list(sdmTMB_fit = mle, mesh_object = mesh_obj,
                        data = df, response = r, covariates = covariates,
                        posterior_prediction_status =
                          "requires_sdmTMBextra_gate"))
  }
  }
  # Seed is honoured without leaking RNG state to the caller.
  fitted <- .gs_with_seed(seed, fit_impl())
  raw <- fitted$raw; adapter <- fitted$adapter
  prov <- .gs_bayes_prov(
    engine, priors, mesh,
    list(seed = seed, family = fam_name, covariates = covariates,
         adapter = adapter,
         prior_translation = prior_translation,
         prior_resolved = p,
         prior_reference_empirical = isTRUE(priors@reference),
         uncertainty_source = paste0("posterior_", engine),
         interval_type = "posterior_hdi"))
  fit <- GeoStatFit(
    spec = list(priors = priors, mesh = mesh, family = family,
                covariates = covariates, time = time),
    engine_fit = raw, engine = engine, method = "bayes",
    data = data, response = r, variogram_fit = NULL,
    provenance = prov)
  # Mandatory diagnostics where the engine samples (or, for INLA,
  # the deterministic equivalents). Failure to compute them is a
  # named warning, never silent absence; failed checks warn.
  diag <- tryCatch(gs_bayes_diagnostics(fit),
                   error = function(e) e)
  if (inherits(diag, "error")) {
    .gs_warn(sprintf(
      "Bayesian diagnostics could not be computed for engine '%s' (%s). The fit is returned with diagnostics_status recorded; do not interpret posterior statements until gs_bayes_diagnostics() succeeds.",
      engine, conditionMessage(diag)),
      "agrigeostat_warning_bayes_diagnostics")
    fit@provenance$diagnostics_status <-
      paste0("diagnostics_failed: ", conditionMessage(diag))
  } else {
    fit@provenance$diagnostics <- diag@checks
    fit@provenance$diagnostics_status <-
      diag@checks$convergence_status %||% "computed"
    if (identical(diag@checks$convergence_ok, FALSE))
      .gs_warn(sprintf(
        "Bayesian diagnostics FAILED for engine '%s': %s. Posterior statements from this fit are not trustworthy until this is resolved (see gs_bayes_diagnostics()).",
        engine, diag@checks$convergence_status %||% "see checks"),
        "agrigeostat_warning_bayes_diagnostics")
  }
  fit
}
