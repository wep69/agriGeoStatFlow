make_multivar <- function(){
  d <- make_soil(); xy <- sf::st_coordinates(d)
  d$P_mg_dm3 <- 18 + 0.06*xy[,1] - 0.025*xy[,2] + 2*d$pH
  d$clay_pct <- 31 + 0.015*xy[,2] - 0.01*xy[,1] + 0.8*d$pH
  d
}

test_that("cross variogram contains direct and cross components", {
  d <- make_multivar()
  v <- gs_cross_variogram(d, pH, c("P_mg_dm3","clay_pct"), lag=75, n_lags=6)
  expect_true(S7::S7_inherits(v, GeoStatVariogram))
  expect_true(isTRUE(v@settings$cross))
  expect_setequal(v@settings$variables, c("pH","P_mg_dm3","clay_pct"))
  expect_gte(length(unique(as.character(v@data$id))), 3L)
})

test_that("LMC is positive semidefinite after gstat fitting", {
  d <- make_multivar(); v <- gs_cross_variogram(d, pH, "P_mg_dm3", lag=75, n_lags=6)
  lmc <- gs_lmc(v, models="Sph")
  expect_true(S7::S7_inherits(lmc, GeoStatLMC))
  ev <- unlist(lmc@eigenvalues, use.names=FALSE)
  expect_true(all(ev[is.finite(ev)] >= -1e-8))
})

test_that("cokriging primary prediction equals raw fitted gstat object", {
  d <- make_multivar(); fit <- gs_interpolate_multi(d, pH, "P_mg_dm3")
  nd <- d[1:5,,drop=FALSE]
  a <- gs_predict(fit, nd)$prediction
  b <- stats::predict(gs_engine_fit(fit), nd, debug.level=0)$pH.pred
  expect_equal(a,b,tolerance=1e-8)
})
