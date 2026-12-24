.gs_crossfit_residuals <- function(ml_fit) {
  cv<-ml_fit@provenance$cv_predictions;if(is.null(cv)||!all(c("row_id","predicted")%in%names(cv))).gs_abort("Cross-fitted predictions are unavailable. Refit the ML model with gs_ml().","agrigeostat_error_ml")
  if(!.gs_is_s7(ml_fit@provenance$resampling,SpatialCVSpec)) .gs_abort("Cross-fitted residuals require the spatial resampling spec stored by gs_ml(); residuals from non-spatial validation would leak spatial autocorrelation into the residual variogram.","agrigeostat_error_ml")
  agg<-stats::aggregate(predicted~row_id,data=cv,FUN=mean);p<-rep(NA_real_,nrow(ml_fit@data));p[agg$row_id]<-agg$predicted
  if(anyNA(p)||any(!is.finite(p))) .gs_abort("Cross-fitting did not produce one finite out-of-fold prediction for every training observation.","agrigeostat_error_ml")
  resid<-as.numeric(ml_fit@data[[ml_fit@response]])-p
  attr(resid,"crossfit_info")<-list(n_oof_rows=nrow(cv),reps_averaged=length(unique(cv$rep %||% 1L)),resampling_method=ml_fit@provenance$resampling@method,estimand_type=ml_fit@provenance$estimand_type)
  resid
}
#' Compose ML prediction with kriging of residual spatial structure
#'
#' Residuals are cross-fitted by default (`crossfit = TRUE`): the
#' residual variogram is estimated from out-of-fold residuals under
#' the spatial resampling declared in [gs_ml()], so in-sample ML
#' fit cannot shrink the residual spatial structure. In-sample
#' residuals (`crossfit = FALSE`) are leakage-prone and require the
#' explicit declaration `allow_insample_residuals = TRUE` via `...`,
#' recorded in provenance with a warning.
#' @export
gs_residual_kriging <- function(ml_fit, variogram="auto", engine="gstat", crossfit=TRUE, ...) {
  if(!.gs_is_s7(ml_fit,GeoStatFit)||ml_fit@method!="ml") .gs_abort("`ml_fit` must be produced by gs_ml().","agrigeostat_error_ml")
  if(engine!="gstat").gs_abort("Residual kriging in 0.8.0 uses engine = 'gstat'.","agrigeostat_error_engine")
  dots<-list(...)
  allow_insample<-isTRUE(dots$allow_insample_residuals)
  dots$allow_insample_residuals<-NULL
  d<-ml_fit@data
  crossfit_info<-NULL
  if(isTRUE(crossfit)){resid<-.gs_crossfit_residuals(ml_fit);crossfit_info<-attr(resid,"crossfit_info");resid<-as.numeric(resid)}
  else {
    if(!allow_insample) .gs_abort("In-sample residual kriging (crossfit = FALSE) leaks the ML fit into the residual variogram and understates residual spatial structure. Use crossfit = TRUE (default), or declare allow_insample_residuals = TRUE via `...` to accept the optimistic product explicitly.","agrigeostat_error_ml")
    .gs_warn("In-sample residual kriging declared with allow_insample_residuals = TRUE: optimistic, recorded in provenance.","agrigeostat_warning_ml")
    insample_pred<-.gs_predict_ml(ml_fit,d,"prediction",aoa_opts=list(aoa="skip_declared",aoa_skip_reason="in-sample residual computation on training data"))
    resid<-as.numeric(d[[ml_fit@response]])-as.numeric(insample_pred$prediction)
  }
  rn<-".gs_ml_residual";d[[rn]]<-resid
  vv<-if(is.character(variogram)&&length(variogram)==1L&&variogram=="auto")NULL else variogram
  rsp<-do.call(gs_spec,c(list(d,rn,variogram=vv,method="ok"),dots));rfit<-gs_fit(rsp)
  pr<-ml_fit@provenance;pr$method<-"rk";pr$residual_variogram<-rfit@variogram_fit;pr$crossfit<-isTRUE(crossfit);pr$crossfit_info<-crossfit_info;pr$allow_insample_residuals<-allow_insample;pr$uncertainty<-"residual-kriging variance only; ML model uncertainty is not included"
  GeoStatFit(spec=ml_fit@spec,engine_fit=list(ml_fit=ml_fit,residual_fit=rfit),engine="ranger+gstat",method="rk",data=ml_fit@data,response=ml_fit@response,variogram_fit=rfit@variogram_fit,provenance=pr)
}
