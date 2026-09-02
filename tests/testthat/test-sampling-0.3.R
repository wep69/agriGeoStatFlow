test_that("sampling specs preserve inferential mode", {
  expect_true(S7::S7_inherits(sampling_spec("balanced", n=10), SamplingSpec))
  expect_equal(sampling_spec("balanced", n=10)@inference, "design_based")
  expect_equal(sampling_spec("clhs", n=10)@inference, "calibration")
  expect_equal(sampling_spec("hexagonal", n=10)@inference, "geometric")
})

test_that("inclusion probabilities are bounded and sum to n", {
  d <- make_soil()
  d$ndvi <- seq(.4,.8,length.out=nrow(d))
  p <- gs_inclusion_probs(d, ~ elevation_m + ndvi, weights=c(2,1), n=12)
  expect_length(p, nrow(d))
  expect_true(all(p >= 0 & p <= 1))
  expect_equal(sum(p), 12, tolerance=1e-8)
})

test_that("random sampling is reproducible and labels design inference", {
  d <- make_soil()
  a <- gs_sample(d, n=12, method="random", seed=260901)
  b <- gs_sample(d, n=12, method="random", seed=260901)
  expect_true(S7::S7_inherits(a, GeoStatDesign))
  expect_equal(sf::st_coordinates(a@sites), sf::st_coordinates(b@sites))
  expect_equal(a@inference, "design_based")
})

test_that("balanced adapter reproduces direct engine selection", {
  skip_if_not_installed("BalancedSampling")
  d <- make_soil(); p <- rep(12/nrow(d), nrow(d)); X <- scale(sf::st_coordinates(d))
  set.seed(260901); idx <- BalancedSampling::lpm2(p, X)
  set.seed(260901); z <- gs_sample(d, n=12, method="balanced", probs=p, seed=260901)
  expect_equal(sf::st_coordinates(z@sites), sf::st_coordinates(d[idx,,drop=FALSE]))
})

test_that("compact partition carries all observations once", {
  d <- make_soil(); p <- gs_partition(d, n_groups=4, min_n=5, seed=260901)
  expect_true(S7::S7_inherits(p, GeoStatPartition))
  expect_length(p@assignment, nrow(d))
  expect_equal(sort(unique(p@assignment)), 1:4)
  expect_true(all(table(p@assignment) >= 5))
})

test_that("balanced legacy sites require certainty inclusion and are retained", {
  skip_if_not_installed("BalancedSampling")
  d <- make_soil(); legacy <- c(2L,11L)
  z <- gs_sample(d,n=12,method="balanced",legacy=legacy,seed=260901)
  cc <- sf::st_coordinates(z@sites); lc <- sf::st_coordinates(d[legacy,,drop=FALSE])
  expect_true(all(vapply(seq_len(nrow(lc)),function(i) any(rowSums((cc-matrix(lc[i,],nrow(cc),2,byrow=TRUE))^2)<1e-12),logical(1))))
})
