# Phase 3A: probabilistic calibration, declared estimand + NNDM/kNNDM,
# Geo-ML anti-leakage/AOA, robust variogram + calculated envelope,
# criterion uncertainty. Known-truth checks included.

f3 <- function(nm) getExportedValue("agriGeoStatFlow", nm)
f3i <- function(nm) getFromNamespace(nm, "agriGeoStatFlow")

test_that("Gaussian/ensemble scores match closed forms and brute force", {
  crps_g <- f3i(".gs_crps_gaussian")
  # CRPS(N(0,1), 0) = 2 phi(0) - 1/sqrt(pi)
  expect_equal(crps_g(0, 0, 1), 2 * dnorm(0) - 1 / sqrt(pi),
               tolerance = 1e-12)
  # Numeric integration check at a non-centre point.
  num <- integrate(function(x) (pnorm(x, 1, 2) - (x >= 3))^2,
                   -30, 30)$value
  expect_equal(crps_g(3, 1, 2), num, tolerance = 1e-6)
  expect_true(is.na(crps_g(NA, 0, 1)))
  expect_true(is.na(crps_g(0, 0, 0)))

  iscore <- f3i(".gs_interval_score")
  expect_equal(iscore(5, 4, 6, 0.8), 2)
  expect_equal(iscore(3, 4, 6, 0.8), 2 + 10 * 1)
  expect_equal(iscore(7, 4, 6, 0.8), 2 + 10 * 1)

  M <- matrix(c(-1, 0.5, 2,  0, 1, 3), nrow = 2, byrow = TRUE)
  brute <- vapply(1:2, function(i) {
    z <- M[i, ]; obs <- c(0.2, 1.5)[i]
    mean(abs(z - obs)) - 0.5 * mean(abs(outer(z, z, "-")))
  }, numeric(1))
  expect_equal(f3i(".gs_crps_ensemble")(c(0.2, 1.5), M), brute,
               tolerance = 1e-12)
  expect_equal(f3i(".gs_pit_ensemble")(c(0.5, 1.5), M),
               c((1 + 0.5) / 3, 2 / 3))
})

test_that("known-truth calibration: calibrated vs overconfident", {
  set.seed(11)
  n <- 4000
  obs <- rnorm(n)
  cal <- f3i(".gs_calibration_gaussian")(obs, rep(0, n), rep(1, n))
  cov95 <- cal$table$coverage[cal$table$level == 0.95]
  expect_true(abs(cov95 - 0.95) < 4 * cal$table$mcse_coverage[4])
  expect_true(abs(cal$summary$pit_mean - 0.5) < 0.03)
  expect_true(cal$summary$pit_ks < 0.03)
  # Overconfident SE (half the true SD): coverage collapses, CRPS worse.
  over <- f3i(".gs_calibration_gaussian")(obs, rep(0, n), rep(0.5, n))
  expect_true(over$table$coverage[4] < 0.80)
  expect_true(over$summary$crps > cal$summary$crps)
  expect_true(over$summary$pit_sd > cal$summary$pit_sd)
  # NA counted, never dropped silently.
  obs2 <- obs; obs2[1:10] <- NA
  cal2 <- f3i(".gs_calibration_gaussian")(obs2, rep(0, n), rep(1, n))
  expect_equal(cal2$table$n_missing[1], 10L)
  expect_equal(cal2$summary$n_missing, 10L)
})

test_that("gs_uncertainty calibration/coverage carry CRPS and PIT", {
  set.seed(12)
  truth <- rnorm(30)
  M <- matrix(rnorm(30 * 400, mean = rep(truth, 400), sd = 0.5),
              nrow = 30)
  sim <- GeoStatSimulation(data = M, nsim = 400L, conditional = TRUE,
                           engine = "gstat", seed = 12,
                           support = "points", provenance = list())
  unc <- gs_uncertainty(sim, type = "calibration", truth = truth,
                        levels = c(0.5, 0.95))
  expect_equal(unc@type, "calibration")
  expect_equal(nrow(unc@data), 2L)
  expect_true(all(c("coverage", "mcse_coverage", "interval_score",
                    "n_missing") %in% names(unc@data)))
  expect_true(is.finite(unc@metadata$calibration_summary$crps))
  expect_equal(length(unc@metadata$pit), 30L)
  interp <- gs_table(unc, "interpretation")
  expect_true(all(c("coverage_50", "coverage_95", "crps") %in%
                    interp$item))
  expect_error(gs_table(unc, "interpretation", level = 0.8),
               "refusing to relabel")
  p <- gs_plot(unc, "calibration")
  expect_s3_class(p, "ggplot")
  pp <- gs_plot(unc, "pit")
  expect_s3_class(pp, "ggplot")
  cov <- gs_uncertainty(sim, type = "coverage", truth = truth)
  expect_true(all(c("crps", "pit_mean", "pit_ks") %in% names(cov@data)))
  expect_error(gs_uncertainty(sim, type = "calibration"),
               "truth")
  expect_error(gs_uncertainty(sim, type = "interval", bogus = 1),
               "Unknown")
})

test_that("CV stores calibration, estimand, NN distances; metrics NA rule", {
  d <- make_soil()
  fit <- gs_fit(gs_spec(d, "pH", variogram = vgm_spec("Sph")))
  cv <- gs_cv(fit, scheme = spcv_blocks(k = 4, seed = 5),
              metrics = c("rmse", "crps", "coverage_95", "pit_mean"))
  expect_true(all(c("pit", "crps", "interval_score_95", "nn_dist") %in%
                    names(cv@predictions)))
  expect_true(is.finite(cv@metrics$crps))
  expect_equal(cv@metadata$estimand_type, "held_out_blocks")
  expect_true(!is.null(cv@metadata$calibration))
  expect_equal(nrow(cv@metadata$calibration), 4L)
  expect_true(all(is.finite(cv@predictions$nn_dist)))
  tab <- gs_table(cv, "calibration")
  expect_equal(nrow(tab), 4L)
  nn <- gs_table(cv, "nn_distances")
  expect_equal(nn$source[1], "train_test_nn")
  p <- gs_plot(cv, "pit")
  expect_s3_class(p, "ggplot")
  pc <- gs_plot(cv, "calibration")
  expect_match(pc$labels$subtitle, "held_out_blocks", fixed = TRUE)
  interp <- gs_table(cv, "interpretation")
  expect_true("crps" %in% interp$item)
  # LOO estimand is interpolation, declared.
  cv_loo <- gs_cv(fit, scheme = "loo")
  expect_equal(cv_loo@metadata$estimand_type, "interpolation")
  # Declared extrapolation without matching warns and is recorded.
  expect_warning(
    cv_ex <- gs_cv(fit, scheme = spcv_blocks(
      k = 4, seed = 5, estimand = "extrapolation_new_area")),
    "not.*distance-matched|WARNING")
  expect_equal(cv_ex@metadata$estimand_status,
               "declared_extrapolation_without_distance_matching")
})

test_that("kNNDM matches train-test distances to prediction support", {
  set.seed(21)
  xy <- cbind(runif(120, 0, 1000), runif(120, 0, 1000))
  # Prediction support far from the sample: large target NN distances.
  pred_xy <- cbind(runif(200, 1500, 2500), runif(200, 0, 1000))
  spec <- spcv_blocks(k = 5, seed = 7,
                      nndm = list(mode = "knndm",
                                  prediction_xy = pred_xy))
  expect_equal(spec@options$nndm$mode, "knndm")
  expect_error(spcv_blocks(k = 5, nndm = list(mode = "knndm")),
               "prediction_xy")
  expect_error(spcv_blocks(k = 5, estimand = "interpolation",
                           nndm = list(mode = "knndm",
                                       prediction_xy = pred_xy)),
               "contradicts")
  folds <- f3i(".gs_spatial_folds")(
    mk_sf(xy, rnorm(120)), spec, seed = 7)
  diag <- attr(folds, "nndm_diagnostics")
  expect_true(!is.null(diag))
  # Matched folds must be much closer to the target distribution
  # than random folds are.
  set.seed(7)
  fid <- sample(rep(1:5, length.out = 120))
  dloc <- as.matrix(dist(xy)); diag(dloc) <- Inf
  nn_random <- vapply(1:120, function(i)
    min(dloc[i, fid != fid[i]]), numeric(1))
  w_random <- f3i(".gs_wasserstein1")(nn_random, diag$target_nn)
  expect_true(diag$wasserstein1 < w_random)
  expect_true(median(diag$realised_nn) > median(nn_random))
  # Every location held out exactly once per rep; duplicates together.
  tests <- unlist(lapply(folds, function(f) f$test))
  expect_equal(sort(tests), 1:120)
})

test_that("NNDM leave-location-out excludes closer training points", {
  set.seed(22)
  xy <- cbind(runif(40, 0, 500), runif(40, 0, 500))
  pred_xy <- cbind(runif(100, 800, 1200), runif(100, 0, 500))
  # A declared buffer radius with nndm would be a silent no-op:
  # refused at declaration (1.2.0.9002); blocks/kmeans carry nndm.
  expect_error(spcv_buffer(radius = 10,
                           nndm = list(mode = "nndm",
                                       prediction_xy = pred_xy)),
               "no effect")
  spec <- spcv_blocks(nndm = list(mode = "nndm",
                                  prediction_xy = pred_xy,
                                  min_train = 5))
  folds <- f3i(".gs_spatial_folds")(mk_sf(xy, rnorm(40)), spec,
                                    seed = 3)
  expect_equal(length(folds), 40L)
  diag <- attr(folds, "nndm_diagnostics")
  expect_equal(diag$mode, "nndm")
  expect_true(all(vapply(folds, function(f)
    length(intersect(f$train, f$test)) == 0L, logical(1))))
})

test_that("ML leakage guard: response copy, duplicates, coordinates", {
  set.seed(31)
  n <- 60
  xy <- cbind(runif(n, 0, 500), runif(n, 0, 500))
  ndvi <- runif(n); elev <- runif(n, 100, 200)
  y <- 2 + 3 * ndvi + rnorm(n, sd = 0.2)
  d <- mk_sf(xy, y, list(ndvi = ndvi, elevation_m = elev,
                         y_copy = 2 * y + 1, ndvi2 = ndvi,
                         x_coord = xy[, 1]))
  names(d)[names(d) == "z"] <- "yield"
  lrn <- ml_ranger(num_trees = 40L)
  rs <- spcv_kmeans(k = 4, seed = 1)
  expect_error(gs_ml(d, "yield", c("ndvi", "y_copy"),
                     learner = lrn, resampling = rs, seed = 1),
               "target leakage")
  expect_error(gs_ml(d, "yield", c("ndvi", "ndvi2"),
                     learner = lrn, resampling = rs, seed = 1),
               "identical columns")
  expect_error(gs_ml(d, "yield", c("ndvi", "x_coord"),
                     learner = lrn, resampling = rs, seed = 1),
               "Coordinate predictor")
  expect_warning(
    fit <- gs_ml(d, "yield", c("ndvi", "x_coord"),
                 learner = ml_ranger(num_trees = 40L,
                   allow_coordinate_predictors = TRUE),
                 resampling = rs, seed = 1),
    "Coordinate predictor")
  expect_equal(fit@provenance$leakage_guard$coordinate_predictors,
               "x_coord")
  expect_error(gs_ml(d, "yield", "ndvi", learner = lrn,
                     resampling = rs, seed = 1, bogus = 1),
               "Unknown gs_ml")
})

test_that("ML preprocess is refit inside folds; AOA default declared", {
  skip_if_not_installed("ranger")
  set.seed(32)
  n <- 80
  xy <- cbind(runif(n, 0, 500), runif(n, 0, 500))
  ndvi <- runif(n); elev <- runif(n, 100, 200)
  y <- 2 + 3 * ndvi + 0.01 * elev + rnorm(n, sd = 0.2)
  d <- mk_sf(xy, y, list(ndvi = ndvi, elevation_m = elev))
  names(d)[names(d) == "z"] <- "yield"
  # Centre/scale fitted on the training part only: the function
  # records the training means it was given.
  seen <- new.env(); seen$means <- numeric()
  pp <- function(train, test) {
    seen$means <- c(seen$means, mean(train$ndvi))
    m <- mean(train$ndvi); s <- sd(train$ndvi)
    train$ndvi <- (train$ndvi - m) / s
    test$ndvi <- (test$ndvi - m) / s
    list(train = train, test = test)
  }
  fit <- gs_ml(d, "yield", c("ndvi", "elevation_m"),
               learner = ml_ranger(num_trees = 40L, preprocess = pp),
               resampling = spcv_kmeans(k = 4, seed = 2), seed = 2)
  # 2 batch-probe calls + 4 folds + 1 full fit, with fold means
  # differing from global mean.
  expect_equal(length(seen$means), 7L)
  expect_true(any(abs(seen$means - mean(ndvi)) > 1e-6))
  expect_match(fit@provenance$leakage_guard$preprocess,
               "transductive", fixed = TRUE)
  expect_equal(
    fit@provenance$leakage_guard$preprocess_batch_probe$status,
    "no_batch_dependence_detected")
  expect_equal(fit@provenance$leakage_guard$response_copy_check,
               "no_copy_detected_by_declared_checks")
  # AOA: skip requires a reason; declared skip is recorded.
  expect_error(gs_predict(fit, d[1:5, ], aoa = "skip_declared"),
               "aoa_skip_reason")
  pr <- gs_predict(fit, d[1:5, ], aoa = "skip_declared",
                   aoa_skip_reason = "unit test")
  expect_equal(attr(pr, "agrigeostat_aoa")$status, "skipped_declared")
  if (requireNamespace("CAST", quietly = TRUE)) {
    pr2 <- gs_predict(fit, d[1:10, ])
    expect_true(all(c("DI", "AOA") %in% names(pr2)))
    expect_equal(attr(pr2, "agrigeostat_aoa")$status, "computed")
    expect_true(!is.null(attr(pr2, "agrigeostat_aoa")$threshold_source))
  }
  # Residual kriging: in-sample needs explicit declaration.
  expect_error(gs_residual_kriging(fit, crossfit = FALSE),
               "allow_insample_residuals")
  rk <- gs_residual_kriging(fit, crossfit = TRUE)
  expect_true(isTRUE(rk@provenance$crossfit))
  expect_true(!is.null(rk@provenance$crossfit_info))
})

test_that("robust variogram estimators and calculated envelope", {
  set.seed(41)
  xy <- as.matrix(expand.grid(x = seq(0, 400, by = 50),
                              y = seq(0, 400, by = 50)))
  z <- gp_field(xy, psill = 1, range = 250, nugget = 0.05)
  d <- mk_sf(xy, z)
  emp_m <- gs_variogram(d, "z", estimator = "matheron")
  emp_ch <- gs_variogram(d, "z", estimator = "cressie_hawkins")
  emp_med <- gs_variogram(d, "z", estimator = "median")
  expect_equal(emp_ch@settings$estimator, "cressie_hawkins")
  expect_equal(emp_med@settings$estimator, "median")
  expect_true(all(is.finite(emp_med@data$gamma)))
  # Own Cressie-Hawkins pair computation matches gstat's.
  own <- f3i(".gs_empirical_gamma")(
    xy, z, emp_ch@settings$lag, emp_ch@settings$n_lags,
    emp_ch@settings$cutoff, estimator = "cressie_hawkins")
  expect_equal(own$gamma, emp_ch@data$gamma, tolerance = 1e-6)
  # Outlier contamination: robust estimators move less than Matheron.
  z2 <- z; z2[1] <- z2[1] + 30
  d2 <- mk_sf(xy, z2)
  jump <- function(est)
    max(gs_variogram(d2, "z", estimator = est)@data$gamma) /
      max(gs_variogram(d, "z", estimator = est)@data$gamma)
  expect_true(jump("median") < jump("matheron"))
  expect_true(jump("cressie_hawkins") < jump("matheron"))

  fit <- gs_fit_variogram(vgm_spec("Sph"), emp_m,
                          envelope = list(nsim = 99, level = 0.9,
                                          seed = 42,
                                          method = "parametric"))
  env <- fit@diagnostics$envelope
  expect_true(!is.null(env))
  expect_true(all(c("dist", "lower", "upper", "mcse_lower",
                    "n_failed", "level", "method") %in% names(env)))
  expect_true(all(env$lower <= env$upper))
  expect_equal(fit@diagnostics$envelope_meta$method, "parametric")
  tab <- gs_table(fit, "envelope")
  expect_equal(nrow(tab), nrow(env))
  p <- gs_plot(fit)
  expect_match(p$labels$subtitle, "calculated parametric",
               fixed = TRUE)
  interp <- gs_table(fit, "interpretation")
  expect_true("envelope_empirical_inside_fraction" %in% interp$item)
  # Bootstrap-of-locations envelope is labelled differently.
  fit_b <- gs_fit_variogram(
    vgm_spec("Sph"), emp_m,
    envelope = list(nsim = 99, seed = 42,
                    method = "bootstrap_locations"))
  expect_match(fit_b@diagnostics$envelope_meta$interpretation,
               "not a model-adequacy", fixed = TRUE)
  # No envelope stored: component errors instead of inventing one.
  fit0 <- gs_fit_variogram(vgm_spec("Sph"), emp_m)
  expect_error(gs_table(fit0, "envelope"), "No calculated")
  expect_error(gs_fit_variogram(vgm_spec("Sph"), emp_m, bogus = 1),
               "Unknown")
  # Envelope through gs_spec options.
  fit2 <- gs_fit(gs_spec(d, "z", variogram = vgm_spec("Sph"),
                         variogram_estimator = "median",
                         variogram_envelope = list(nsim = 59,
                                                   seed = 1)))
  expect_equal(fit2@variogram_fit@empirical@settings$estimator,
               "median")
  expect_true(!is.null(fit2@variogram_fit@diagnostics$envelope))
})

test_that("envelope coverage on known truth (pointwise, approx)", {
  # Simulate fields from a known model; the parametric envelope from
  # the true model should contain the empirical gamma at roughly the
  # nominal pointwise rate across lags/replicates.
  set.seed(43)
  xy <- as.matrix(expand.grid(x = seq(0, 400, by = 50),
                              y = seq(0, 400, by = 50)))
  inside <- logical()
  for (r in 1:6) {
    z <- gp_field(xy, psill = 1, range = 250, nugget = 0.05)
    d <- mk_sf(xy, z)
    emp <- gs_variogram(d, "z")
    fit <- gs_fit_variogram(
      vgm_spec("Exp", nugget = 0.05, psill = 1, range = 250,
               fit = FALSE),
      emp, envelope = list(nsim = 199, level = 0.9, seed = 100 + r))
    env <- fit@diagnostics$envelope
    g <- emp@data$gamma[seq_len(nrow(env))]
    inside <- c(inside, g >= env$lower & g <= env$upper)
  }
  expect_true(mean(inside) > 0.6 && mean(inside) <= 1)
})

test_that("compare criterion uncertainty: paired folds, NA status", {
  d <- make_soil()
  f1 <- gs_fit(gs_spec(d, "pH", variogram = vgm_spec("Sph")))
  f2 <- gs_fit(gs_spec(d, "pH", variogram = vgm_spec("Exp")))
  scheme <- spcv_blocks(k = 5, seed = 9)
  cv1 <- gs_cv(f1, scheme = scheme)
  cv2 <- gs_cv(f2, scheme = scheme)
  cmp <- gs_compare(sph = cv1, exp = cv2, criterion = "rmse",
                    rank = TRUE, n_boot = 399, seed = 3)
  tab <- cmp@table
  expect_true(all(c("criterion_se", "criterion_lower",
                    "criterion_upper", "diff_vs_best", "diff_lower",
                    "diff_upper", "n_folds",
                    "criterion_uncertainty_status") %in% names(tab)))
  expect_true(all(is.finite(tab$criterion_se)))
  expect_true(all(tab$criterion_lower <= tab$rmse &
                    tab$rmse <= tab$criterion_upper + 1e-9))
  best <- which.min(tab$rmse)
  expect_equal(tab$diff_vs_best[best], 0)
  expect_true(isTRUE(cmp@metadata$criterion_uncertainty_paired))
  interp <- gs_table(cmp, "interpretation", criterion = "rmse")
  expect_true(any(grepl("fold-bootstrap|fold-cluster",
                        interp$reading)))
  expect_true(all(is.finite(interp$lower)))
  p <- gs_plot(cmp, "rmse")
  expect_match(p$labels$subtitle, "fold-cluster bootstrap",
               fixed = TRUE)
  # Reproducible under the declared seed.
  cmp2 <- gs_compare(sph = cv1, exp = cv2, criterion = "rmse",
                     n_boot = 399, seed = 3)
  expect_equal(cmp2@table$criterion_se[order(cmp2@table$model)],
               tab$criterion_se[order(tab$model)])
  # Criterion without row replicate: NA with named status.
  cmp3 <- gs_compare(sph = cv1, exp = cv2, criterion = "mean_se",
                     n_boot = 199, seed = 3)
  # mean_se is row-computable; use a stored-only criterion instead:
  cv_bad <- cv1
  cv_bad@metrics$bogus_metric <- 1
  cv2_bad <- cv2
  cv2_bad@metrics$bogus_metric <- 2
  cmp4 <- gs_compare(a = cv_bad, b = cv2_bad,
                     criterion = "bogus_metric", n_boot = 199)
  expect_true(all(is.na(cmp4@table$criterion_se)))
  expect_true(all(cmp4@table$criterion_uncertainty_status ==
                    "no_row_replicate_for_criterion"))
  interp4 <- gs_table(cmp4, "interpretation",
                      criterion = "bogus_metric",
                      criterion_direction = "lower")
  expect_true(any(grepl("not a significance", interp4$reading)))
})

test_that("criterion uncertainty known truth: SE shrinks with folds", {
  mk_cv <- function(nfold, seed) {
    set.seed(seed)
    rows <- do.call(rbind, lapply(seq_len(nfold), function(f) {
      obs <- rnorm(10); pred <- obs + rnorm(10, sd = 0.5)
      tibble::tibble(row_id = ((f - 1) * 10 + 1):(f * 10),
                     observed = obs, predicted = pred, se = 0.5,
                     error = pred - obs, fold = f, rep = 1L)
    }))
    GeoStatCV(predictions = rows,
              metrics = tibble::tibble(
                rmse = sqrt(mean(rows$error^2)), n = nrow(rows),
                n_used = nrow(rows), n_missing_prediction = 0L),
              engine = "gstat", method = "ok",
              metadata = list(scheme = "blocks"))
  }
  few <- gs_compare(a = mk_cv(4, 1), b = mk_cv(4, 2),
                    criterion = "rmse", n_boot = 399, seed = 5)
  many <- gs_compare(a = mk_cv(40, 1), b = mk_cv(40, 2),
                     criterion = "rmse", n_boot = 399, seed = 5)
  expect_true(mean(many@table$criterion_se) <
                mean(few@table$criterion_se))
  # Fewer than 3 folds: no faked uncertainty.
  tiny <- gs_compare(a = mk_cv(2, 1), b = mk_cv(2, 2),
                     criterion = "rmse", n_boot = 199, seed = 5)
  expect_true(all(is.na(tiny@table$criterion_se)))
  expect_true(all(tiny@table$criterion_uncertainty_status ==
                    "fewer_than_3_folds"))
})

test_that("gs_auto carries criterion uncertainty and calibration cols", {
  d <- make_soil()
  auto <- gs_auto(d, "pH",
                  search = auto_search(transforms = "none",
                                       models = c("Sph", "Exp"),
                                       anisotropy = FALSE),
                  criterion = "rmse",
                  resampling = spcv_blocks(k = 4, seed = 6),
                  seed = 6)
  tab <- auto@comparison@table
  expect_true(all(c("crps", "coverage_95", "criterion_se",
                    "diff_vs_best",
                    "criterion_uncertainty_status") %in% names(tab)))
  ok <- tab$status == "ok"
  expect_true(all(is.finite(tab$criterion_se[ok])))
  expect_true(!is.null(auto@metadata$criterion_uncertainty_method))
  interp <- gs_table(auto, "interpretation", criterion = "rmse")
  expect_true(any(grepl("fold-bootstrap|fold-cluster",
                        interp$reading)))
  rep_file <- tempfile(fileext = ".md")
  gs_report(auto, rep_file)
  txt <- paste(readLines(rep_file), collapse = "\n")
  expect_match(txt, "selection bias", fixed = TRUE)
  expect_false(grepl("No criterion uncertainty is stored", txt,
                     fixed = TRUE))
})
