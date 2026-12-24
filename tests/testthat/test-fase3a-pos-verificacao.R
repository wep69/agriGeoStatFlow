# Phase 3A post blind-verification corrections (1.2.0.9002):
# one regression per proven contestation M1-M5 / C1-C6 / compare.

pv <- function(nm) getFromNamespace(nm, "agriGeoStatFlow")

test_that("C1: mcse_crps and crps_complete are computed from rows", {
  m <- pv(".gs_metrics")(c(0, 1, 2, 3), c(0.1, 0.9, 2.2, 2.8),
                         rep(0.5, 4))
  expect_true(is.finite(m$mcse_crps) && m$mcse_crps > 0)
  crps_rows <- pv(".gs_crps_gaussian")(c(0, 1, 2, 3),
                                       c(0.1, 0.9, 2.2, 2.8),
                                       rep(0.5, 4))
  expect_equal(m$mcse_crps, sd(crps_rows) / 2)
  expect_equal(m$crps, mean(crps_rows))
  # One missing prediction: headline NA, complete-case finite.
  m2 <- pv(".gs_metrics")(c(0, 1, 2, 3), c(0.1, NA, 2.2, 2.8),
                          rep(0.5, 4))
  expect_true(is.na(m2$crps))
  expect_equal(m2$crps_complete, mean(crps_rows[c(1, 3, 4)]))
})

test_that("C6a: se = 0 is unusable everywhere, counts agree", {
  cal <- pv(".gs_calibration_gaussian")(c(0, 0), c(0, 0), c(0, 1))
  expect_equal(cal$table$n_used[1], 1L)
  expect_equal(cal$summary$n_used, 1L)
  expect_equal(cal$summary$n_unusable_se, 1L)
  cal0 <- pv(".gs_calibration_gaussian")(c(0, 1), c(0, 0), c(0, 0))
  expect_true(all(cal0$table$n_used == 0L))
  expect_true(all(is.na(cal0$table$coverage)))
})

test_that("C6b/c: ensemble NA replicates counted, small ensemble named", {
  set.seed(1)
  M <- matrix(rnorm(20 * 100), nrow = 20)
  M[, 51:100] <- NA
  cal <- pv(".gs_calibration_ensemble")(M, rnorm(20))
  expect_equal(cal$summary$n_missing_replicates, 20L * 50L)
  expect_equal(cal$summary$n_rows_missing_replicates, 20L)
  expect_true(all(grepl("missing_replicates_counted",
                        cal$table$status)))
  small <- pv(".gs_calibration_ensemble")(
    matrix(rnorm(20 * 19), nrow = 20), rnorm(20))
  expect_true(small$summary$small_ensemble)
  expect_true(all(grepl("small_ensemble", small$table$status)))
  sim <- GeoStatSimulation(data = M, nsim = 100L, conditional = TRUE,
                           engine = "gstat", seed = 1,
                           support = "points", provenance = list())
  expect_warning(gs_uncertainty(sim, type = "calibration",
                                truth = rnorm(20)),
                 "missing/non-finite")
  sim_small <- GeoStatSimulation(
    data = matrix(rnorm(20 * 19), nrow = 20), nsim = 19L,
    conditional = TRUE, engine = "gstat", seed = 1,
    support = "points", provenance = list())
  expect_warning(gs_uncertainty(sim_small, type = "coverage",
                                truth = rnorm(20)),
                 "Small ensemble")
})

test_that("C6d: sensitivity label travels on coverage products", {
  set.seed(2)
  M <- matrix(rnorm(15 * 60), nrow = 15)
  boot <- GeoStatBootstrap(predictions = M, scheme = "blocks",
                           n = 60L, level = 0.95, seed = 2,
                           metadata = list(predictive = FALSE))
  cov <- suppressWarnings(
    gs_uncertainty(boot, type = "coverage", truth = rnorm(15)))
  expect_match(cov@source, "sensitivity_not_predictive", fixed = TRUE)
  expect_match(cov@data$source, "sensitivity_not_predictive",
               fixed = TRUE)
  expect_match(cov@metadata$calibration_summary$source,
               "sensitivity_not_predictive", fixed = TRUE)
})

test_that("C2/C3/C4/C5: NNDM status, declarations, min_train filter", {
  xy <- as.matrix(expand.grid(x = seq(0, 50, by = 10),
                              y = seq(0, 50, by = 10)))
  d <- mk_sf(xy, rnorm(nrow(xy)))
  # C3: declarations with no effect are errors at declaration.
  pred_east <- cbind(x = seq(80, 110, by = 10), y = seq(0, 50, by = 10))
  expect_error(spcv_blocks(size = 15, buffer = 20,
                           nndm = list(mode = "knndm",
                                       prediction_xy = pred_east)),
               "no effect")
  expect_error(spcv_blocks(k = 5, reps = 3,
                           nndm = list(mode = "nndm",
                                       prediction_xy = pred_east)),
               "no effect")
  expect_error(spcv_kmeans(k = 5, scale = FALSE,
                           nndm = list(mode = "knndm",
                                       prediction_xy = pred_east)),
               "no effect")
  expect_error(spcv_blocks(k = 5,
                           nndm = list(mode = "knndm", k = 4,
                                       prediction_xy = pred_east)),
               "declared twice")
  # C3d: k above locations is an error, not a silent cap.
  spec_bigk <- spcv_blocks(nndm = list(mode = "knndm", k = 100,
                                       prediction_xy = pred_east))
  expect_error(pv(".gs_spatial_folds")(d, spec_bigk, seed = 1),
               "not silently capped")
  # C2: distant support -> relaxed folds, poor matching, status
  # must not claim distance matching.
  pred_far <- cbind(x = 10000, y = seq(0, 50, by = 10))
  spec_far <- spcv_blocks(nndm = list(mode = "nndm",
                                      prediction_xy = pred_far,
                                      min_train = 5))
  folds <- pv(".gs_spatial_folds")(d, spec_far, seed = 1)
  diag <- attr(folds, "nndm_diagnostics")
  expect_equal(diag$relaxed_folds, 36L)
  expect_equal(length(diag$relaxed_fold_ids), 36L)
  expect_true(diag$relative_wasserstein1 > 0.25)
  info <- pv(".gs_estimand_finalize")(
    pv(".gs_estimand_info")("blocks", NULL, "nndm"), diag)
  expect_equal(info$status, "distance_matching_poor_and_relaxed_folds")
  expect_false(is.null(info$matching_warning))
  # C4: min_train filters candidates instead of erroring when a
  # balanced feasible partition exists (U = 30, k = 5, min 23).
  set.seed(3)
  xy30 <- cbind(runif(30, 0, 100), runif(30, 0, 100))
  d30 <- mk_sf(xy30, rnorm(30))
  spec_mt <- spcv_blocks(k = 5, seed = 7,
                         nndm = list(mode = "knndm",
                                     prediction_xy = pred_east,
                                     min_train = 23))
  for (sd in 1:5) {
    f <- pv(".gs_spatial_folds")(d30, spec_mt, seed = sd)
    expect_true(all(vapply(f, function(z)
      length(unique(z$train)) >= 23L, logical(1))))
  }
  diag_mt <- attr(pv(".gs_spatial_folds")(d30, spec_mt, seed = 7),
                  "nndm_diagnostics")
  expect_true(diag_mt$n_candidates_feasible >= 1L)
  # C5: weighting declared in diagnostics.
  expect_equal(diag$wasserstein1_weighting,
               "unique_locations_per_repetition")
  expect_true(all(diag$nn_distances$weighting ==
                    c("unique_locations_per_repetition",
                      "prediction_support_points")))
})

test_that("compare: coverage_50/80/90 and interval_score_95 direction", {
  mk <- function(err) {
    rows <- do.call(rbind, lapply(1:5, function(f) {
      obs <- rep(0, 20)
      tibble::tibble(row_id = ((f - 1) * 20 + 1):(f * 20),
                     observed = obs, predicted = err, se = 1,
                     error = err, fold = f, rep = 1L)
    }))
    met <- pv(".gs_metrics")(rows$observed, rows$predicted, rows$se)
    GeoStatCV(predictions = rows, metrics = met, engine = "gstat",
              method = "ok", metadata = list(scheme = "blocks"))
  }
  # coverage_50: err 0 covers (cov 1), err 0.67 ~ nominal-ish
  # boundary, err 2 never covers. Nominal-closest must win, not
  # the lowest coverage.
  perfect <- mk(c(rep(0, 10), rep(2, 10)))   # coverage_50 = 0.5
  low <- mk(c(rep(0, 4), rep(2, 16)))        # coverage_50 = 0.2
  high <- mk(c(rep(0, 18), rep(2, 2)))       # coverage_50 = 0.9
  cmp <- gs_compare(perfect = perfect, low = low, high = high,
                    criterion = "coverage_50", rank = TRUE,
                    n_boot = 199, seed = 1)
  expect_equal(cmp@table$model[1], "perfect")
  expect_true(all(is.finite(cmp@table$diff_vs_best)))
  expect_equal(cmp@table$diff_vs_best[cmp@table$model == "low"],
               0.3, tolerance = 1e-9)
  for (crit in c("coverage_80", "coverage_90", "coverage_95",
                 "interval_score_95")) {
    cc <- gs_compare(a = perfect, b = low, criterion = crit,
                     rank = TRUE, n_boot = 199, seed = 1)
    expect_true(all(is.finite(cc@table$diff_vs_best)),
                info = crit)
    expect_false(any(grepl("direction_undeclared",
                           cc@table$criterion_uncertainty_status)),
                 info = crit)
  }
  # se = 0: no fabricated coverage uncertainty.
  zero <- mk(rep(0.5, 20)); zero@predictions$se <- 0
  cmp0 <- gs_compare(a = zero, b = perfect,
                     criterion = "coverage_95", n_boot = 199,
                     seed = 1)
  expect_true(all(is.na(cmp0@table$criterion_se)))
  expect_true(all(cmp0@table$criterion_uncertainty_status ==
                    "missing_or_unusable_se_counted"))
  # Unknown direction: ranking is an error, not ascending sort.
  bogus <- perfect; bogus@metrics$bogus <- 1
  bogus2 <- low; bogus2@metrics$bogus <- 2
  expect_error(gs_compare(a = bogus, b = bogus2,
                          criterion = "bogus", rank = TRUE,
                          n_boot = 199),
               "no declared direction")
})

test_that("gs_rank_models / gs_auto: score scale and early validation", {
  tab <- tibble::tibble(candidate_id = c("a", "b", "c"),
                        status = "ok",
                        me = c(-2, -0.1, 0.5),
                        coverage_95 = c(0.65, 0.95, 1.0),
                        rmse = c(1, 1, 1))
  cmp <- GeoStatCompare(table = tab, criterion = "me",
                        metadata = list())
  expect_equal(gs_rank_models(cmp, criteria = "me",
                              pareto = FALSE)@table$candidate_id[1],
               "b")
  expect_equal(gs_rank_models(cmp, criteria = "coverage_95",
                              pareto = FALSE)@table$candidate_id[1],
               "b")
  # Criterion validated before fitting: error is immediate and
  # names the available set.
  d <- make_soil()
  expect_error(gs_auto(d, "pH", criterion = "coverage_50x"),
               "validated before any candidate")
  expect_error(gs_auto(d, "pH", criterion = "aic"),
               "not available in gs_auto")
  auto <- gs_auto(d, "pH",
                  search = auto_search(transforms = "none",
                                       models = c("Sph", "Exp"),
                                       anisotropy = FALSE),
                  criterion = "coverage_90",
                  resampling = spcv_blocks(k = 4, seed = 6),
                  seed = 6)
  expect_true(all(c("coverage_50", "coverage_80", "coverage_90",
                    "mcse_crps") %in% names(auto@comparison@table)))
  ok <- auto@comparison@table$status == "ok"
  expect_true(all(is.finite(
    auto@comparison@table$diff_vs_best[ok])))
})

test_that("M2/M4: preprocess contract and transduction probe", {
  train <- data.frame(z = 1:10, a = runif(10), b = runif(10))
  test <- data.frame(a = runif(4), b = runif(4))
  run_pp <- function(pp)
    pv(".gs_ml_preprocess")(ml_ranger(preprocess = pp),
                            train, test, c("a", "b"), "z")
  expect_error(run_pp(function(tr, te)
    list(train = tr, test = te[order(-te$a), ])), "reordered")
  expect_error(run_pp(function(tr, te)
    list(train = tr, test = te[1, ])), "expected exactly")
  expect_error(run_pp(function(tr, te)
    list(train = tr[1, ], test = te)), "expected exactly")
  expect_error(run_pp(function(tr, te) {
    tr$z <- log(tr$z); list(train = tr, test = te)
  }), "changed the training response")
  expect_error(run_pp(function(tr, te) {
    te$z <- 1; list(train = tr, test = te)
  }), "introduces the response")
  expect_error(run_pp(function(tr, te)
    list(train = tr[, c("z", "a")], test = te)), "lacks predictor")
  ok <- run_pp(function(tr, te) {
    m <- mean(tr$a); tr$a <- tr$a - m; te$a <- te$a - m
    list(train = tr, test = te)
  })
  expect_equal(nrow(ok$test), 4L)
  expect_false(".agri_row_id" %in% names(ok$test))
  # Transductive centring by the test mean: probe detects it.
  d <- data.frame(z = rnorm(30), a = rnorm(30), b = rnorm(30))
  probe <- pv(".gs_ml_preprocess_probe")(
    ml_ranger(preprocess = function(tr, te) {
      te$a <- te$a - mean(te$a); list(train = tr, test = te)
    }), d, "z", c("a", "b"))
  expect_equal(probe$status, "batch_dependent")
})

test_that("M3: monotone/noised copies and transformed coordinates refused", {
  set.seed(4)
  n <- 80
  xy <- cbind(runif(n, 0, 500), runif(n, 0, 500))
  y <- runif(n, 10, 100)
  guard_of <- function(extra, preds)
    pv(".gs_ml_leakage_guard")(
      mk_sf(xy, y, extra), "z", preds, ml_ranger())
  expect_error(guard_of(list(logz = log(y), a = runif(n)),
                        c("logz", "a")), "derived from the response")
  expect_error(guard_of(list(rk = rank(y), a = runif(n)),
                        c("rk", "a")), "derived from the response")
  expect_error(guard_of(list(noisy = y + rnorm(n, sd = 0.03 * sd(y)),
                             a = runif(n)),
                        c("noisy", "a")), "derived from the response")
  expect_error(guard_of(list(u = xy[, 1] / 1000, a = runif(n)),
                        c("u", "a")), "Coordinate predictor")
  expect_error(guard_of(list(rot = (xy[, 1] + xy[, 2]) / sqrt(2),
                             a = runif(n)),
                        c("rot", "a")), "Coordinate predictor")
  expect_error(guard_of(list(nx = xy[, 1] + rnorm(n, sd = 1),
                             a = runif(n)),
                        c("nx", "a")), "Coordinate predictor")
  g <- guard_of(list(a = runif(n), b = runif(n)), c("a", "b"))
  expect_equal(g$response_copy_check,
               "no_copy_detected_by_declared_checks")
  expect_match(g$response_copy_limitation, "not a proof",
               fixed = TRUE)
})

test_that("M5: AOA computed in preprocessed model space", {
  skip_if_not_installed("ranger"); skip_if_not_installed("CAST")
  set.seed(5)
  n <- 70
  xy <- cbind(runif(n, 0, 500), runif(n, 0, 500))
  a <- runif(n, 0.5, 1.5); b <- runif(n)
  y <- 2 + a^3 + rnorm(n, sd = 0.1)
  d <- mk_sf(xy, y, list(a = a, b = b))
  pp <- function(tr, te) {
    tr$a <- tr$a^3; te$a <- te$a^3; list(train = tr, test = te)
  }
  fit <- gs_ml(d, "z", c("a", "b"),
               learner = ml_ranger(num_trees = 40L, preprocess = pp),
               resampling = spcv_kmeans(k = 4, seed = 1), seed = 1)
  nd <- d[1:6, ]; nd$a <- seq(1, 2.2, length.out = 6)
  aoa <- gs_aoa(fit, nd)
  expect_true(isTRUE(aoa@provenance$aoa$preprocess_applied))
  expect_equal(aoa@provenance$aoa$space,
               "preprocessed_model_space")
  pr <- gs_predict(fit, nd)
  expect_equal(pr$DI, aoa@data$DI)
})

test_that("M1: sparse-bin envelope aligned by bin with NA row + warning", {
  set.seed(6)
  xy <- rbind(cbind(runif(40, 0, 70), runif(40, 0, 70)),
              cbind(runif(40, 1000, 1070), runif(40, 0, 70)),
              c(535, 1200), c(535, 1750))
  z <- c(rnorm(40, 0, 0.1), rnorm(40, 10, 0.1), 0, 0)
  d <- mk_sf(xy, z)
  emp <- gs_variogram(d, "z", lag = 100, cutoff = 1200)
  expect_warning(
    fit <- gs_fit_variogram(
      vgm_spec("Sph"), emp,
      envelope = list(nsim = 39, seed = 15,
                      method = "bootstrap_locations")),
    "insufficient_replicates|fewer than 10")
  env <- fit@diagnostics$envelope
  # Every empirical dist appears at its own row; quantiles are
  # never shifted onto a neighbouring lag.
  expect_true(all(vapply(emp@data$dist, function(dd)
    min(abs(env$dist - dd)) < 1e-6, logical(1))))
  sparse <- env[env$status ==
                  "insufficient_replicates_bin_empty_or_sparse", ]
  expect_true(nrow(sparse) >= 1L)
  expect_true(all(is.na(sparse$lower)))
  ok_rows <- env[is.finite(env$lower), ]
  expect_true(all(ok_rows$lower <= ok_rows$upper))
  meta <- fit@diagnostics$envelope_meta
  expect_equal(meta$n_failed, meta$n_failed_replicates)
  expect_true(meta$n_bins_insufficient >= 1L)
  expect_true(all(env$n_empty_bin >= 0L))
})

test_that("C6e: gs_validate declared estimand checked and warned", {
  d <- make_soil()
  fit <- gs_fit(gs_spec(d, "pH", variogram = vgm_spec("Sph")))
  far <- d[1:8, ]
  sf::st_geometry(far) <- sf::st_set_crs(
    sf::st_geometry(far) + c(5000, 0), sf::st_crs(d))
  expect_warning(
    v1 <- gs_validate(fit, far, estimand = "extrapolation_new_area"),
    "not.*distance-matched|WARNING")
  expect_equal(v1@metadata$estimand_status,
               "declared_extrapolation_without_distance_matching")
  expect_warning(
    v2 <- gs_validate(fit, far, estimand = "interpolation"),
    "extrapolation-like")
  expect_equal(v2@metadata$estimand_status,
               "declared_interpolation_geometry_suspect")
  # LOO cannot be relabelled held_out_blocks.
  expect_error(gs_cv(fit, scheme = "loo",
                     estimand = "held_out_blocks"),
               "contradicts leave-one-location-out")
})
