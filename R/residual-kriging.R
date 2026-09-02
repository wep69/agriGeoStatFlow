.gs_crossfit_residuals <- function(ml_fit) {
  cv<-ml_fit@provenance$cv_predictions;if(is.null(cv)||!all(c("row_id","predicted")%in%names(cv))).gs_abort("Cross-fitted predictions are unavailable. Refit the ML model with gs_ml().","agrigeostat_error_ml")
  agg<-stats::aggregate(predicted~row_id,data=cv,FUN=mean);p<-rep(NA_real_,nrow(ml_fit@data));p[agg$row_id]<-agg$predicted
  if(anyNA(p)).gs_abort("Cross-fitting did not produce one out-of-fold prediction for every training observation.","agrigeostat_error_ml")
  as.numeric(ml_fit@data[[ml_fit@response]])-p
}
#' Compose ML prediction with kriging of residual spatial structure
#' @export
gs_residual_kriging <- function(ml_fit, variogram="auto", engine="gstat", crossfit=TRUE, ...) {
  if(!.gs_is_s7(ml_fit,GeoStatFit)||ml_fit@method!="ml") .gs_abort("`ml_fit` must be produced by gs_ml().","agrigeostat_error_ml")
  if(engine!="gstat").gs_abort("Residual kriging in 0.8.0 uses engine = 'gstat'.","agrigeostat_error_engine")
  d<-ml_fit@data
  if(isTRUE(crossfit))resid<-.gs_crossfit_residuals(ml_fit) else {.gs_warn("In-sample residual kriging is optimistic and is provided only by explicit opt-in.","agrigeostat_warning_ml");resid<-as.numeric(d[[ml_fit@response]])-.gs_ranger_mean(ml_fit@engine_fit,d,ml_fit@provenance$predictors,ml_fit@spec@num_threads)}
  rn<-".gs_ml_residual";d[[rn]]<-resid
  vv<-if(is.character(variogram)&&length(variogram)==1L&&variogram=="auto")NULL else variogram
  rsp<-gs_spec(d,rn,variogram=vv,method="ok",...);rfit<-gs_fit(rsp)
  pr<-ml_fit@provenance;pr$method<-"rk";pr$residual_variogram<-rfit@variogram_fit;pr$crossfit<-isTRUE(crossfit);pr$uncertainty<-"residual-kriging variance only; ML model uncertainty is not included"
  GeoStatFit(spec=ml_fit@spec,engine_fit=list(ml_fit=ml_fit,residual_fit=rfit),engine="ranger+gstat",method="rk",data=ml_fit@data,response=ml_fit@response,variogram_fit=rfit@variogram_fit,provenance=pr)
}
