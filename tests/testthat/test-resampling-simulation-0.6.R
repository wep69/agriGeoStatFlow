test_that("spatial CV specs validate their contracts", {
  expect_true(S7::S7_inherits(spcv_blocks(k=4), SpatialCVSpec))
  expect_true(S7::S7_inherits(spcv_kmeans(k=4), SpatialCVSpec))
  expect_true(S7::S7_inherits(spcv_buffer(50), SpatialCVSpec))
  expect_true(S7::S7_inherits(spcv_ltlo("site","occasion"), SpatialCVSpec))
  expect_error(spcv_blocks(size=-1), class="agrigeostat_error_resampling")
})

test_that("blocked CV refits and returns held-out predictions", {
  d<-make_soil(); fit<-gs_fit(gs_spec(d,"pH",method="ok")); cv<-gs_cv(fit,spcv_blocks(k=3),seed=42)
  expect_true(S7::S7_inherits(cv,GeoStatCV)); expect_true(nrow(cv@predictions)>0)
  expect_true(all(cv@predictions$n_train < nrow(d)))
})

test_that("buffered CV excludes nearby training points", {
  d<-make_soil(); f<-.gs_spatial_folds(d,spcv_buffer(55,leave_one=TRUE),seed=1)
  expect_equal(length(f),nrow(d)); i<-1L; dist<-as.numeric(sf::st_distance(d[f[[i]]$train,],d[f[[i]]$test,])); expect_true(all(dist>55))
})

test_that("conditional simulation is reproducible under a fixed seed", {
  d<-make_soil();fit<-gs_fit(gs_spec(d,"pH",method="ok"));s1<-gs_simulate(fit,d,nsim=3,seed=11);s2<-gs_simulate(fit,d,nsim=3,seed=11)
  expect_true(S7::S7_inherits(s1,GeoStatSimulation));expect_equal(.gs_sim_matrix(s1),.gs_sim_matrix(s2))
})

test_that("uncertainty source remains explicit", {
  d<-make_soil();fit<-gs_fit(gs_spec(d,"pH",method="ok"));s<-gs_simulate(fit,d,nsim=5,seed=9);u<-gs_uncertainty(s,"interval")
  expect_true(S7::S7_inherits(u,GeoStatUncertainty));expect_identical(u@source,"conditional_simulation");expect_true(all(c("lower","upper")%in%names(u@data)))
})
