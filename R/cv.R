.gs_metrics<-function(obs,pred,se=NULL){e<-pred-obs;tibble::tibble(me=mean(e,na.rm=TRUE),rmse=sqrt(mean(e^2,na.rm=TRUE)),mean_se=if(is.null(se))NA_real_ else mean(se,na.rm=TRUE),rms_std=if(is.null(se))NA_real_ else sqrt(mean((e/se)^2,na.rm=TRUE)))}
.gs_cv_idw<-function(object){n<-nrow(object@data);out<-vector("list",n);for(i in seq_len(n)){tr<-object@data[-i,];te<-object@data[i,];sp<-GeoStatSpec(data=tr,response=object@spec@response,covariates=object@spec@covariates,geometry=object@spec@geometry,variogram=NULL,neighborhood=object@spec@neighborhood,transform=object@spec@transform,engine=object@spec@engine,options=object@spec@options);f<-gs_fit(sp);p<-gs_predict(f,te);out[[i]]<-tibble::tibble(observed=te[[object@response]],predicted=p$prediction,se=NA_real_,error=p$prediction-te[[object@response]],std_error=NA_real_,fold=i)};do.call(rbind,out)}
.gs_refit_fold <- function(object, train, test) {
  sp<-GeoStatSpec(data=train,response=object@spec@response,covariates=object@spec@covariates,geometry=object@spec@geometry,variogram=NULL,neighborhood=object@spec@neighborhood,transform=object@spec@transform,engine=object@spec@engine,options=object@spec@options)
  fit<-gs_fit(sp); pr<-gs_predict(fit,test); pred<-as.numeric(pr$prediction); se<-if("se"%in%names(pr))as.numeric(pr$se) else tryCatch(as.numeric(gs_predict(fit,test,type="se")$se),error=function(e)rep(NA_real_,nrow(test)))
  tibble::tibble(observed=as.numeric(test[[object@response]]),predicted=pred,se=se,error=pred-as.numeric(test[[object@response]]),std_error=(pred-as.numeric(test[[object@response]]))/se)
}
.gs_cv_spatial <- function(object, scheme, seed) {
  folds<-.gs_spatial_folds(object@data,scheme,seed); ans<-vector("list",length(folds));
  for(i in seq_along(folds)){f<-folds[[i]];z<-.gs_refit_fold(object,object@data[f$train,],object@data[f$test,]);z$fold<-f$fold;z$rep<-f$rep;z$n_train<-length(f$train);z$n_test<-length(f$test);ans[[i]]<-z};do.call(rbind,ans)
}
.gs_cv_ltlo <- function(object, scheme) {
  if(object@method!="st") .gs_abort("`spcv_ltlo()` requires a fitted spatiotemporal model.","agrigeostat_error_resampling")
  original<-object@variogram_fit@data; st<-object@provenance$st_spec; cov<-object@provenance$covariance; folds<-.gs_ltlo_folds(original,st,scheme); ans<-vector("list",length(folds))
  for(i in seq_along(folds)){f<-folds[[i]];tr<-original[f$train,];te<-original[f$test,];emp<-gs_variogram_st(tr,object@response,st);fit<-gs_fit_st(emp,covariance=cov);pr<-gs_predict_st(fit,te);se<-tryCatch(gs_predict_st(fit,te,type="se")$se,error=function(e)rep(NA_real_,nrow(te)));ans[[i]]<-tibble::tibble(observed=te[[object@response]],predicted=pr$prediction,se=se,error=pr$prediction-te[[object@response]],std_error=(pr$prediction-te[[object@response]])/se,fold=i,rep=1L,n_train=length(f$train),n_test=length(f$test))};do.call(rbind,ans)
}

.gs_cv_ml_object <- function(object, scheme, seed = NULL) {
  if (!.gs_is_s7(scheme, SpatialCVSpec))
    .gs_abort("Geo-ML cross-validation requires a SpatialCVSpec. To retrieve the validation already run by gs_ml(), use `scheme = 'stored'`.", "agrigeostat_error_ml")
  cv <- .gs_ml_cv(object@data, object@response, object@provenance$predictors, object@spec, scheme, seed)
  p <- cv$predictions
  p$se <- NA_real_
  p$std_error <- NA_real_
  p
}

.gs_cv_rk_object <- function(object, scheme, seed = NULL) {
  if (!.gs_is_s7(scheme, SpatialCVSpec) || scheme@method == "ltlo")
    .gs_abort("Residual-kriging validation in 0.8.0 requires a 2D SpatialCVSpec.", "agrigeostat_error_ml")
  folds <- .gs_spatial_folds(object@data, scheme, seed)
  base_ml <- object@engine_fit$ml_fit
  ans <- vector("list", length(folds))
  for (i in seq_along(folds)) {
    f <- folds[[i]]
    train <- object@data[f$train, ]
    test <- object@data[f$test, ]
    inner_seed <- if (is.null(seed)) NULL else seed + 1000L + i
    ml_i <- gs_ml(train, object@response, base_ml@provenance$predictors, learner = base_ml@spec, resampling = scheme, seed = inner_seed)
    rk_i <- gs_residual_kriging(ml_i, crossfit = TRUE)
    pr <- gs_predict(rk_i, test, type = "prediction")
    pred <- as.numeric(pr$prediction)
    obs <- as.numeric(test[[object@response]])
    ans[[i]] <- tibble::tibble(observed = obs, predicted = pred, se = NA_real_, error = pred - obs, std_error = NA_real_, fold = f$fold, rep = f$rep, n_train = length(f$train), n_test = length(f$test))
  }
  do.call(rbind, ans)
}

#' Cross-validate a fitted geostatistical model
#' @export
gs_cv <- function(object,scheme="loo",metrics=c("me","rmse","mean_se","rms_std"),seed=NULL,...){
  if(!.gs_is_s7(object,GeoStatFit)).gs_abort("`object` must be GeoStatFit.","agrigeostat_error_cv")
  if(identical(scheme,"stored")){
    if(object@method!="ml") .gs_abort("`scheme = 'stored'` is available for pure gs_ml() fits only.","agrigeostat_error_ml")
    p<-object@provenance$cv_predictions
    if(is.null(p)||!nrow(p)) .gs_abort("Stored Geo-ML cross-validation predictions are unavailable.","agrigeostat_error_ml")
    p$se<-NA_real_;p$std_error<-NA_real_
    met<-.gs_metrics(p$observed,p$predicted,NULL);keep<-intersect(metrics,names(met))
    return(GeoStatCV(predictions=p,metrics=met[,keep,drop=FALSE],engine=object@engine,method=object@method,metadata=list(scheme="stored_spatial",seed=object@provenance$seed,n=nrow(p),folds=length(object@provenance$cv_folds),resampling=object@provenance$resampling)))
  }
  if(.gs_is_s7(scheme,SpatialCVSpec)){
    if(object@method=="ml") p<-.gs_cv_ml_object(object,scheme,seed)
    else if(object@method=="rk") p<-.gs_cv_rk_object(object,scheme,seed)
    else p<-if(scheme@method=="ltlo") .gs_cv_ltlo(object,scheme) else {if(object@method=="st").gs_abort("Spatial-only CV specifications are not applied to ST fits; use spcv_ltlo().","agrigeostat_error_resampling");.gs_cv_spatial(object,scheme,seed)}
    met<-.gs_metrics(p$observed,p$predicted,if(all(is.na(p$se)))NULL else p$se);keep<-intersect(metrics,names(met));return(GeoStatCV(predictions=p,metrics=met[,keep,drop=FALSE],engine=object@engine,method=object@method,metadata=list(scheme=scheme@method,seed=seed,n=nrow(p),folds=length(unique(interaction(p$rep,p$fold))))))
  }
  if(object@method%in%c("ml","rk")) .gs_abort("Geo-ML and residual-kriging fits require spatial validation. Use a SpatialCVSpec; for pure gs_ml() fits, `scheme = 'stored'` retrieves the validation already performed.","agrigeostat_error_ml")
  if(!identical(scheme,"loo")).gs_abort("Use `scheme = 'loo'`, `scheme = 'stored'` for gs_ml(), or a SpatialCVSpec created by spcv_*().","agrigeostat_error_cv")
  if(object@method=="st").gs_abort("LOO through gs_cv() is not enabled for ST fits in 0.6.0; use spcv_ltlo().","agrigeostat_error_cv")
  if(object@method%in%c("ok","sk","uk","block")){if(object@method=="block").gs_warn("Block-fit LOOCV evaluates underlying point-support kriging.","agrigeostat_warning_cv");n<-object@spec@neighborhood;args<-list(formula=.gs_formula_for_spec(object@spec),locations=object@data,model=object@variogram_fit@backend_fit,nmax=n@max_n,nmin=n@min_n,maxdist=n@radius,nfold=nrow(object@data),verbose=FALSE);if(object@method=="sk")args$beta<-object@spec@options$mean;raw<-do.call(gstat::krige.cv,args);se<-sqrt(pmax(raw$var1.var,0));p<-tibble::tibble(observed=raw$observed,predicted=raw$var1.pred,se=se,error=raw$var1.pred-raw$observed,std_error=(raw$var1.pred-raw$observed)/se,fold=raw$fold)}else if(object@method=="idw"){p<-.gs_cv_idw(object)}else{.gs_abort(paste0("`gs_cv()` does not cross-validate `",object@method,"` fits. Use `gs_validate()` with a partition from `gs_subset()` for a held-out, refit-based estimate."),"agrigeostat_error_cv")}
  met<-.gs_metrics(p$observed,p$predicted,p$se);keep<-intersect(metrics,names(met));GeoStatCV(predictions=p,metrics=met[,keep,drop=FALSE],engine=object@engine,method=object@method,metadata=list(scheme=scheme,seed=seed,n=nrow(p)))
}
