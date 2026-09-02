test_that("LOOCV returns canonical diagnostics", {
  d <- make_soil(); fit <- gs_spec(d,"pH",method="ok") |> gs_fit(); cv <- gs_cv(fit)
  expect_true(S7::S7_inherits(cv,GeoStatCV))
  expect_true(all(c("me","rmse","mean_se","rms_std") %in% names(cv@metrics)))
  expect_equal(nrow(cv@predictions),nrow(d))
})

test_that("backend is preserved", {
  d <- make_soil(); fit <- gs_spec(d,"pH",method="ok") |> gs_fit()
  expect_s3_class(gs_engine_fit(fit),"gstat")
})
