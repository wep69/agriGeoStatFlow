test_that("3D constructors enforce explicit vertical contracts", {
  g <- geom_3d(depth_mid_cm, z_sign="down", z_units="cm")
  expect_true(S7::S7_inherits(g,GeometrySpec)); expect_equal(g@dimension,3L); expect_equal(g@z_scale,.01)
  expect_true(S7::S7_inherits(dirs_3d(c(0,90),c(0,45)),Direction3DSpec))
  expect_true(S7::S7_inherits(aniso_3d(ratio_h=.8,ratio_v=.1),Anisotropy3DSpec))
  expect_error(aniso_3d(roll=20),class="agrigeostat_error_3d")
})

test_that("3D validation converts depth down in cm to z up in metres", {
  d<-make_soil()[1:8,,drop=FALSE]; d$depth_cm<-seq(5,40,length.out=nrow(d)); g<-geom_3d(depth_cm,z_units="cm")
  z<-.gs_prepare_3d(d,g); cc<-sf::st_coordinates(z); expect_equal(cc[,3],-d$depth_cm/100,tolerance=1e-12)
})

test_that("voxel grid carries x y z dimensions", {
  d<-make_soil(); d$depth_cm<-5; g<-geom_3d(depth_cm,z_units="cm")
  v<-gs_voxel_grid(d,nx=8,ny=6,z=c(5,15,30),geometry=g)
  expect_s3_class(v,"stars"); expect_true(all(c("x","y","z") %in% names(stars::st_dimensions(v))))
})
