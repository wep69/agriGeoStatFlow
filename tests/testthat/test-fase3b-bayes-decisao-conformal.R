# Phase 3B: Bayesian layer (prior translation/enforcement, INLA
# marginal quantiles, HDI/pd/ROPE, mandatory diagnostics), decision
# products from replicates (exceedance, ccdf, expected loss,
# management zones), labelled conformal, and communication
# integration distinguishing posterior from ensemble frequency.
# Known-truth checks included; optional engines are never required
# for the declaration-error tests.

b3i <- function(nm) getFromNamespace(nm, "agriGeoStatFlow")

mk_sim <- function(M, conditional = TRUE) {
  GeoStatSimulation(data = M, nsim = as.integer(ncol(M)),
                    conditional = conditional, engine = "gstat",
                    seed = 1, support = "points", provenance = list())
}

test_that("prior translation states meaning per engine; ignored explicit prior errors", {
  s <- make_soil()
  p <- prior_spec(range = list(value = 300, prob = 0.1), sigma = 1,
                  nugget = 0.3, fixed = 2)
  res <- b3i(".gs_prior_resolve")(p, s, "pH")
  for (eng in c("inla-spde", "brms", "spbayes", "sptimer", "sdmTMB")) {
    tab <- b3i(".gs_prior_translation")(eng, p, res, "gaussian")
    expect_true(all(c("range", "sigma", "nugget", "fixed") %in%
                      tab$component), info = eng)
    expect_true(all(nzchar(tab$meaning)), info = eng)
  }
  tab_inla <- b3i(".gs_prior_translation")("inla-spde", p, res, "gaussian")
  expect_equal(tab_inla$status[tab_inla$component == "range"],
               "translated")
  expect_match(tab_inla$meaning[tab_inla$component == "range"],
               "P(range < 300) = 0.1", fixed = TRUE)
  tab_brms <- b3i(".gs_prior_translation")("brms", p, res, "gaussian")
  expect_equal(tab_brms$status[tab_brms$component == "range"],
               "approximate_translation")
  expect_match(tab_brms$meaning[tab_brms$component == "range"],
               "NOT the practical range", fixed = TRUE)
  # range_prob is a sub-declaration brms/spbayes cannot honour.
  expect_true("range_prob" %in% tab_brms$component)
  expect_equal(tab_brms$status[tab_brms$component == "range_prob"],
               "ignored")
  # Explicit prior ignored by the engine: named error, before any
  # optional engine is required (spTimer/spBayes need not exist).
  expect_error(
    gs_bayes(s, pH, engine = "sptimer", time = "elevation_m",
             priors = prior_spec(sigma = 1)),
    class = "agrigeostat_error_prior_ignored")
  expect_error(
    gs_bayes(s, pH, engine = "spbayes",
             priors = prior_spec(range = 300, sigma = 1)),
    class = "agrigeostat_error_prior_ignored")
  expect_error(
    gs_bayes(s, pH, engine = "sdmTMB",
             priors = prior_spec(nugget = 0.3)),
    class = "agrigeostat_error_prior_ignored")
  # sdmTMB joint PC: range without sigma cannot be honoured.
  expect_error(
    gs_bayes(s, pH, engine = "sdmTMB",
             priors = prior_spec(range = 300)),
    class = "agrigeostat_error_prior_ignored")
  # Declared escape hatch warns by name instead of erroring, then
  # proceeds to the engine gate (missing engine or panel error).
  expect_warning(
    tryCatch(
      gs_bayes(s, pH, engine = "sptimer", time = "elevation_m",
               priors = prior_spec(
                 sigma = 1,
                 options = list(allow_ignored_priors = TRUE))),
      error = function(e) NULL),
    class = "agrigeostat_warning_prior_ignored")
  # Unknown prior options / range elements are refused.
  expect_error(prior_spec(options = list(bogus = 1)),
               class = "agrigeostat_error_prior")
  expect_error(prior_spec(range = list(value = 10, bogus = 1)),
               class = "agrigeostat_error_prior")
  expect_error(prior_spec(reference = "yes"),
               class = "agrigeostat_error_prior")
})

test_that("reference prior is declared empirical; bayes input validation", {
  s <- make_soil()
  # Reference preset components ignored by sptimer warn (not error),
  # and the empirical nature warns too; panel error still follows
  # when the engine exists, engine-missing error otherwise.
  w <- testthat::capture_warnings(
    tryCatch(gs_bayes(s, pH, engine = "sptimer", time = "elevation_m"),
             error = function(e) NULL))
  expect_true(any(grepl("Reference-preset", w)))
  expect_true(any(grepl("data-scaled empirical", w)))
  # Unknown dots, mesh/time misuse, NA and family-invalid response
  # error before the engine is required.
  expect_error(gs_bayes(s, pH, engine = "brms", bogus = 1),
               "Unknown gs_bayes")
  expect_error(gs_bayes(s, pH, engine = "brms", mesh = mesh_auto(s)),
               "mesh.*no effect")
  expect_error(gs_bayes(s, pH, engine = "brms", time = "elevation_m"),
               "time.*no effect")
  s_na <- s; s_na$pH[1] <- NA
  expect_error(gs_bayes(s_na, pH, engine = "inla-spde"),
               "missing/non-finite")
  s_bin <- s; s_bin$pH <- rep(c(0, 2), length.out = nrow(s))
  expect_error(gs_bayes(s_bin, pH, engine = "inla-spde",
                        family = stats::binomial()),
               "0/1")
  expect_error(gs_bayes(s, pH, engine = "brms", chains = 0),
               "chains")
  expect_error(gs_bayes(s, pH, engine = "brms", iter = 100,
                        warmup = 100),
               "warmup")
})

test_that("HDI/pd/ROPE from draws match known-truth normal posterior", {
  set.seed(20261224)
  M <- matrix(rnorm(3 * 20000, mean = 2, sd = 0.5), nrow = 3)
  summ <- b3i(".gs_posterior_summary")(
    M, level = 0.95, probs = c(0.05, 0.5, 0.95),
    threshold = 2, delta = 0.25, source = "posterior_test_draws")
  expect_equal(summ$interval_type, rep("posterior_hdi", 3))
  # HDI of a symmetric posterior ~ ETI ~ mean +/- 1.96 sd.
  expect_true(all(abs(summ$hdi_lower - (2 - 1.96 * 0.5)) < 0.05))
  expect_true(all(abs(summ$hdi_upper - (2 + 1.96 * 0.5)) < 0.05))
  expect_true(all(abs(summ$q5 - (2 - 1.645 * 0.5)) < 0.05))
  expect_true(all(abs(summ$prob_gt_threshold - 0.5) < 0.02))
  expect_true(all(summ$pd >= 0.5 & summ$pd < 0.55))
  # ROPE [1.75, 2.25] mass for N(2, 0.5^2) = Phi(.5)-Phi(-.5).
  expect_true(all(abs(summ$rope_pct -
                        (pnorm(0.5) - pnorm(-0.5))) < 0.02))
  expect_true(all(is.finite(summ$mcse_mean) & summ$mcse_mean > 0))
  expect_true(all(is.finite(summ$mcse_prob_gt)))
  expect_true(all(summ$ess > 10000))
  # HDI coverage of the truth over repeated posteriors centred at
  # the truth with known SD: measured, not presumed.
  set.seed(7)
  cover <- replicate(200, {
    z <- rnorm(2000, mean = 0, sd = 1)
    h <- b3i(".gs_hdi_draws")(z, 0.9)
    h[1] <= 0 && 0 <= h[2]
  })
  expect_true(mean(cover) > 0.99)  # posterior centred at truth
  # ROPE declaration discipline.
  expect_error(b3i(".gs_rope_resolve")(NULL, 0.1, NULL), "threshold")
  expect_error(b3i(".gs_rope_resolve")(1, 0.1, c(0, 2)), "either")
  expect_equal(b3i(".gs_rope_resolve")(1, 0.1, NULL), c(0.9, 1.1))
})

test_that("INLA marginal quantiles honour any prob (no silent NA)", {
  # Gaussian marginal grid N(1, 0.5^2): analytic quantiles known.
  x <- seq(-2, 4, length.out = 1201)
  marg <- cbind(x, dnorm(x, mean = 1, sd = 0.5))
  summ <- b3i(".gs_inla_marginal_summary")(
    list(marg, marg), level = 0.9, probs = c(0.05, 0.5, 0.95),
    threshold = 1, delta = 0.5)
  expect_true(all(is.finite(summ$q5)))
  expect_true(all(abs(summ$q5 - (1 - 1.645 * 0.5)) < 0.02))
  expect_true(all(abs(summ$q95 - (1 + 1.645 * 0.5)) < 0.02))
  expect_true(all(abs(summ$posterior_mean - 1) < 0.01))
  expect_true(all(abs(summ$posterior_sd - 0.5) < 0.01))
  expect_true(all(abs(summ$hdi_lower - (1 - 1.645 * 0.5)) < 0.03))
  expect_true(all(abs(summ$prob_gt_threshold - 0.5) < 0.01))
  expect_true(all(abs(summ$rope_pct -
                        (pnorm(1) - pnorm(-1))) < 0.01))
  expect_true(all(is.na(summ$mcse_mean)))  # deterministic marginal
  expect_equal(summ$source, rep("posterior_inla_marginal", 2))
  # Degenerate marginal errors by name instead of NA quantiles.
  expect_error(b3i(".gs_inla_marginal_summary")(list(NULL)),
               "silent NA")
})

test_that("sampling diagnostics: NA R-hat and divergences fail, burn-in excluded", {
  skip_if_not_installed("posterior")
  set.seed(3)
  # Two chains, one parameter: well-behaved draws.
  dr <- posterior::as_draws_array(array(
    rnorm(500 * 2), dim = c(500, 2, 1),
    dimnames = list(NULL, NULL, "mu")))
  ok <- b3i(".gs_stan_checks")(
    dr, list(divergences = 0L, max_treedepth = 8, bfmi = 0.9,
             status = "ok"), 1.01, 100, 100)
  expect_true(ok$checks$convergence_ok)
  # Divergences fail even with perfect R-hat/ESS.
  div <- b3i(".gs_stan_checks")(
    dr, list(divergences = 5L, max_treedepth = 10, bfmi = 0.9,
             status = "ok"), 1.01, 100, 100)
  expect_false(div$checks$convergence_ok)
  expect_match(div$checks$convergence_status, "divergent")
  # Constant draws: R-hat is NA and counts as not converged.
  dr_const <- posterior::as_draws_array(array(
    rep(1, 500 * 2), dim = c(500, 2, 1),
    dimnames = list(NULL, NULL, "mu")))
  const <- b3i(".gs_stan_checks")(
    dr_const, list(divergences = 0L, max_treedepth = 8, bfmi = 0.9,
                   status = "ok"), 1.01, 100, 100)
  expect_false(const$checks$convergence_ok)
  expect_true(const$checks$n_rhat_na >= 1)
  # Unavailable sampler diagnostics are a named failure, not a pass.
  unav <- b3i(".gs_stan_checks")(
    dr, list(divergences = NA_integer_, max_treedepth = NA_real_,
             bfmi = NA_real_,
             status = "sampler_diagnostics_unavailable_rstan_missing"),
    1.01, 100, 100)
  expect_false(unav$checks$convergence_ok)
  # Single chain: ESS uses post-burn-in draws only.
  set.seed(4)
  M <- cbind(mu = c(rep(100, 500), rnorm(500)))
  sc <- b3i(".gs_single_chain_checks")(M, burnin = 500, ess_thr = 100,
                                      "test")
  expect_equal(sc$checks$n_draws_post_burnin, 500L)
  expect_equal(sc$checks$rhat_status, "single_chain_no_rhat")
  expect_true(sc$checks$min_ess > 200)
  expect_error(b3i(".gs_single_chain_checks")(M, 1000, 100, "test"),
               "burn-in")
})

test_that("exceedance/ccdf/expected loss match analytic Gaussian truth", {
  set.seed(20261224)
  n_loc <- 20; n_rep <- 4000
  # Correlated field: common factor + independent part, so the
  # block mean variance is known analytically.
  common <- rnorm(n_rep, sd = 0.6)
  M <- matrix(rnorm(n_loc * n_rep, mean = 5, sd = 0.8), nrow = n_loc) +
    rep(common, each = n_loc)
  sim <- mk_sim(M)
  exc <- gs_uncertainty(sim, type = "exceedance", threshold = 5,
                        direction = "gt")
  expect_equal(exc@metadata$probability_type, "ensemble_frequency")
  expect_true(all(abs(exc@data$probability - 0.5) < 0.04))
  expect_true(all(is.finite(exc@data$mcse_probability)))
  expect_true(is.na(exc@level))
  expect_error(gs_uncertainty(sim, type = "exceedance"), "threshold")
  expect_error(gs_uncertainty(sim, type = "exceedance", threshold = 5,
                              bogus = 1), "inapplicable")
  # Block mean ~ N(5, 0.6^2 + 0.8^2/20); ccdf at 5.6 known.
  ccdf <- gs_uncertainty(sim, type = "ccdf", threshold = 5,
                         thresholds = c(4.4, 5, 5.6))
  sd_block <- sqrt(0.36 + 0.64 / n_loc)
  truth <- 1 - pnorm(c(4.4, 5, 5.6), mean = 5, sd = sd_block)
  expect_true(all(abs(ccdf@data$prob_block_mean_gt - truth) < 0.03))
  expect_equal(ccdf@metadata$weights_status,
               "equal_weights_declared_default")
  af <- ccdf@metadata$area_fraction_summary
  expect_true(abs(af$expected_area_fraction - 0.5) < 0.03)
  expect_equal(af$interval_type, "ensemble_frequency_quantile")
  # Expected deficit loss at threshold = mean: sd * phi(0).
  el <- gs_uncertainty(sim, type = "expected_loss", threshold = 5,
                       direction = "le", unit_cost = 2)
  sd_loc <- sqrt(0.36 + 0.64)
  expect_true(all(abs(el@data$expected_loss -
                        2 * sd_loc * dnorm(0)) < 0.06))
  expect_true(all(abs(el@data$prob_loss_positive - 0.5) < 0.04))
  expect_true(is.finite(el@metadata$weighted_mean_loss_summary$mean))
  # NA replicates counted; joint statistic NA for incomplete reps.
  M2 <- M; M2[1, 1:100] <- NA
  ccdf2 <- suppressWarnings(gs_uncertainty(
    mk_sim(M2), type = "ccdf", thresholds = 5))
  expect_equal(ccdf2@data$n_missing_rep[1], 100L)
  exc2 <- suppressWarnings(gs_uncertainty(
    mk_sim(M2), type = "exceedance", threshold = 5))
  expect_equal(exc2@data$n_missing_rep[1], 100L)
})

test_that("management zones carry assignment stability; sensitivity refused", {
  set.seed(11)
  # Two well-separated groups of locations.
  M <- rbind(matrix(rnorm(10 * 500, mean = 2, sd = 0.3), nrow = 10),
             matrix(rnorm(10 * 500, mean = 8, sd = 0.3), nrow = 10))
  zones <- gs_uncertainty(mk_sim(M), type = "management_zones",
                          n_zones = 2, threshold = 5, seed = 11,
                          n_boot = 50)
  expect_equal(sort(unique(zones@data$zone)), c(1L, 2L))
  expect_true(all(zones@data$zone[1:10] == 1L))
  expect_true(all(zones@data$zone[11:20] == 2L))
  expect_true(all(zones@data$assignment_stability > 0.9))
  expect_equal(nrow(zones@metadata$zone_summary), 2L)
  expect_match(zones@metadata$spatial_coherence, "not_enforced")
  expect_error(gs_uncertainty(mk_sim(M), type = "management_zones"),
               "n_zones")
  # Sensitivity bootstrap cannot feed decision products silently.
  boot <- GeoStatBootstrap(
    predictions = M, scheme = "spatial_blocks", n = 500L,
    level = 0.95, seed = 1,
    metadata = list(predictive = FALSE))
  expect_error(gs_uncertainty(boot, type = "exceedance",
                              threshold = 5),
               "sensitivity")
  ok <- gs_uncertainty(boot, type = "exceedance", threshold = 5,
                       allow_sensitivity_decision = TRUE)
  expect_match(ok@source, "sensitivity_not_predictive")
})

test_that("posterior surface decision products stay posterior-labelled", {
  set.seed(5)
  d <- make_soil()[1:12, ]
  M <- matrix(rnorm(12 * 2000, mean = 6, sd = 0.4), nrow = 12)
  summ <- b3i(".gs_posterior_summary")(
    M, level = 0.95, probs = c(0.025, 0.5, 0.975),
    threshold = 6, delta = 0.2, source = "posterior_brms_draws")
  surf_data <- sf::st_drop_geometry(d)
  for (nm in names(summ)) surf_data[[nm]] <- summ[[nm]]
  sf::st_geometry(surf_data) <- sf::st_geometry(d)
  surf <- GeoStatSurface(
    data = surf_data, type = "posterior_predictive",
    provenance = list(draws = M, engine = "brms",
                      uncertainty_source = "posterior_brms_draws",
                      interval_type = "posterior_hdi",
                      includes_observation_noise = TRUE))
  hdi <- gs_uncertainty(surf, type = "posterior_hdi", threshold = 6,
                        delta = 0.2)
  expect_equal(hdi@metadata$interval_type, "posterior_hdi")
  expect_true(all(hdi@data$interval_type == "posterior_hdi"))
  exc <- gs_uncertainty(surf, type = "exceedance", threshold = 6)
  expect_equal(exc@metadata$probability_type, "posterior_probability")
  # Ensemble replicates cannot be relabelled posterior HDI.
  expect_error(gs_uncertainty(mk_sim(M), type = "posterior_hdi"),
               "ensemble frequencies")
  # Communication keeps the distinction.
  interp <- gs_table(hdi, "interpretation")
  expect_true(all(interp$status == "posterior_hdi"))
  expect_match(interp$reading[1], "not an ensemble frequency")
  expect_error(gs_table(hdi, "interpretation", threshold = 7),
               "refusing to relabel")
  p <- gs_plot(hdi, "posterior_hdi")
  expect_s3_class(p, "ggplot")
  expect_match(p$labels$subtitle, "posterior statement")
  tab <- gs_table(surf, "posterior")
  expect_true("hdi_lower" %in% names(tab))
  f <- tempfile(fileext = ".md")
  gs_report(hdi, f, title = "Posterior HDI")
  txt <- paste(readLines(f), collapse = "\n")
  expect_match(txt, "posterior_hdi", fixed = TRUE)
  expect_match(txt, "not ensemble frequencies", fixed = TRUE)
})

test_that("conformal: declarations required, split coverage measured, caveats", {
  set.seed(20261224)
  # Known truth: iid calibration + future, split conformal at 90%
  # must cover marginally at >= nominal (finite-sample correction).
  cover <- replicate(60, {
    cal_obs <- rnorm(200); cal_pred <- rep(0, 200)
    fut_obs <- rnorm(200); fut_pred <- rep(0, 200)
    conf <- gs_uncertainty(
      mk_sim(matrix(rnorm(20), nrow = 2)), type = "conformal",
      level = 0.9, prediction = fut_pred,
      calibration = list(observed = cal_obs, predicted = cal_pred),
      calibration_source = "independent_calibration_set_declared",
      exchangeability = "iid_exchangeable_declared",
      estimand = "marginal_new_location_same_design")
    mean(fut_obs >= conf@data$lower & fut_obs <= conf@data$upper)
  })
  expect_true(mean(cover) >= 0.885 && mean(cover) <= 0.94)
  # Declarations are mandatory and named.
  base_args <- list(type = "conformal", level = 0.9,
                    prediction = c(0, 0),
                    calibration = list(observed = rnorm(50),
                                       predicted = rep(0, 50)),
                    calibration_source =
                      "independent_calibration_set_declared",
                    exchangeability = "iid_exchangeable_declared",
                    estimand = "marginal_new_location_same_design")
  sim <- mk_sim(matrix(rnorm(20), nrow = 2))
  a <- base_args; a$exchangeability <- NULL
  expect_error(do.call(gs_uncertainty, c(list(sim), a)),
               "exchangeability")
  a <- base_args; a$estimand <- "conditional_location"
  expect_error(do.call(gs_uncertainty, c(list(sim), a)), "estimand")
  a <- base_args; a$calibration_source <- NULL
  expect_error(do.call(gs_uncertainty, c(list(sim), a)),
               "independent_calibration_set_declared")
  a <- base_args; a$prediction <- NULL
  expect_error(do.call(gs_uncertainty, c(list(sim), a)), "prediction")
  # Guarantee labelling + caveats travel with the product.
  conf <- do.call(gs_uncertainty, c(list(sim), base_args))
  expect_equal(conf@metadata$guarantee,
               "finite_sample_marginal_under_declared_exchangeability")
  expect_true(any(grepl("non-stationarity", conf@metadata$caveats)))
  interp <- gs_table(conf, "interpretation")
  expect_match(interp$reading[1], "NOT conditional")
  p <- gs_plot(conf, "conformal")
  expect_s3_class(p, "ggplot")
  expect_match(p$labels$subtitle, "marginal, not conditional")
  # Level beyond calibration range: unbounded, warned, counted.
  a <- base_args; a$level <- 0.999
  a$calibration <- list(observed = rnorm(20), predicted = rep(0, 20))
  expect_warning(conf2 <- do.call(gs_uncertainty, c(list(sim), a)),
                 "unbounded")
  expect_true(all(!is.finite(conf2@data$width)))
  # Normalised scores need SEs both sides.
  a <- base_args; a$normalized <- TRUE
  expect_error(do.call(gs_uncertainty, c(list(sim), a)),
               "prediction_se")
})

test_that("conformal from CV residuals is approximate-labelled; shift breaks coverage", {
  d <- make_soil()
  fit <- gs_fit(gs_spec(d, "pH", variogram = vgm_spec("Sph")))
  cv <- gs_cv(fit, scheme = spcv_blocks(k = 4, seed = 5))
  conf <- gs_uncertainty(
    cv, type = "conformal", level = 0.9,
    prediction = c(5.5, 5.6),
    exchangeability = "block_exchangeable_declared",
    estimand = "marginal_new_block")
  expect_equal(conf@metadata$method, "cv_residual")
  expect_match(conf@metadata$guarantee, "approximate")
  expect_true(all(conf@data$interval_type == "conformal_marginal"))
  # Known-truth failure mode: calibration from one regime, future
  # shifted by +2 SD. Marginal coverage collapses; the product
  # must not claim otherwise (caveats + estimand declaration).
  set.seed(9)
  conf_shift <- gs_uncertainty(
    mk_sim(matrix(rnorm(20), nrow = 2)), type = "conformal",
    level = 0.9, prediction = rep(0, 500),
    calibration = list(observed = rnorm(500), predicted = rep(0, 500)),
    calibration_source = "independent_calibration_set_declared",
    exchangeability = "iid_exchangeable_declared",
    estimand = "marginal_new_location_same_design")
  fut <- rnorm(500, mean = 2)
  cov_shift <- mean(fut >= conf_shift@data$lower &
                    fut <= conf_shift@data$upper)
  expect_true(cov_shift < 0.5)
})

test_that("decision communication: table/plot/report keep source labels", {
  set.seed(2)
  M <- matrix(rnorm(15 * 1000, mean = 5, sd = 1), nrow = 15)
  sim <- mk_sim(M)
  exc <- gs_uncertainty(sim, type = "exceedance", threshold = 5)
  interp <- gs_table(exc, "interpretation")
  expect_match(interp$reading[1], "ensemble frequency")
  expect_error(gs_table(exc, "interpretation", threshold = 6),
               "refusing to relabel")
  expect_s3_class(gs_plot(exc, "exceedance"), "ggplot")
  ccdf <- gs_uncertainty(sim, type = "ccdf", threshold = 5)
  expect_s3_class(gs_plot(ccdf, "ccdf"), "ggplot")
  interp_c <- gs_table(ccdf, "interpretation")
  expect_true("expected_area_fraction" %in% interp_c$item)
  el <- gs_uncertainty(sim, type = "expected_loss", threshold = 5)
  expect_s3_class(gs_plot(el, "expected_loss"), "ggplot")
  zones <- gs_uncertainty(sim, type = "management_zones",
                          n_zones = 3, seed = 2, n_boot = 30)
  expect_s3_class(gs_plot(zones, "management_zones"), "ggplot")
  expect_s3_class(gs_plot(zones, "stability"), "ggplot")
  interp_z <- gs_table(zones, "interpretation")
  expect_match(interp_z$reading[1], "not a posterior probability")
  # Wrong component for the stored type errors, never relabels.
  expect_error(gs_table(exc, "conformal"), "not stored")
  expect_equal(nrow(gs_table(exc, "decision")), 15L)
  f <- tempfile(fileext = ".md")
  gs_report(ccdf, f, title = "ccdf")
  txt <- paste(readLines(f), collapse = "\n")
  expect_match(txt, "ensemble_frequency", fixed = TRUE)
  expect_match(txt, "different estimands", fixed = TRUE)
  # Capabilities registry knows the new native modules.
  caps <- gs_capabilities()
  expect_true(all(c("decision_products", "conformal_labelled",
                    "posterior_hdi") %in% caps$module))
  # API freeze: no new exports.
  expect_equal(length(getNamespaceExports("agriGeoStatFlow")), 139L)
})

test_that("9002: table component, exceedance delta, conformal labels", {
  set.seed(2)
  M <- matrix(rnorm(15 * 200, mean = 5, sd = 1), nrow = 15)
  sim <- mk_sim(M)
  exc <- gs_uncertainty(sim, type = "exceedance", threshold = 5)
  expect_error(gs_table(exc, "conformal"), "not stored")
  expect_error(gs_table(exc, "posterior_hdi"), "not stored")
  expect_error(gs_uncertainty(sim, type = "exceedance",
                               threshold = 5, delta = 0.2),
               "inapplicable")
  summ <- b3i(".gs_posterior_summary")(M, 0.95, c(.05,.5,.95),
    threshold = 5, delta = 0.5, source = "posterior_test")
  expect_true("rope_proportion" %in% names(summ))
  expect_equal(summ$rope_proportion, summ$rope_pct)
})

test_that("spBayes posterior prediction works without response in newdata (9003 smoke regression)", {
  skip_if_not_installed("spBayes")
  skip_if_not_installed("sf")
  set.seed(7)
  xy <- expand.grid(x = seq(0, 400, length.out = 8), y = seq(0, 300, length.out = 6))
  d <- xy; d$pH <- 5.4 + 0.0012*d$x + rnorm(nrow(d), sd = 0.05)
  s <- sf::st_as_sf(d, coords = c("x","y"), crs = 31985)
  fit <- suppressWarnings(gs_bayes(s, pH, engine = "spbayes",
    priors = prior_spec(sigma = 0.5, nugget = 0.2, fixed = 5),
    n_samples = 600, burnin = 300, seed = 7))
  nd <- s[1:3, ]; nd$pH <- NULL
  surf <- suppressWarnings(gs_posterior_predict(fit, nd, draws = 100, threshold = 5.5, seed = 7))
  expect_equal(nrow(surf@data), 3L)
  expect_true(all(is.finite(surf@data$posterior_mean)))
})

test_that("brms intercept-only GP fit works (9004 smoke regression)", {
  skip_if_not_installed("brms"); skip_if_not_installed("sf")
  set.seed(7)
  xy <- expand.grid(x = seq(0, 400, length.out = 8), y = seq(0, 300, length.out = 6))
  d <- xy; d$pH <- 5.4 + 0.0012*d$x + rnorm(nrow(d), sd = 0.05)
  s <- sf::st_as_sf(d, coords = c("x","y"), crs = 31985)
  fit <- suppressWarnings(gs_bayes(s, pH, engine = "brms",
    priors = prior_spec(range = 200, sigma = 0.5, nugget = 0.2, fixed = 5),
    approx = "hsgp", k = 10, chains = 1, iter = 400, warmup = 200, seed = 7))
  expect_true(inherits(fit, "S7_object") || is.list(fit) || !is.null(fit))
})
