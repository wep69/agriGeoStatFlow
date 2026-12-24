# Phase 1 regression tests: one block per audited blocker, plus a
# known-truth coverage control. Deterministic seeds throughout.

gp_field <- function(xy, psill = 1, range = 300, nugget = 0.1) {
  d <- as.matrix(dist(xy)); S <- psill * exp(-d / range)
  diag(S) <- diag(S) + nugget
  as.numeric(t(chol(S + diag(1e-10, nrow(xy)))) %*% rnorm(nrow(xy)))
}
mk_sf <- function(xy, z, extra = list()) {
  d <- data.frame(x = xy[,1], y = xy[,2], z = z)
  for (nm in names(extra)) d[[nm]] <- extra[[nm]]
  sf::st_as_sf(d, coords = c("x","y"), crs = 31985)
}

test_that("B1: spatial CV evaluates the declared model, paired folds", {
  set.seed(101); xy <- cbind(runif(120,0,1000), runif(120,0,1000))
  d <- mk_sf(xy, gp_field(xy))
  true_fit <- gs_fit(gs_spec(d,"z",variogram=vgm_spec("Exp",nugget=0.1,psill=1,range=300,fit=FALSE)))
  absurd   <- gs_fit(gs_spec(d,"z",variogram=vgm_spec("Gau",nugget=0,psill=5,range=20,fit=FALSE)))
  cv_t <- gs_cv(true_fit, spcv_blocks(k=5), seed=42)
  cv_a <- gs_cv(absurd,   spcv_blocks(k=5), seed=42)
  expect_false(isTRUE(all.equal(cv_t@metrics$rmse, cv_a@metrics$rmse)))
  expect_lt(cv_t@metrics$rmse, cv_a@metrics$rmse)
  expect_identical(cv_t@predictions$fold, cv_a@predictions$fold)
  expect_match(cv_t@metadata$estimand, "training folds only")
  # seed declared in the spec is honoured and reproducible
  cv_s1 <- gs_cv(true_fit, spcv_blocks(k=5, seed=7))
  cv_s2 <- gs_cv(true_fit, spcv_blocks(k=5, seed=7))
  expect_equal(cv_s1@metrics$rmse, cv_s2@metrics$rmse)
})

test_that("B1/B9: metrics never reward missing predictions", {
  m <- agriGeoStatFlow:::.gs_metrics(c(1,2,3,4), c(1,2,NA,NA))
  expect_true(is.na(m$rmse)); expect_equal(m$n_missing_prediction, 2L)
  expect_equal(m$rmse_complete, 0)
  d <- make_soil(); fit <- gs_fit(gs_spec(d,"pH"))
  expect_error(gs_cv(fit, metrics="bogus"), class="agrigeostat_error_cv")
  part <- gs_subset(d, p=0.7, scheme="spatial", seed=3)
  expect_true("mae" %in% names(gs_validate(fit, part)@metrics))
})

test_that("B1: duplicated coordinates share a fold and warn", {
  d <- make_soil(); d2 <- rbind(d, d[1:4,]); d2$pH[49:52] <- d2$pH[49:52] + 0.5
  expect_warning(gs_spec(d2,"pH"), class="agrigeostat_warning_duplicates")
  folds <- agriGeoStatFlow:::.gs_spatial_folds(d2, spcv_blocks(k=3), seed=1)
  for (f in folds) {
    key_tr <- agriGeoStatFlow:::.gs_coord_key(d2[f$train,])
    key_te <- agriGeoStatFlow:::.gs_coord_key(d2[f$test,])
    expect_length(intersect(key_tr, key_te), 0L)
  }
})

test_that("B2: bootstrap is predictive, labelled, with MCSE and failures counted", {
  set.seed(202); xy <- cbind(runif(80,0,1000), runif(80,0,1000))
  d <- mk_sf(xy, gp_field(xy))
  xyte <- cbind(runif(20,0,1000), runif(20,0,1000)); dte <- mk_sf(xyte, rep(0,20))
  fit <- suppressWarnings(gs_fit(gs_spec(d,"z",variogram=vgm_spec("Exp"))))
  b <- gs_bootstrap(fit, dte, n=29, scheme="variogram", seed=5)
  expect_true(b@metadata$predictive)
  expect_equal(b@metadata$n_failed + b@n, 29L)
  expect_match(b@metadata$interpretation, "Predictive")
  u <- gs_uncertainty(b, "interval")
  expect_true(all(c("mcse_lower","mcse_upper","n_rep","n_missing_rep") %in% names(u@data)))
  expect_true(all(u@data$upper > u@data$lower))
  # sensitivity labelling for IDW
  fit_idw <- gs_fit(gs_spec(d,"z",method="idw"))
  b_idw <- gs_bootstrap(fit_idw, dte, n=9, scheme="spatial_blocks", seed=5)
  expect_false(b_idw@metadata$predictive)
  expect_warning(gs_uncertainty(b_idw,"interval"), class="agrigeostat_warning_bootstrap")
})

test_that("B2/B9: uncertainty refuses degenerate replicate sets", {
  d <- make_soil(); fit <- gs_fit(gs_spec(d,"pH"))
  s <- gs_simulate(fit, d, nsim=5, seed=9)
  expect_error(gs_uncertainty(s,"se"), class="agrigeostat_error_uncertainty")
  M <- matrix(c(1,NA,NA,NA, 1,2,3,4), nrow=2, byrow=TRUE)
  fake <- GeoStatBootstrap(predictions=M, scheme="variogram", n=4L, level=0.95,
                           seed=numeric(), metadata=list(predictive=TRUE))
  expect_warning(u <- gs_uncertainty(fake,"interval"),
                 class="agrigeostat_warning_uncertainty")
  expect_true(is.na(u@data$lower[1])); expect_equal(u@data$n_rep[1], 1L)
  cov <- suppressWarnings(gs_uncertainty(fake,"coverage",truth=c(1,2.5)))
  expect_equal(cov@data$n_used, 1L); expect_true(is.finite(cov@data$mcse_coverage))
})

test_that("B3: UK variogram comes from trend residuals", {
  set.seed(404); xy <- cbind(runif(150,0,1000), runif(150,0,1000))
  z <- 2 + 0.004*xy[,1] - 0.003*xy[,2] + gp_field(xy, psill=0.5, range=250, nugget=0.05)
  d <- mk_sf(xy, z, list(xc=xy[,1], yc=xy[,2]))
  uk <- suppressWarnings(gs_fit(gs_spec(d,"z",method="uk",covariates=c("xc","yc"))))
  expect_match(uk@provenance$variogram_source, "trend_residuals")
  expect_lt(sum(uk@variogram_fit@model$psill), 2)  # raw-response sill was ~5
  expect_error(gs_spec(d,"z",method="ok",covariates="xc"),
               class="agrigeostat_error_spec")
})

test_that("B4: LMC range is fitted; nested LMC is an explicit error", {
  set.seed(505); xy <- cbind(runif(120,0,1000), runif(120,0,1000))
  a <- gp_field(xy, psill=0.6, nugget=0); z1 <- a + gp_field(xy, psill=0.4, nugget=0.05)
  z2 <- a + gp_field(xy, psill=0.4, nugget=0.05)
  d <- mk_sf(xy, z1, list(w=z2))
  emp <- gs_cross_variogram(d, "z", "w")
  lmc <- gs_lmc(emp, models="Exp")
  expect_true(lmc@diagnostics$range_fitted)
  fitted_range <- lmc@gstat_object$model$z$range[2]
  expect_false(isTRUE(all.equal(fitted_range, max(emp@data$dist)/3)))
  expect_error(gs_lmc(emp, models=c("Sph","Exp")), class="agrigeostat_error_lmc")
})

test_that("B5: degenerate inputs and invalid parameters are explicit errors", {
  d <- make_soil(); d$const <- 3
  expect_error(gs_spec(d,"const"), class="agrigeostat_error_data")
  d$pH[1] <- NA
  expect_error(gs_spec(d,"pH"), class="agrigeostat_error_data")
  d <- make_soil()
  expect_error(gs_variogram(d,"pH",n_lags=0), class="agrigeostat_error_variogram")
  expect_error(gs_variogram(d,"pH",direction=999), class="agrigeostat_error_variogram")
  expect_error(gs_variogram(d,"pH",tolerance=-10), class="agrigeostat_error_variogram")
  expect_error(vgm_spec("Mat",kappa=-1), class="agrigeostat_error_variogram")
  expect_error(gs_spec(d,"pH",bogus_arg=1), class="agrigeostat_error_spec")
  expect_error(gs_spec(d,"pH",neighborhood=nb(min_n=10000L)),
               class="agrigeostat_error_spec")
  # anisotropy convention: rotation=90 is east-west major axis
  expect_equal(aniso(0.3, 270)@rotation, 90)
  expect_error(aniso(1.5, 0), class="agrigeostat_error_variogram")
})

test_that("B5: back-transform domain and NST tails are honest", {
  d <- data.frame(y=c(-5, 0.5, 2))
  spec <- transform_spec("boxcox"); spec@lambda <- -1
  expect_warning(out <- gs_transform(d,"y",spec,inverse=TRUE),
                 class="agrigeostat_warning_transform")
  expect_true(is.na(out$y[3]))  # lambda*y+1 < 0: NA, not 0/Inf
  d2 <- data.frame(y=c(10, -1, 0.5))
  expect_warning(out2 <- gs_transform(d2,"y",transform_spec("arcsine"),inverse=TRUE),
                 class="agrigeostat_warning_transform")
  expect_true(all(is.na(out2$y[1:2]))); expect_true(is.finite(out2$y[3]))
  # NST linear tails extrapolate beyond observed extremes
  dd <- make_soil()
  z <- gs_transform(dd,"pH",transform_spec("nst",options=nst_options()))
  st <- attr(z,"agrigeostat_transform")
  probe <- data.frame(pH=c(-5, 5))
  expect_warning(back <- gs_transform(probe,"pH",st,inverse=TRUE),
                 class="agrigeostat_warning_transform")
  expect_lt(back$pH[1], min(dd$pH)); expect_gt(back$pH[2], max(dd$pH))
  st_none <- transform_spec("nst",options=nst_options(tails="none"))
  z2 <- gs_transform(dd,"pH",st_none); st2 <- attr(z2,"agrigeostat_transform")
  expect_warning(back2 <- gs_transform(probe,"pH",st2,inverse=TRUE),
                 class="agrigeostat_warning_transform")
  expect_true(all(is.na(back2$pH)))
})

test_that("B10: orphan specs are wired (meas_error, decluster, ellipse, chunk)", {
  d <- make_soil()
  fit_me <- gs_fit(gs_spec(d,"pH",meas_error=meas_error(variance=0.01,known=TRUE)))
  p_me <- gs_predict(fit_me, d[1:3,])
  expect_true(all(p_me$se > 0))  # filtered: not exact at observed locations
  expect_equal(fit_me@provenance$prediction_target,
               "latent_signal_excluding_measurement_error")
  fit_dc <- suppressWarnings(gs_fit(gs_spec(d,"pH",decluster=decluster(cell=100))))
  expect_true(fit_dc@provenance$declustered)
  fit_el <- gs_fit(gs_spec(d,"pH",neighborhood=nb(shape="ellipse",major=300,minor=100,angle=90)))
  p_el <- gs_predict(fit_el, d[1:5,])
  expect_true(all(is.finite(p_el$prediction)))
  fit <- gs_fit(gs_spec(d,"pH"))
  p_all <- gs_predict(fit, d)
  p_chunk <- gs_predict(fit, d, chunk_size=7)
  expect_equal(p_chunk$prediction, p_all$prediction)
  expect_error(gs_predict(fit, d, chunk_size=0), class="agrigeostat_error_prediction")
})

test_that("known truth: OK with true variogram is calibrated (control)", {
  covs <- c()
  for (f in 1:10) {
    set.seed(600+f)
    xytr <- cbind(runif(150,0,1000),runif(150,0,1000))
    xyte <- cbind(runif(200,0,1000),runif(200,0,1000))
    zz <- gp_field(rbind(xyte,xytr))
    fit <- gs_fit(gs_spec(mk_sf(xytr,zz[201:350]),"z",
                          variogram=vgm_spec("Exp",nugget=0.1,psill=1,range=300,fit=FALSE)))
    p <- gs_predict(fit, mk_sf(xyte,rep(0,200)))
    covs <- c(covs, mean(abs(zz[1:200]-p$prediction) <= 1.96*p$se))
  }
  expect_gt(mean(covs), 0.90); expect_lt(mean(covs), 0.99)
})

test_that("ranking: calibrated rms_std beats overconfident", {
  cmp <- GeoStatCompare(
    table=tibble::tibble(candidate_id=c("over","cal"),status="ok",
                         rmse=c(1,1),me=c(0,0),rms_std=c(0.2,1.0)),
    criterion="rmse", metadata=list())
  z <- gs_rank_models(cmp, criteria=c("rmse","rms_std"), pareto=TRUE)
  expect_equal(z@table$candidate_id[1], "cal")
})
