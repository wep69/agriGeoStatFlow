test_that("IDW wrapper agrees with gstat at held-out locations", {
  d <- make_soil(); tr <- d[-(1:3),,drop=FALSE]; te <- d[1:3,,drop=FALSE]
  a <- gs_idw(tr,pH,te,power=2)$prediction
  b <- gstat::idw(pH~1,tr,te,idp=2,debug.level=0)$var1.pred
  expect_equal(a,b,tolerance=1e-10)
})

test_that("global polynomial reproduces a polynomial surface", {
  d <- make_soil(); xy <- sf::st_coordinates(d)
  d$z <- 3 + .02*xy[,1] - .01*xy[,2] + .0001*xy[,1]^2
  a <- gs_polynomial(d,z,d,order=2)
  expect_equal(a$prediction,d$z,tolerance=1e-8)
})

test_that("native RBF interpolates training data when smoothing is zero", {
  d <- make_soil()[1:20,,drop=FALSE]
  a <- gs_rbf(d,pH,d,kernel="multiquadric",smooth=0,engine="native")
  expect_equal(a$prediction,d$pH,tolerance=1e-5)
})

