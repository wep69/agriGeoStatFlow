.gs_cast_weights <- function(object) {
  imp<-object@engine_fit$variable.importance
  p<-object@provenance$predictors
  if(is.null(imp)||!length(imp)){.gs_warn("Ranger variable importance is unavailable; AOA will use equal predictor weights.","agrigeostat_warning_ml");imp<-stats::setNames(rep(1,length(p)),p)}
  imp<-imp[p];imp[!is.finite(imp)|imp<0]<-0;if(sum(imp)<=0)imp[]<-1
  as.data.frame(as.list(imp),check.names=FALSE)
}
.gs_aoa_sf <- function(raw,newdata,threshold=NULL){
  di<-raw$DI;ao<-raw$AOA
  if(is.data.frame(di))di<-di[[1]];if(is.data.frame(ao))ao<-ao[[1]]
  out<-newdata;out$DI<-as.numeric(di);out$AOA<-if(is.null(threshold))as.integer(ao) else as.integer(out$DI<=threshold);out
}
#' Estimate the Area of Applicability for a Geo-ML model
#' @export
gs_aoa <- function(object,newdata,threshold=NULL,...) {
  if(!.gs_is_s7(object,GeoStatFit)||!object@method%in%c("ml","rk")) .gs_abort("`object` must be an ML or residual-kriging GeoStatFit.","agrigeostat_error_ml")
  if(!is.null(threshold)&&(length(threshold)!=1L||!is.finite(threshold)||threshold<0)) .gs_abort("`threshold` must be NULL or one non-negative finite DI value.","agrigeostat_error_ml")
  .gs_require("CAST","Area of Applicability")
  base<-if(object@method=="rk")object@engine_fit$ml_fit else object
  p<-base@provenance$predictors;train<-sf::st_drop_geometry(base@data)[,p,drop=FALSE];weight<-.gs_cast_weights(base)
  folds<-base@provenance$cv_folds;CVtest<-if(length(folds))lapply(folds,function(z)z$test) else NULL;CVtrain<-if(length(folds))lapply(folds,function(z)z$train) else NULL
  nd<-if(inherits(newdata,"sf"))sf::st_drop_geometry(newdata)[,p,drop=FALSE] else if(inherits(newdata,"stars"))newdata[p] else .gs_abort("`newdata` must be sf or stars.","agrigeostat_error_ml")
  raw<-CAST::aoa(nd,train=train,weight=weight,variables=p,CVtest=CVtest,CVtrain=CVtrain,useWeight=TRUE,useCV=TRUE,verbose=FALSE,...)
  if(inherits(newdata,"sf")){out<-.gs_aoa_sf(raw,newdata,threshold);return(GeoStatSurface(data=out,type="aoa",provenance=list(package_version=.gs_package_version(),engine="CAST",engine_version=as.character(utils::packageVersion("CAST")),threshold=threshold%||%raw$parameters$threshold,method="DI/AOA",model_engine=base@engine)))}
  dat<-raw$DI; if(inherits(dat,"stars")){dat$AOA<-raw$AOA[[1]];if(!is.null(threshold))dat$AOA<-dat$DI<=threshold;return(GeoStatSurface(data=dat,type="aoa",provenance=list(package_version=.gs_package_version(),engine="CAST",engine_version=as.character(utils::packageVersion("CAST")),threshold=threshold%||%raw$parameters$threshold,method="DI/AOA",model_engine=base@engine)))}
  .gs_abort("CAST returned an unsupported AOA container for this stars input.","agrigeostat_error_ml")
}
