testthat::test_that("Bayesian specifications validate without optional engines", {
  p <- prior_spec(range=list(value=500,prob=.05),sigma=2,nugget=1,fixed=5)
  testthat::expect_true(S7::S7_inherits(p, PriorSpec))
  s <- make_soil()
  m <- mesh_auto(s)
  testthat::expect_true(S7::S7_inherits(m, MeshSpec))
  testthat::expect_equal(length(m@max_edge), 2L)
})

testthat::test_that("data-scaled reference preset resolution is finite", {
  s <- make_soil()
  p <- agriGeoStatFlow:::.gs_prior_resolve(prior_spec(reference=TRUE),s,"pH")
  testthat::expect_gt(p$range$value,0)
  testthat::expect_gt(p$sigma,0)
  testthat::expect_gt(p$fixed,0)
})

testthat::test_that("spTimer contract rejects incomplete panels before engine call", {
  s <- make_soil(); s$date <- as.POSIXct("2026-01-01",tz="UTC") + seq_len(nrow(s))*86400
  testthat::skip_if_not_installed("spTimer")
  testthat::expect_error(gs_bayes(s,pH,engine="sptimer",time="date",n_samples=20,burnin=5),class="agrigeostat_error_bayes")
})

testthat::test_that("Bayesian prediction frame does not require the response", {
  s <- make_soil()
  x <- agriGeoStatFlow:::.gs_bayes_frame(s, response = NULL, covariates = c("elevation_m"))
  testthat::expect_false("pH" %in% names(x))
  testthat::expect_true(all(c(".gs_x", ".gs_y", "elevation_m") %in% names(x)))
})

testthat::test_that("Bayesian engine labels map to installed R package names", {
  testthat::expect_equal(agriGeoStatFlow:::.gs_bayes_engine_package("inla-spde"), "INLA")
  testthat::expect_equal(agriGeoStatFlow:::.gs_bayes_engine_package("spbayes"), "spBayes")
  testthat::expect_equal(agriGeoStatFlow:::.gs_bayes_engine_package("sptimer"), "spTimer")
  testthat::expect_equal(agriGeoStatFlow:::.gs_bayes_engine_package("sdmTMB"), "sdmTMB")
})

testthat::test_that("reference preset is data scaled and finite", {
  s <- make_soil()
  p <- agriGeoStatFlow:::.gs_prior_resolve(prior_spec(reference = TRUE), s, "pH")
  testthat::expect_true(isTRUE(p$reference))
  testthat::expect_true(all(is.finite(c(p$range$value, p$sigma, p$fixed))))
})
