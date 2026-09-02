make_st <- function(){
  d0<-make_soil()[1:12,,drop=FALSE]; out<-do.call(rbind,lapply(0:4,function(k){z<-d0;z$date<-as.POSIXct("2026-01-01",tz="UTC")+k*86400;z$moisture<-25+.2*k+.5*z$pH;z}));out
}

test_that("ST constructors validate time units and covariance contracts", {
  st<-st_spec(date,units="days"); expect_true(S7::S7_inherits(st,STSpec))
  cv<-st_cov("separable",space=vgm_spec("Exp",psill=1,range=100),time=vgm_spec("Exp",psill=1,range=2),sill=4)
  expect_true(S7::S7_inherits(cv,STCovSpec)); expect_error(st_spec(date),class="agrigeostat_error_st")
})

test_that("ST empirical variogram delegates to gstat when optional stack is available", {
  skip_if_not_installed("spacetime"); skip_if_not_installed("sp")
  d<-make_st(); st<-st_spec(date,units="days",regular=TRUE)
  a<-gs_variogram_st(d,moisture,st,spatial_lags=75,temporal_lags=0:2,cutoff=225)
  bdata<-agriGeoStatFlow:::.gs_stidf(d,st,"moisture")
  b<-gstat::variogramST(moisture~1,data=bdata,tlags=0:2,cutoff=225,width=75,tunit="days",assumeRegular=TRUE,progress=FALSE)
  expect_equal(a@backend_data$gamma,b$gamma,tolerance=1e-10)
})

test_that("temporal grid has x y time dimensions", {
  d<-make_soil(); g<-gs_temporal_grid(d,as.POSIXct("2026-01-01",tz="UTC")+0:2*86400,spatial_grid=gs_prediction_grid(d,nx=8,ny=6))
  expect_s3_class(g,"stars");expect_true(all(c("x","y","time")%in%names(stars::st_dimensions(g))))
})
