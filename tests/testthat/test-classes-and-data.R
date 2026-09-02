test_that("core constructors return declared S7 objects", {
  expect_true(S7::S7_inherits(geom_2d(), GeometrySpec))
  expect_true(S7::S7_inherits(vgm_spec("Sph"), VariogramSpec))
  expect_true(S7::S7_inherits(nb(), NeighborhoodSpec))
  expect_true(S7::S7_inherits(aniso(), AnisotropySpec))
  expect_true(S7::S7_inherits(transform_spec("log"), TransformSpec))
  expect_true(S7::S7_inherits(decluster(cell=100), DeclusterSpec))
  expect_true(S7::S7_inherits(meas_error(), MeasurementErrorSpec))
})

test_that("CRS guard rejects geographic coordinates for distance workflows", {
  x <- sf::st_as_sf(data.frame(lon=-35+c(.0,.01,.02),lat=-7+c(.0,.01,.02),y=1:3), coords=c("lon","lat"), crs=4326)
  expect_error(gs_crs_check(x, require_projected=TRUE), class="agrigeostat_error_crs")
})

