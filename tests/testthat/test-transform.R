test_that("log transformation round trips", {
  d <- make_soil(); tr <- transform_spec("log")
  z <- gs_transform(d, pH, tr)
  back <- gs_transform(z, pH, attr(z,"agrigeostat_transform"), inverse=TRUE)
  expect_equal(back$pH, d$pH, tolerance=1e-10)
})

test_that("Box-Cox transformation round trips", {
  d <- make_soil(); z <- gs_transform(d, pH, transform_spec("boxcox"))
  back <- gs_transform(z, pH, attr(z,"agrigeostat_transform"), inverse=TRUE)
  expect_equal(back$pH, d$pH, tolerance=1e-7)
})

test_that("arcsine rejects invalid proportions", {
  d <- make_soil(); d$prop <- seq(-.1,1.1,length.out=nrow(d))
  expect_error(gs_transform(d, prop, transform_spec("arcsine")), class="agrigeostat_error_transform")
})

test_that("NST is monotone and invertible at observed values", {
  d <- make_soil(); z <- gs_transform(d, pH, transform_spec("nst", options=nst_options()))
  expect_true(all(diff(z$pH[order(d$pH)]) >= 0))
  back <- gs_transform(z, pH, attr(z,"agrigeostat_transform"), inverse=TRUE)
  expect_equal(back$pH, d$pH, tolerance=1e-7)
})

test_that("model specification does not silently ignore an integrated transform", {
  d <- make_soil()
  expect_error(
    gs_spec(d, "pH", transform = transform_spec("log")),
    class = "agrigeostat_error_transform"
  )
})
