test_that("empirical variogram equals direct gstat call", {
  d <- make_soil()
  a <- gs_variogram(d, pH, lag=75, n_lags=6)
  b <- gstat::variogram(pH~1, d, width=75, cutoff=450)
  expect_equal(a@data$gamma, b$gamma, tolerance=1e-10)
  expect_equal(a@data$np, b$np)
})

test_that("OK prediction agrees with direct gstat", {
  d <- make_soil(); e <- gs_variogram(d,pH,lag=75,n_lags=6)
  vf <- gs_fit_variogram(vgm_spec("Sph"), e)
  fit <- gs_spec(d,"pH",variogram=vf,method="ok") |> gs_fit()
  p <- d[1:4,,drop=FALSE]
  a <- gs_predict(fit,p)$prediction
  b <- gstat::krige(pH~1,d,p,model=vf@backend_fit,debug.level=0)$var1.pred
  expect_equal(a,b,tolerance=1e-8)
})

test_that("simple and universal kriging contracts are explicit", {
  d <- make_soil()
  expect_error(gs_spec(d,"pH",method="sk"), class="agrigeostat_error_spec")
  expect_error(gs_spec(d,"pH",method="uk"), class="agrigeostat_error_spec")
  sk <- gs_spec(d,"pH",method="sk",mean=mean(d$pH)) |> gs_fit()
  uk <- gs_spec(d,"pH",method="uk",covariates="elevation_m") |> gs_fit()
  expect_true(S7::S7_inherits(sk,GeoStatFit))
  expect_true(S7::S7_inherits(uk,GeoStatFit))
})

test_that("block kriging requires block support", {
  d <- make_soil()
  expect_error(gs_spec(d,"pH",method="block"), class="agrigeostat_error_spec")
  b <- gs_spec(d,"pH",method="block",block=c(20,20)) |> gs_fit()
  expect_true(S7::S7_inherits(b,GeoStatFit))
})
