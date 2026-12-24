# Posterior prediction summaries are posterior statements:
# HDI (shortest interval with the declared posterior mass),
# equal-tailed interval, quantiles at any declared probs,
# probability of direction / ROPE against a declared
# threshold/delta, and MCSE/ESS where draws exist. INLA uses its
# stored marginals (any prob honoured by integration, never a
# silent NA for probs other than 0.025/0.5/0.975); draws-based
# engines store the draw matrix in the surface provenance so
# decision products (gs_uncertainty type = "exceedance"/"ccdf"/
# "expected_loss"/"management_zones"/"posterior_hdi") can consume
# them as posterior probabilities, distinct from ensemble
# frequencies.

.gs_posterior_dots <- function(dots, fn) {
  allowed <- c("level", "threshold", "delta", "rope")
  unknown <- setdiff(names(dots), allowed)
  if (length(unknown))
    .gs_abort(sprintf(
      "Unknown %s argument(s): %s. Declared options are level, threshold, delta, rope; unknown arguments are refused instead of being silently ignored.",
      fn, paste(unknown, collapse = ", ")), "agrigeostat_error_bayes")
  level <- dots$level %||% 0.95
  if (length(level) != 1L || !is.finite(level) ||
      level <= 0 || level >= 1)
    .gs_abort("`level` (HDI/ETI posterior mass) must lie in (0, 1).",
              "agrigeostat_error_bayes")
  # Validate threshold/delta/rope eagerly.
  .gs_rope_resolve(dots$threshold, dots$delta, dots$rope)
  list(level = as.numeric(level), threshold = dots$threshold,
       delta = dots$delta, rope = dots$rope)
}

.gs_check_probs <- function(probs) {
  probs <- as.numeric(probs)
  if (!length(probs) || any(!is.finite(probs)) ||
      any(probs <= 0 | probs >= 1) || anyDuplicated(probs))
    .gs_abort("`probs` must be distinct probabilities in (0, 1).",
              "agrigeostat_error_bayes")
  sort(probs)
}

.gs_surface_from_summary <- function(newdata, summ, type, provenance) {
  d <- sf::st_drop_geometry(newdata)
  for (nm in names(summ)) d[[nm]] <- summ[[nm]]
  out <- d
  sf::st_geometry(out) <- sf::st_geometry(newdata)
  GeoStatSurface(data = out, type = type, provenance = provenance)
}

#' Generate prior predictive draws for a supported Bayesian fit
#' @export
gs_prior_predictive <- function(object, draws = 500L, seed = NULL, ...) {
  dots <- list(...)
  if (length(dots))
    .gs_abort(sprintf(
      "Unknown gs_prior_predictive() argument(s): %s. No options are declared; unknown arguments are refused instead of being silently ignored.",
      paste(names(dots), collapse = ", ")), "agrigeostat_error_bayes")
  if (!.gs_is_s7(object, GeoStatFit) || object@method != "bayes")
    .gs_abort("`object` must be a Bayesian GeoStatFit.",
              "agrigeostat_error_bayes")
  draws <- as.integer(draws)
  if (length(draws) != 1L || is.na(draws) || draws < 1L)
    .gs_abort("`draws` must be a positive integer.",
              "agrigeostat_error_bayes")
  if (object@engine != "brms")
    .gs_abort(sprintf(
      "Prior predictive simulation is gated to the brms adapter (engine '%s' does not expose a validated prior-predictive draw adapter here). This is a declared gate, not a silent omission: use engine = \"brms\" for prior predictive checks, or simulate from the declared prior translation in provenance$prior_translation.",
      object@engine), "agrigeostat_error_bayes")
  .gs_require("brms", "brms prior predictive simulation")
  fit0 <- brms::update(object@engine_fit, sample_prior = "only",
                       chains = 2, iter = max(1000L, draws + 500L),
                       warmup = 500L, seed = seed, refresh = 0)
  brms::posterior_predict(fit0, ndraws = draws)
}

#' Posterior prediction at new spatial locations
#'
#' Returns a surface with posterior mean/SD/median, HDI and
#' equal-tailed intervals at `level` (via `...`, default 0.95),
#' quantiles at any declared `probs`, and — when `threshold`
#' (and optionally `delta` or `rope = c(lo, hi)`) is declared via
#' `...` — P(value > threshold), probability of direction and
#' ROPE mass, with MCSE/ESS where draws exist. Columns carry
#' `interval_type = "posterior_hdi"` and a posterior `source`:
#' these are posterior statements, not ensemble frequencies.
#' INLA quantiles come from integrating the stored marginals, so
#' any `probs` is honoured; the INLA surface is the latent /
#' response-mean posterior (`includes_observation_noise = FALSE`),
#' unlike draws-based predictive surfaces. Prediction locations
#' far outside the fitted domain warn (extrapolation is not
#' validated by the fit).
#' @export
gs_posterior_predict <- function(object, newdata, draws = 1000L,
                                 probs = c(.025, .5, .975),
                                 seed = NULL, ...) {
  if (!.gs_is_s7(object, GeoStatFit) || object@method != "bayes")
    .gs_abort("`object` must be a Bayesian GeoStatFit.",
              "agrigeostat_error_bayes")
  newdata <- .gs_point_sf(newdata, "gs_posterior_predict()")
  if (sf::st_crs(newdata) != sf::st_crs(object@data))
    .gs_abort("Prediction CRS must match the fitted data CRS.",
              "agrigeostat_error_crs")
  probs <- .gs_check_probs(probs)
  decl <- .gs_posterior_dots(list(...), "gs_posterior_predict()")
  draws <- as.integer(draws)
  if (length(draws) != 1L || is.na(draws) || draws < 2L)
    .gs_abort("`draws` must be an integer >= 2 (a single draw defines no posterior interval).",
              "agrigeostat_error_bayes")
  # Extrapolation guard: distance from each prediction location to
  # the nearest fitted location, relative to the fitted span.
  xy_fit <- .gs_coords(object@data); xy_new <- .gs_coords(newdata)
  span <- max(sqrt((range(xy_fit[, 1])[2] - range(xy_fit[, 1])[1])^2 +
                   (range(xy_fit[, 2])[2] - range(xy_fit[, 2])[1])^2),
              .Machine$double.eps)
  nn <- vapply(seq_len(nrow(xy_new)), function(i)
    min(sqrt((xy_fit[, 1] - xy_new[i, 1])^2 +
             (xy_fit[, 2] - xy_new[i, 2])^2)), numeric(1))
  n_far <- sum(nn > span / 2)
  extrapolation <- list(nn_distance_max = max(nn),
                        nn_distance_median = stats::median(nn),
                        fitted_span = span, n_beyond_half_span = n_far)
  if (n_far > 0L)
    .gs_warn(sprintf(
      "%d of %d prediction location(s) lie farther than half the fitted domain span (%.4g) from the nearest fitted location (max NN distance %.4g): posterior statements there are extrapolations dominated by the prior/covariance tail, not validated by the data.",
      n_far, length(nn), span, max(nn)),
      "agrigeostat_warning_extrapolation")
  if (grepl("FAILED|failed", object@provenance$diagnostics_status %||% ""))
    .gs_warn(sprintf(
      "Bayesian diagnostics FAILED for this fit (%s): posterior statements below inherit that failure and must not be reported as converged posterior summaries.",
      object@provenance$diagnostics_status),
      "agrigeostat_warning_diagnostics")
  eng <- object@engine
  base_prov <- c(object@provenance,
                 list(probs = probs, level = decl$level,
                      threshold = decl$threshold, delta = decl$delta,
                      rope = .gs_rope_resolve(decl$threshold,
                                              decl$delta, decl$rope),
                      interval_type = "posterior_hdi",
                      extrapolation = extrapolation))
  if (eng == "brms") {
    .gs_require("brms", "brms posterior prediction")
    avail <- tryCatch(brms::ndraws(object@engine_fit),
                      error = function(e) NA_integer_)
    if (is.finite(avail) && draws > avail)
      .gs_abort(sprintf(
        "`draws = %d` exceeds the %d post-warmup draws stored in this brms fit; refit with more iterations or request fewer draws.",
        draws, avail), "agrigeostat_error_bayes")
    nd <- sf::st_drop_geometry(newdata)
    nd$.gs_x <- xy_new[, 1]; nd$.gs_y <- xy_new[, 2]
    M <- t(brms::posterior_predict(object@engine_fit, newdata = nd,
                                   ndraws = draws, seed = seed))
    summ <- .gs_posterior_summary(
      M, level = decl$level, probs = probs,
      threshold = decl$threshold, delta = decl$delta,
      rope = decl$rope, source = "posterior_brms_draws")
    return(.gs_surface_from_summary(
      newdata, summ, "posterior_predictive",
      c(base_prov, list(includes_observation_noise = TRUE,
                        uncertainty_source = "posterior_brms_draws",
                        draws = M))))
  }
  if (eng == "spbayes") {
    .gs_require("spBayes", "spBayes posterior prediction")
    ad <- object@provenance$adapter
    nd <- .gs_bayes_frame(newdata, NULL, ad$covariates)
    Xn <- stats::model.matrix(stats::delete.response(stats::terms(ad$formula)), nd)
    start <- max(1L, as.integer(ad$burnin) + 1L)
    end <- ad$n_samples
    if (end - start + 1L < 2L)
      .gs_abort("spBayes fit leaves fewer than two post-burn-in draws for prediction.",
                "agrigeostat_error_bayes")
    thin <- max(1L, floor((end - start + 1) / draws))
    pr <- .gs_with_seed(seed, spBayes::spPredict(
      object@engine_fit, pred.coords = xy_new, pred.covars = Xn,
      start = start, end = end, thin = thin, verbose = FALSE))
    M <- pr$p.y.predictive.samples
    if (is.null(M))
      .gs_abort("spBayes prediction object did not expose p.y.predictive.samples under the installed version.",
                "agrigeostat_error_engine")
    if (nrow(M) != nrow(newdata) && ncol(M) == nrow(newdata)) M <- t(M)
    if (nrow(M) != nrow(newdata))
      .gs_abort("spBayes predictive samples do not match the prediction support size.",
                "agrigeostat_error_engine")
    summ <- .gs_posterior_summary(
      M, level = decl$level, probs = probs,
      threshold = decl$threshold, delta = decl$delta,
      rope = decl$rope, source = "posterior_spbayes_draws")
    return(.gs_surface_from_summary(
      newdata, summ, "posterior_predictive",
      c(base_prov, list(includes_observation_noise = TRUE,
                        uncertainty_source = "posterior_spbayes_draws",
                        draws = M,
                        burnin_excluded = ad$burnin))))
  }
  if (eng == "inla-spde") {
    .gs_require("INLA", "INLA posterior prediction")
    ad <- object@provenance$adapter
    z <- .gs_fit_inla(object@data, object@response, ad$covariates,
                      object@spec$family, ad$prior_resolved,
                      ad$mesh_spec, newdata)
    marginals <- z$fit$marginals.fitted.values
    if (is.null(marginals) || length(marginals) < max(z$pred_index))
      .gs_abort("INLA fit does not expose marginals.fitted.values for the prediction locations under the installed version; refusing to return silent NA quantiles. Check the INLA version / control.predictor compute setting.",
                "agrigeostat_error_engine")
    pred_marginals <- marginals[z$pred_index]
    summ <- .gs_inla_marginal_summary(
      pred_marginals, level = decl$level, probs = probs,
      threshold = decl$threshold, delta = decl$delta,
      rope = decl$rope)
    return(.gs_surface_from_summary(
      newdata, summ, "posterior_response_mean",
      c(base_prov,
        list(includes_observation_noise = FALSE,
             uncertainty_source = "posterior_inla_marginal",
             marginals = pred_marginals,
             estimand = "latent_response_mean_posterior_not_observation_predictive"))))
  }
  if (eng == "sdmTMB")
    .gs_abort("Common posterior spatial prediction for the sdmTMB+tmbstan adapter remains gated: no validated draw-to-prediction adapter is available here, and inventing one would mislabel the estimand. Use the raw fit with sdmTMBextra only after local draw-adapter validation, or a draws-based engine (brms/spbayes) / INLA marginals.",
              "agrigeostat_error_bayes")
  if (eng == "sptimer")
    .gs_abort("Common posterior prediction for the spTimer adapter remains gated: the engine does not expose a validated draw-to-new-location adapter here. This is a declared gate, not a silent omission.",
              "agrigeostat_error_bayes")
  .gs_abort(sprintf("Unsupported Bayesian engine '%s'.", eng),
            "agrigeostat_error_bayes")
}
