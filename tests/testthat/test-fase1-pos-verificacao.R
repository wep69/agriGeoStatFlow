# Post-verification regression tests (Phase 1, 1.0.2.9002): nested
# univariate variograms and duplicated locations with >= 2 pairs, the two
# material contestations of the blind verification, plus the safe minors
# (CV row ids, bootstrap failure listing, LMC instability diagnostics).

nested_field <- function(xy) {
  d <- as.matrix(dist(xy))
  sph <- ifelse(d < 500, 1 - 1.5 * (d / 500) + 0.5 * (d / 500)^3, 0)
  S <- 0.45 * exp(-d / 90) + 0.55 * sph
  diag(S) <- diag(S) + 0.05
  as.numeric(t(chol(S + diag(1e-10, nrow(xy)))) %*% rnorm(nrow(xy)))
}

test_that("nested variogram: fit = FALSE keeps declared components exactly", {
  set.seed(11); xy <- cbind(runif(90, 0, 1000), runif(90, 0, 1000))
  d <- mk_sf(xy, nested_field(xy))
  fit <- gs_fit(gs_spec(d, "z", variogram = vgm_spec(
    c("Exp", "Sph"), nugget = 0.05, psill = c(0.45, 0.55),
    range = c(90, 500), fit = FALSE)))
  m <- fit@variogram_fit@model
  expect_equal(as.character(m$model), c("Nug", "Exp", "Sph"))
  expect_equal(m$psill, c(0.05, 0.45, 0.55))
  expect_equal(m$range, c(0, 90, 500))
  expect_equal(fit@variogram_fit@diagnostics$nested_components, 2L)
  p <- gs_predict(fit, d[1:5, ])
  expect_true(all(is.finite(p$prediction)))
  expect_equal(p$prediction, d$z[1:5], tolerance = 1e-6)
})

test_that("nested variogram: fit = TRUE (auto and declared starts) fits and predicts", {
  set.seed(12); xy <- cbind(runif(150, 0, 1000), runif(150, 0, 1000))
  d <- mk_sf(xy, nested_field(xy))
  xyte <- cbind(runif(30, 0, 1000), runif(30, 0, 1000))
  dte <- mk_sf(xyte, rep(0, 30))
  for (vs in list(vgm_spec(c("Sph", "Exp")),
                  vgm_spec(c("Exp", "Sph"), nugget = 0.05,
                           psill = c(0.4, 0.4), range = c(100, 400)))) {
    fit <- suppressWarnings(gs_fit(gs_spec(d, "z", variogram = vs)))
    m <- fit@variogram_fit@model
    expect_equal(nrow(m), 3L)
    expect_true(all(is.finite(m$psill)) && all(m$psill >= 0))
    expect_true(all(is.finite(m$range[-1])) && all(m$range[-1] > 0))
    p <- gs_predict(fit, dte)
    expect_true(all(is.finite(p$prediction)) && all(is.finite(p$se)))
  }
  # Matern component keeps its declared kappa inside a nested structure
  fit_k <- gs_fit(gs_spec(d, "z", variogram = vgm_spec(
    c("Mat", "Exp"), nugget = 0.05, psill = c(0.4, 0.4),
    range = c(150, 400), kappa = 0.7, fit = FALSE)))
  mk <- fit_k@variogram_fit@model
  expect_equal(mk$kappa[as.character(mk$model) == "Mat"], 0.7)
  expect_true(all(is.finite(gs_predict(fit_k, dte)$prediction)))
  # 'Nug' as a component is an explicit package error, not a backend leak
  expect_error(vgm_spec(c("Nug", "Exp")), class = "agrigeostat_error_variogram")
  # nested ST component is refused explicitly, not silently truncated
  expect_error(
    agriGeoStatFlow:::.gs_st_vgm_component(vgm_spec(c("Exp", "Sph"))),
    class = "agrigeostat_error_st")
})

test_that("nested variogram: CV (spatial and LOO) evaluates it, with row ids", {
  set.seed(13); xy <- cbind(runif(80, 0, 1000), runif(80, 0, 1000))
  d <- mk_sf(xy, nested_field(xy))
  fit <- suppressWarnings(gs_fit(gs_spec(d, "z", variogram = vgm_spec(c("Exp", "Sph")))))
  cv <- suppressWarnings(gs_cv(fit, spcv_blocks(k = 4), seed = 3))
  expect_true(is.finite(cv@metrics$rmse))
  expect_equal(cv@metrics$n_missing_prediction, 0L)
  expect_true(all(c("row_id", "x", "y") %in% names(cv@predictions)))
  expect_setequal(cv@predictions$row_id, seq_len(nrow(d)))
  loo <- suppressWarnings(gs_cv(fit, "loo"))
  expect_true(is.finite(loo@metrics$rmse))
  expect_setequal(loo@predictions$row_id, seq_len(nrow(d)))
})

dup_data <- function() {
  set.seed(21); xy <- cbind(runif(80, 0, 1000), runif(80, 0, 1000))
  z <- gp_field(xy, psill = 0.8, range = 220, nugget = 0.08)
  xy2 <- rbind(xy, xy[1:4, ])            # 4 duplicated locations
  z2 <- c(z, z[1:4] + 1)                 # conflicting replicates
  list(d = mk_sf(xy2, z2, list(xc = xy2[, 1])), xy = xy, z = z)
}

test_that("duplicates >= 2 pairs: aggregated prediction works (ok/sk/uk/block/idw)", {
  dd <- dup_data(); d <- dd$d
  expect_warning(spec <- gs_spec(d, "z", variogram = vgm_spec(
    "Exp", nugget = 0.08, psill = 0.8, range = 220, fit = FALSE)),
    class = "agrigeostat_warning_duplicates")
  fit <- gs_fit(spec)
  dup <- fit@provenance$duplicates
  expect_equal(dup$n_duplicated_locations, 4L)
  expect_true(dup$aggregated_for_prediction)
  expect_equal(dup$aggregation, "mean_by_location")
  expect_equal(unname(dup$replicate_counts), rep(2L, 4))
  expect_equal(dup$engine_rows, 80L)
  expect_equal(nrow(fit@data), 84L)      # stored data keep every row
  te <- mk_sf(rbind(dd$xy[1, ], c(500, 500), c(50, 950)), rep(0, 3),
              list(xc = c(dd$xy[1, 1], 500, 50)))
  p <- gs_predict(fit, te)
  expect_true(all(is.finite(p$prediction)) && all(is.finite(p$se)))
  # prediction at a duplicated location is the replicate mean
  expect_equal(p$prediction[1], dd$z[1] + 0.5, tolerance = 1e-6)

  fit_idw <- suppressWarnings(gs_fit(gs_spec(d, "z", method = "idw")))
  expect_equal(gs_predict(fit_idw, te)$prediction[1], dd$z[1] + 0.5,
               tolerance = 1e-8)
  fit_sk <- suppressWarnings(gs_fit(gs_spec(
    d, "z", method = "sk", mean = 0,
    variogram = vgm_spec("Exp", nugget = 0.08, psill = 0.8, range = 220,
                         fit = FALSE))))
  expect_true(all(is.finite(gs_predict(fit_sk, te)$prediction)))
  fit_uk <- suppressWarnings(gs_fit(gs_spec(
    d, "z", method = "uk", covariates = "xc",
    variogram = vgm_spec("Exp", nugget = 0.08, psill = 0.8, range = 220,
                         fit = FALSE))))
  expect_true(all(is.finite(gs_predict(fit_uk, te)$prediction)))
  fit_block <- suppressWarnings(gs_fit(gs_spec(
    d, "z", method = "block", block = c(100, 100),
    variogram = vgm_spec("Exp", nugget = 0.08, psill = 0.8, range = 220,
                         fit = FALSE))))
  expect_true(all(is.finite(gs_predict(fit_block, te)$prediction)))
  # auto variogram + conditional simulation also survive duplicates
  fit_auto <- suppressWarnings(gs_fit(gs_spec(d, "z")))
  expect_true(all(is.finite(gs_predict(fit_auto, te)$prediction)))
  sim <- gs_simulate(fit, te, nsim = 3, seed = 4)
  expect_true(all(is.finite(agriGeoStatFlow:::.gs_sim_matrix(sim))))
})

test_that("duplicates: ellipse custom path aggregates, meas_error filters replicates", {
  dd <- dup_data(); d <- dd$d
  te <- mk_sf(rbind(dd$xy[1, ], c(500, 500)), rep(0, 2))
  fit_el <- suppressWarnings(gs_fit(gs_spec(
    d, "z", neighborhood = nb(shape = "ellipse", major = 600, minor = 300,
                              angle = 45),
    variogram = vgm_spec("Exp", nugget = 0.08, psill = 0.8, range = 220,
                         fit = FALSE))))
  p_el <- gs_predict(fit_el, te)
  expect_true(all(is.finite(p_el$prediction)))
  expect_equal(p_el$prediction[1], dd$z[1] + 0.5, tolerance = 1e-6)
  expect_true(attr(p_el, "agrigeostat_prediction_status")$duplicates_aggregated)

  fit_me <- suppressWarnings(gs_fit(gs_spec(
    d, "z", meas_error = meas_error(variance = 0.08, known = TRUE),
    variogram = vgm_spec("Exp", nugget = 0.08, psill = 0.8, range = 220,
                         fit = FALSE))))
  p_me <- gs_predict(fit_me, te)
  expect_true(all(is.finite(p_me$prediction)) && all(p_me$se > 0))
})

test_that("duplicates: CV finite, same fold, row ids (spatial and LOO)", {
  dd <- dup_data(); d <- dd$d
  fit <- suppressWarnings(gs_fit(gs_spec(
    d, "z", variogram = vgm_spec("Exp", nugget = 0.08, psill = 0.8,
                                 range = 220, fit = FALSE))))
  cv <- suppressWarnings(gs_cv(fit, spcv_blocks(k = 4), seed = 7))
  expect_true(is.finite(cv@metrics$rmse))
  expect_equal(cv@metrics$n_missing_prediction, 0L)
  expect_setequal(cv@predictions$row_id, seq_len(nrow(d)))
  pr <- cv@predictions[order(cv@predictions$row_id), ]
  expect_equal(pr$fold[1:4], pr$fold[81:84])   # replicates share a fold

  loo <- suppressWarnings(gs_cv(fit, "loo"))
  expect_true(is.finite(loo@metrics$rmse))
  expect_equal(loo@metrics$n_missing_prediction, 0L)
  prl <- loo@predictions[order(loo@predictions$row_id), ]
  expect_equal(prl$fold[1:4], prl$fold[81:84])
  expect_equal(prl$predicted[1:4], prl$predicted[81:84])
})

test_that("duplicates: cokriging/indicator/probability predict; DK refuses", {
  dd <- dup_data(); d <- dd$d
  d$w <- d$z * 0.7 + 0.3
  te <- mk_sf(rbind(dd$xy[1, ], c(500, 500)), rep(0, 2))
  expect_warning(fit_cok <- gs_interpolate_multi(d, "z", "w"),
                 class = "agrigeostat_warning_duplicates")
  expect_true(all(is.finite(gs_predict(fit_cok, te)$prediction)))
  expect_true(fit_cok@provenance$duplicates$aggregated_for_prediction)

  th <- as.numeric(quantile(d$z, c(0.35, 0.65)))
  expect_warning(fit_ik <- gs_indicator(d, "z", thresholds = th),
                 class = "agrigeostat_warning_duplicates")
  p_ik <- gs_predict(fit_ik, te, type = "probability")
  ik_cols <- grep("^prob_le_", names(p_ik), value = TRUE)
  expect_true(length(ik_cols) >= 1L &&
              all(is.finite(as.matrix(sf::st_drop_geometry(p_ik)[, ik_cols, drop = FALSE]))))

  expect_warning(fit_pk <- gs_probability(d, "z", threshold = th[1]),
                 class = "agrigeostat_warning_duplicates")
  expect_true(all(is.finite(gs_predict(fit_pk, te,
                                       type = "probability")[[grep(
    "^prob_le_", names(gs_predict(fit_pk, te, type = "probability")))[1]]])))

  expect_error(gs_disjunctive(d, "z", thresholds = th,
                              allow_experimental = TRUE),
               class = "agrigeostat_error_kriging_family")
})

test_that("minors: bootstrap failure listing and LMC instability diagnostics", {
  set.seed(31); xy <- cbind(runif(60, 0, 1000), runif(60, 0, 1000))
  d <- mk_sf(xy, gp_field(xy))
  fit <- suppressWarnings(gs_fit(gs_spec(
    d, "z", method = "idw", neighborhood = nb(radius = 5, min_n = 1L))))
  te <- mk_sf(cbind(c(500, 100), c(500, 100)), c(0, 0))
  expect_error(
    suppressWarnings(gs_bootstrap(fit, te, n = 9, scheme = "spatial_blocks",
                                  seed = 2)),
    "First failures: replicate")
  # LMC diagnostics always carry the instability fields
  d$w <- d$z * 0.6 + gp_field(xy, psill = 0.3, nugget = 0.05)
  lmc <- suppressWarnings(gs_lmc(gs_cross_variogram(d, "z", "w"),
                                 models = "Exp"))
  expect_true(all(c("range_profile_max_dist", "range_near_profile_upper",
                    "sill_to_max_gamma", "range_instability") %in%
                    names(lmc@diagnostics)))
})
