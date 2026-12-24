#' Diagnose a Bayesian geostatistical fit
#'
#' Sampling diagnostics are mandatory where the engine samples:
#' Stan engines (brms, sdmTMB+tmbstan) report R-hat, ESS bulk/tail,
#' divergent transitions, max treedepth and BFMI; NA R-hat/ESS
#' counts as not converged, never as a pass. Single-chain engines
#' (spBayes, spTimer) report post-burn-in ESS with
#' `rhat_status = "single_chain_no_rhat"` — burn-in draws are
#' excluded. INLA is a deterministic approximation: DIC/WAIC/CPO
#' failures are reported and MCMC diagnostics are declared not
#' applicable, never relabelled. `convergence_ok` is FALSE whenever
#' any declared threshold fails, divergences occur, or a required
#' diagnostic is unavailable.
#' @export
gs_bayes_diagnostics <- function(object, rhat = 1.01, ess_bulk = 400,
                                 ess_tail = 400, ...) {
  dots <- list(...)
  if (length(dots))
    .gs_abort(sprintf(
      "Unknown gs_bayes_diagnostics() argument(s): %s. Declared thresholds are rhat, ess_bulk, ess_tail.",
      paste(names(dots), collapse = ", ")), "agrigeostat_error_bayes")
  if (!.gs_is_s7(object, GeoStatFit) || object@method != "bayes")
    .gs_abort("`object` must be a Bayesian GeoStatFit.",
              "agrigeostat_error_bayes")
  eng <- object@engine
  checks <- list(engine = eng)
  details <- list()
  if (eng == "brms") {
    .gs_require("posterior", "MCMC diagnostics (posterior package)")
    dr <- posterior::as_draws_df(object@engine_fit)
    out <- .gs_stan_checks(dr, .gs_sampler_diagnostics(object),
                           rhat, ess_bulk, ess_tail)
    checks <- c(checks, out$checks); details <- out$details
  } else if (eng == "sdmTMB") {
    .gs_require("posterior", "MCMC diagnostics (posterior package)")
    dr <- posterior::as_draws(object@engine_fit)
    out <- .gs_stan_checks(dr, .gs_sampler_diagnostics(object),
                           rhat, ess_bulk, ess_tail)
    checks <- c(checks, out$checks); details <- out$details
  } else if (eng == "inla-spde") {
    f <- object@engine_fit
    checks$rhat_applicable <- FALSE
    checks$ess_applicable <- FALSE
    checks$diagnostics_kind <- "deterministic_approximation_dic_waic_cpo"
    checks$dic <- f$dic$dic %||% NA_real_
    checks$waic <- f$waic$waic %||% NA_real_
    cpo <- f$cpo$cpo
    checks$cpo_failures <- if (is.null(cpo)) NA_integer_
                           else sum(!is.finite(cpo) | cpo <= 0)
    checks$n_cpo <- if (is.null(cpo)) NA_integer_ else length(cpo)
    checks$convergence_ok <- if (is.na(checks$cpo_failures)) NA
                             else checks$cpo_failures == 0L
    checks$convergence_status <- if (is.na(checks$cpo_failures))
      "cpo_unavailable_diagnostics_incomplete"
    else if (checks$cpo_failures > 0L)
      sprintf("%d CPO failure(s): INLA approximation unreliable for those observations; inspect fit$cpo$failure",
              checks$cpo_failures)
    else "ok_deterministic_approximation_no_mcmc"
    details$dic <- f$dic; details$waic <- f$waic; details$cpo <- f$cpo
    details$hyperpar_summary <- f$summary.hyperpar
  } else if (eng == "spbayes") {
    m <- object@engine_fit$p.theta.samples
    if (is.null(m))
      .gs_abort("Installed spBayes object does not expose p.theta.samples.",
                "agrigeostat_error_engine")
    burnin <- object@provenance$adapter$burnin %||% 0L
    out <- .gs_single_chain_checks(m, burnin, ess_bulk, "spBayes")
    checks <- c(checks, out$checks); details <- out$details
  } else if (eng == "sptimer") {
    burnin <- object@provenance$adapter$burnin %||% 0L
    # Extract named draw matrices when the installed spTimer
    # exposes them; otherwise declare unavailability by name
    # instead of returning an empty pass.
    fit <- object@engine_fit
    cand <- list()
    for (nm in c("beta", "sigma.sq", "tau.sq", "phi", "draws",
                 "p.beta.samples", "p.theta.samples")) {
      v <- tryCatch(fit[[nm]], error = function(e) NULL)
      if (is.numeric(v) && (is.matrix(v) || length(v) > 10L))
        cand[[nm]] <- if (is.matrix(v)) v else matrix(v, ncol = 1)
    }
    if (length(cand)) {
      # Align to the common number of iterations (rows).
      n_min <- min(vapply(cand, nrow, integer(1)))
      M <- do.call(cbind, lapply(cand, function(v)
        v[seq_len(n_min), , drop = FALSE]))
      out <- .gs_single_chain_checks(M, burnin, ess_bulk, "spTimer")
      checks <- c(checks, out$checks); details <- out$details
      details$draw_components <- names(cand)
    } else {
      checks$rhat_applicable <- FALSE
      checks$ess_applicable <- NA
      checks$convergence_ok <- NA
      checks$convergence_status <-
        "diagnostics_unavailable_spTimer_draws_not_exposed"
      details$summary <- tryCatch(summary(fit),
                                  error = function(e) NULL)
      .gs_warn("spTimer fit does not expose posterior draw matrices under the installed version, so ESS/R-hat cannot be computed. convergence_ok is NA (unknown), never a pass; inspect the raw fit with spTimer/coda tools.",
               "agrigeostat_warning_bayes_diagnostics")
    }
    checks$pmcc <- fit$PMCC %||% NULL
  } else {
    .gs_abort(sprintf("Unsupported Bayesian engine '%s'.", eng),
              "agrigeostat_error_bayes")
  }
  GeoStatDiagnostics(checks = checks, details = details,
                     context = "bayesian")
}

#' Posterior predictive checks
#'
#' Coverage here is in-sample posterior predictive coverage: it
#' checks model fit to the observed data and overstates
#' out-of-sample coverage; it is labelled as such and is never a
#' validation estimate. Use spatial CV / calibration for
#' validation.
#' @export
gs_pp_check <- function(object,
                        type = c("distribution", "residual",
                                  "spatial", "coverage"),
                        ndraws = 200L, level = .95, ...) {
  type <- match.arg(type)
  dots <- list(...)
  if (length(dots))
    .gs_abort(sprintf(
      "Unknown gs_pp_check() argument(s): %s. No options are declared.",
      paste(names(dots), collapse = ", ")), "agrigeostat_error_bayes")
  if (!.gs_is_s7(object, GeoStatFit) || object@method != "bayes")
    .gs_abort("`object` must be a Bayesian GeoStatFit.",
              "agrigeostat_error_bayes")
  if (length(level) != 1L || !is.finite(level) ||
      level <= 0 || level >= 1)
    .gs_abort("`level` must lie in (0, 1).", "agrigeostat_error_bayes")
  ndraws <- as.integer(ndraws)
  if (is.na(ndraws) || ndraws < 2L)
    .gs_abort("`ndraws` must be an integer >= 2.",
              "agrigeostat_error_bayes")
  obs <- object@data[[object@response]]
  if (object@engine == "brms") {
    .gs_require("brms", "posterior predictive checks")
    Y <- brms::posterior_predict(object@engine_fit, ndraws = ndraws)
    pred <- colMeans(Y); res <- obs - pred
    det <- list(observed = obs, predicted_mean = pred, residual = res,
                draws = Y,
                estimand = "in_sample_posterior_predictive_not_validation")
    chk <- if (type == "distribution")
      list(observed_mean = mean(obs), replicated_mean = mean(Y),
           observed_sd = stats::sd(obs),
           replicated_sd = mean(apply(Y, 1, stats::sd)),
           estimand = det$estimand)
    else if (type == "residual")
      list(mean_residual = mean(res), rmse = sqrt(mean(res^2)),
           estimand = det$estimand)
    else if (type == "spatial") {
      d <- object@data; d$.gs_pp_resid <- res
      list(residual_variogram = gstat::variogram(.gs_pp_resid ~ 1, d),
           estimand = det$estimand)
    } else {
      a <- (1 - level) / 2
      lo <- apply(Y, 2, stats::quantile, a)
      hi <- apply(Y, 2, stats::quantile, 1 - a)
      cov <- mean(obs >= lo & obs <= hi)
      det$lower <- lo; det$upper <- hi
      list(coverage = cov, level = level,
           mcse_coverage = .gs_prob_mcse(cov, length(obs)),
           n = length(obs),
           coverage_kind = "in_sample_posterior_predictive_coverage_not_validation",
           estimand = det$estimand)
    }
    return(GeoStatDiagnostics(
      checks = chk, details = det,
      context = paste0("posterior_predictive_", type)))
  }
  if (object@engine == "inla-spde" && type %in% c("residual", "spatial")) {
    sm <- object@engine_fit$summary.fitted.values
    pred <- sm$mean[seq_along(obs)]
    res <- obs - pred
    d <- object@data; d$.gs_pp_resid <- res
    chk <- if (type == "residual")
      list(mean_residual = mean(res), rmse = sqrt(mean(res^2)),
           posterior_replication = FALSE,
           estimand = "in_sample_latent_mean_residual_not_validation")
    else
      list(residual_variogram = gstat::variogram(.gs_pp_resid ~ 1, d),
           posterior_replication = FALSE,
           estimand = "in_sample_latent_mean_residual_not_validation")
    return(GeoStatDiagnostics(
      checks = chk,
      details = list(observed = obs, predicted_mean = pred,
                     residual = res),
      context = paste0("inla_", type)))
  }
  .gs_abort(sprintf(
    "Posterior predictive check type '%s' is gated for engine '%s': no validated replicated-data adapter is available here. Declared gates: brms (all types), inla-spde (residual/spatial latent-mean diagnostics).",
    type, object@engine), "agrigeostat_error_bayes")
}

#' Compare compatible Bayesian models using PSIS-LOO
#'
#' Ordinary (pointwise) PSIS-LOO: it estimates leave-one-observation
#' -out predictive performance, not spatial/block transfer. Fits
#' must share the same response, observations and coordinates;
#' Pareto-k diagnostics are reported and warned above 0.7, and
#' elpd differences versus the best model carry their standard
#' errors.
#' @export
gs_loo <- function(..., moment_match = FALSE) {
  fits <- list(...)
  if (length(fits) < 1L)
    .gs_abort("Supply at least one Bayesian fit.",
              "agrigeostat_error_bayes")
  if (is.null(names(fits)))
    names(fits) <- paste0("model", seq_along(fits))
  ok <- vapply(fits, function(x)
    .gs_is_s7(x, GeoStatFit) && x@method == "bayes" &&
      x@engine == "brms", logical(1))
  if (!all(ok))
    .gs_abort("PSIS-LOO here is restricted to compatible brms fits with pointwise log likelihoods.",
              "agrigeostat_error_bayes")
  # Same data/response/coordinates, or the comparison is meaningless.
  ref <- fits[[1]]
  ref_y <- ref@data[[ref@response]]
  ref_xy <- .gs_coords(ref@data)
  for (i in seq_along(fits)) {
    f <- fits[[i]]
    if (!identical(f@response, ref@response) ||
        nrow(f@data) != nrow(ref@data) ||
        !isTRUE(all.equal(as.numeric(f@data[[f@response]]),
                          as.numeric(ref_y))) ||
        !isTRUE(all.equal(.gs_coords(f@data), ref_xy)))
      .gs_abort(sprintf(
        "Fit '%s' does not share the response, observations and coordinates of fit '%s'; PSIS-LOO comparisons across different data are refused.",
        names(fits)[i], names(fits)[1]), "agrigeostat_error_bayes")
  }
  .gs_require("loo", "PSIS-LOO comparison")
  objs <- lapply(fits, function(x)
    brms::loo(x@engine_fit, moment_match = moment_match))
  tab <- do.call(rbind, lapply(seq_along(objs), function(i) {
    est <- objs[[i]]$estimates
    pk <- loo::pareto_k_values(objs[[i]])
    data.frame(model = names(objs)[i],
               elpd_loo = est["elpd_loo", "Estimate"],
               se_elpd = est["elpd_loo", "SE"],
               p_loo = est["p_loo", "Estimate"],
               looic = est["looic", "Estimate"],
               max_pareto_k = max(pk, na.rm = TRUE),
               n_pareto_k_gt_0.7 = sum(pk > 0.7, na.rm = TRUE),
               n_pareto_k_gt_1 = sum(pk > 1, na.rm = TRUE),
               stringsAsFactors = FALSE)
  }))
  best <- which.max(tab$elpd_loo)
  tab$elpd_diff_vs_best <- tab$elpd_loo - tab$elpd_loo[best]
  tab$se_elpd_diff <- NA_real_
  if (length(objs) > 1L) {
    cmp <- tryCatch(loo::loo_compare(objs), error = function(e) NULL)
    if (!is.null(cmp)) {
      # loo_compare rows are ordered best-first with elpd_diff/se_diff
      # relative to the best; map back by model name when available.
      rn <- rownames(cmp)
      for (i in seq_len(nrow(tab))) {
        j <- match(names(objs)[i], rn)
        if (!is.na(j)) tab$se_elpd_diff[i] <- cmp[j, "se_diff"]
      }
    }
  }
  if (any(tab$n_pareto_k_gt_0.7 > 0L))
    .gs_warn(sprintf(
      "PSIS-LOO Pareto-k > 0.7 for %d observation(s) across models (max k = %.3f): importance-sampling LOO is unreliable for those points; use moment matching, K-fold CV, or refits. Ordinary PSIS-LOO is pointwise, not spatial/block validation.",
      sum(tab$n_pareto_k_gt_0.7), max(tab$max_pareto_k)),
      "agrigeostat_warning_loo")
  GeoStatCompare(
    table = tibble::as_tibble(tab), criterion = "elpd_loo",
    metadata = list(
      method = "PSIS-LOO",
      estimand = "pointwise_leave_one_observation_out_not_spatial_block",
      objects = objs, moment_match = moment_match,
      best_model = names(objs)[best]))
}
