test_that("declustering weights are finite and normalized", {
  d <- make_soil(); w <- gs_decluster(d, pH, decluster(cell=100))
  expect_true(S7::S7_inherits(w, GeoStatDecluster))
  expect_true(all(is.finite(w@weights)))
  expect_equal(sum(w@weights), 1, tolerance=1e-12)
  expect_equal(length(w@weights), nrow(d))
})

test_that("detrending returns residuals and fitted trend", {
  d <- make_soil(); z <- gs_detrend(d, pH, order=2)
  expect_true(S7::S7_inherits(z, GeoStatDetrend))
  expect_equal(nrow(z@data), nrow(d))
  expect_lt(abs(mean(z@residuals)), 1e-8)
})
