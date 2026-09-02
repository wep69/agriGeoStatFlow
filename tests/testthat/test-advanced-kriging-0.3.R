test_that("indicator probabilities are bounded and ordered across thresholds", {
  d <- make_soil(); th <- as.numeric(stats::quantile(d$pH,c(.3,.6)))
  fit <- gs_indicator(d,pH,thresholds=th)
  pr <- gs_predict(fit,d[1:8,,drop=FALSE],type="probability")
  nm <- grep("^prob_le_",names(pr),value=TRUE)
  expect_length(nm,2)
  M <- as.matrix(sf::st_drop_geometry(pr)[nm])
  expect_true(all(M>=0 & M<=1))
  expect_true(all(M[,1] <= M[,2] + 1e-12))
})

test_that("probability kriging returns bounded threshold probability", {
  d <- make_soil(); th <- stats::median(d$pH)
  fit <- gs_probability(d,pH,threshold=th)
  pr <- gs_predict(fit,d[1:6,,drop=FALSE],type="probability")
  nm <- grep("^prob_le_",names(pr),value=TRUE)
  expect_length(nm,1)
  expect_true(all(pr[[nm]]>=0 & pr[[nm]]<=1))
})

test_that("disjunctive kriging is release-gated by default", {
  d <- make_soil()
  expect_error(gs_disjunctive(d,pH,thresholds=median(d$pH)),
               class="agrigeostat_error_numerical")
})

test_that("bivariate diagnostic returns finite normal-score summaries", {
  d <- make_soil(); z <- gs_check_bivariate(d,pairs="pH",simulations=19,seed=260901)
  expect_true(S7::S7_inherits(z,GeoStatDiagnostics))
  expect_true(all(c("metric","value") %in% names(z@checks)))
  expect_equal(z@context,"bivariate_gaussian_diagnostic")
})
