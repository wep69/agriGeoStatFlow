test_that("subset is reproducible and disjoint", {
  d <- make_soil(); a <- gs_subset(d,p=.7,scheme="spatial",seed=260901); b <- gs_subset(d,p=.7,scheme="spatial",seed=260901)
  expect_equal(a@assignment,b@assignment)
  expect_equal(nrow(a@train)+nrow(a@test),nrow(d))
})

test_that("withheld validation refits on training only", {
  d <- make_soil(); full <- gs_spec(d,"pH",method="ok") |> gs_fit()
  part <- gs_subset(d,p=.75,scheme="random",seed=2)
  val <- gs_validate(full,part)
  expect_true(S7::S7_inherits(val,GeoStatCV))
  expect_equal(val@metadata$n,nrow(part@test))
  expect_equal(val@metadata$withheld,TRUE)
})

test_that("external validation rejects coordinate overlap", {
  d <- make_soil(); fit <- gs_spec(d,"pH",method="ok") |> gs_fit()
  expect_error(gs_validate(fit,d[1:3,,drop=FALSE]), class="agrigeostat_error_cv")
})
