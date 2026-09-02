test_that("MLSpec validates quantiles and tree settings", {
  x <- ml_ranger(num_trees = 250L, quantiles = c(.1,.5,.9))
  expect_true(S7::S7_inherits(x, MLSpec))
  expect_equal(x@num_trees, 250L)
  expect_error(ml_ranger(quantiles=c(.5,.1)), "quantiles")
})

test_that("gs_ml uses spatial folds and ranger predictions", {
  skip_if_not_installed("ranger")
  d <- gs_data("agri_ml_mapping", response="yield_t_ha", coords=c("x","y"), crs=31985)
  d <- d[1:120,]
  fit <- gs_ml(d, yield_t_ha, c("ndvi","elevation_m","EC_dS_m","clay_g_kg"), learner=ml_ranger(num_trees=80L), resampling=spcv_kmeans(k=4), seed=808)
  expect_equal(fit@method,"ml")
  expect_equal(sort(unique(fit@provenance$cv_predictions$row_id)), seq_len(nrow(d)))
  direct <- ranger::ranger(dependent.variable.name="yield_t_ha", data=sf::st_drop_geometry(d)[,c("yield_t_ha","ndvi","elevation_m","EC_dS_m","clay_g_kg")], num.trees=80L, quantreg=TRUE, importance="permutation", num.threads=1L, replace=TRUE, sample.fraction=1, seed=808)
  expect_equal(fit@engine_fit$predictions, direct$predictions, tolerance=1e-12)
})

test_that("QRF predictions preserve requested quantile columns", {
  skip_if_not_installed("ranger")
  d <- gs_data("agri_ml_mapping", response="yield_t_ha", coords=c("x","y"), crs=31985)[1:120,]
  fit <- gs_ml(d, yield_t_ha, c("ndvi","elevation_m","EC_dS_m"), learner=ml_ranger(num_trees=80L), resampling=spcv_kmeans(k=4), seed=809)
  q <- gs_predict(fit, d[1:7,], type="quantile", quantiles=c(.1,.5,.9))
  expect_true(all(c("q10","q50","q90") %in% names(q)))
  expect_true(all(q$q10 <= q$q50 & q$q50 <= q$q90))
})

test_that("residual kriging uses cross-fitted residuals", {
  skip_if_not_installed("ranger")
  d <- gs_data("agri_ml_mapping", response="yield_t_ha", coords=c("x","y"), crs=31985)[1:140,]
  fit <- gs_ml(d, yield_t_ha, c("ndvi","elevation_m","EC_dS_m","clay_g_kg"), learner=ml_ranger(num_trees=80L), resampling=spcv_kmeans(k=5), seed=810)
  rk <- gs_residual_kriging(fit, crossfit=TRUE)
  expect_equal(rk@method,"rk")
  expect_true(isTRUE(rk@provenance$crossfit))
  pr <- gs_predict(rk,d[1:5,])
  expect_true(all(is.finite(pr$prediction)))
})

test_that("AOA returns DI and AOA with CAST folds", {
  skip_if_not_installed("ranger"); skip_if_not_installed("CAST")
  d <- gs_data("agri_ml_mapping", response="yield_t_ha", coords=c("x","y"), crs=31985)[1:120,]
  fit <- gs_ml(d, yield_t_ha, c("ndvi","elevation_m","EC_dS_m"), learner=ml_ranger(num_trees=80L), resampling=spcv_kmeans(k=4), seed=811)
  a <- gs_aoa(fit,d[1:10,])
  expect_true(S7::S7_inherits(a,GeoStatSurface))
  expect_true(all(c("DI","AOA") %in% names(a@data)))
  expect_true(all(a@data$AOA %in% c(0L,1L)))
})

test_that("model explanations carry a spatial caution", {
  skip_if_not_installed("ranger")
  d <- gs_data("agri_ml_mapping", response="yield_t_ha", coords=c("x","y"), crs=31985)[1:120,]
  fit <- gs_ml(d, yield_t_ha, c("ndvi","elevation_m","EC_dS_m"), learner=ml_ranger(num_trees=80L), resampling=spcv_kmeans(k=4), seed=812)
  ex <- gs_explain(fit,"permutation")
  expect_true(S7::S7_inherits(ex,GeoStatExplain))
  expect_match(ex@metadata$spatial_caution,"causality")
})


test_that("gs_cv honors Geo-ML spatial-validation contracts", {
  skip_if_not_installed("ranger")
  d <- gs_data("agri_ml_mapping", response = "yield_t_ha", coords = c("x","y"), crs = 31985)
  rs <- spcv_blocks(k = 3, seed = 801)
  fit <- gs_ml(d, yield_t_ha, c("elevation_m","ndvi","EC_dS_m"), learner = ml_ranger(num_trees = 50), resampling = rs, seed = 801)
  cv0 <- gs_cv(fit, scheme = "stored")
  expect_s7_class(cv0, GeoStatCV)
  expect_equal(cv0@metrics$rmse, fit@provenance$cv_metrics$rmse)
  cv1 <- gs_cv(fit, scheme = rs, seed = 802)
  expect_s7_class(cv1, GeoStatCV)
  expect_true(all(is.na(cv1@predictions$se)))
})
