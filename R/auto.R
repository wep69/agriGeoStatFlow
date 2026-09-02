.gs_auto_inverse <- function(x,spec){
  x<-as.numeric(x); if(is.null(spec)||!.gs_is_s7(spec,TransformSpec)||spec@method=="none")return(x)
  switch(spec@method,
    log=exp(x),
    boxcox={l<-spec@lambda;if(!length(l))return(rep(NA_real_,length(x)));if(abs(l)<1e-12)exp(x) else pmax(l*x+1,0)^(1/l)},
    arcsine=sin(x)^2,
    nst={if(is.null(spec@state$nst))rep(NA_real_,length(x)) else .gs_nst_inverse(x,spec@state$nst)},
    x)
}

.gs_auto_cv_original_scale <- function(cv,tr_spec){
  if(is.null(tr_spec)||tr_spec@method=="none")return(cv)
  p<-cv@predictions
  obs<-.gs_auto_inverse(p$observed,tr_spec); pred<-.gs_auto_inverse(p$predicted,tr_spec)
  p$observed<-obs;p$predicted<-pred;p$error<-pred-obs;p$se<-NA_real_;p$std_error<-NA_real_
  met<-.gs_metrics(obs,pred,NULL)
  GeoStatCV(predictions=p,metrics=met,engine=cv@engine,method=cv@method,metadata=c(cv@metadata,list(scale="original",transformation=tr_spec@method)))
}

.gs_auto_prune <- function(row, search, data, response, dots, resampling){
  if(row$engine!="gstat") return("0.9.0 automated fitting is R-first and currently fits gstat candidates only; Python engines are registry/bridge opt-ins")
  if(row$transform=="log" && any(data[[response]]<=0,na.rm=TRUE)) return("log transformation requires positive response values")
  if(row$transform=="arcsine" && any(data[[response]]<0|data[[response]]>1,na.rm=TRUE)) return("arcsine transformation requires response in [0,1]")
  if(row$transform%in%c("nst","boxcox") && !identical(resampling,"none")) return("data-fitted transformation is pruned under validation in 0.9.0 until fold-local transformation refitting is enabled")
  if(row$method=="idw" && (row$model!=search@models[1] || isTRUE(row$anisotropy))) return("duplicate IDW candidate: variogram model and anisotropy do not define IDW")
  if(row$method=="sk" && (is.null(dots$mean)||length(dots$mean)!=1L||!is.finite(dots$mean))) return("simple kriging candidate requires finite `mean` supplied to gs_auto()")
  if(row$method=="uk" && !length(dots$covariates%||%character())) return("universal kriging candidate requires `covariates` supplied to gs_auto()")
  if(row$method=="block" && !length(dots$block%||%numeric())) return("block kriging candidate requires `block` supplied to gs_auto()")
  NULL
}

#' Fit and validate an auditable geostatistical candidate portfolio
#'
#' @param data Spatial point data accepted by gs_data()/gs_spec().
#' @param response Response column.
#' @param search AutoSearchSpec from auto_search().
#' @param criterion Ranking criterion.
#' @param resampling "loo", "none", or a SpatialCVSpec.
#' @param geometry GeometrySpec.
#' @param seed Reproducibility seed.
#' @param ... Additional method arguments such as covariates, mean, block, idp.
#' @export
gs_auto <- function(data,response,search=auto_search(),criterion="rmse",resampling="loo",geometry=geom_2d(),seed=NULL,...){
  if(!.gs_is_s7(search,AutoSearchSpec)).gs_abort("`search` must be created by auto_search().","agrigeostat_error_auto")
  data<-.gs_point_sf(data,"gs_auto()");gs_crs_check(data,TRUE,"error");rq<-rlang::enquo(response);r<-.gs_col_name(data,rq)
  if(!r%in%names(data)||!is.numeric(data[[r]])||any(!is.finite(data[[r]]))).gs_abort("`response` must be a finite numeric column.","agrigeostat_error_auto")
  if(!identical(resampling,"loo")&&!identical(resampling,"none")&&!.gs_is_s7(resampling,SpatialCVSpec)).gs_abort("`resampling` must be 'loo', 'none', or a SpatialCVSpec.","agrigeostat_error_auto")
  if(length(seed)>1L||(length(seed)&&!is.finite(seed))).gs_abort("`seed` must be NULL or a finite scalar.","agrigeostat_error_auto")
  if(!is.null(seed))set.seed(seed)
  dots<-list(...)
  reserved<-intersect(names(dots),c("data","response","geometry","variogram","engine","transform","neighborhood"))
  if(length(reserved)).gs_abort(paste0("Reserved gs_auto() argument(s) cannot be supplied through `...`: ",paste(reserved,collapse=", "),"."),"agrigeostat_error_auto")
  candidates<-.gs_auto_candidates(search); candidates$status<-"pending";candidates$reason<-NA_character_; candidates$anis_rotation<-NA_real_;candidates$anis_ratio<-NA_real_
  fits<-list(); cvs<-list(); fail_rows<-list(); metric_rows<-list()
  for(i in seq_len(nrow(candidates))){
    row<-candidates[i,,drop=FALSE];why<-.gs_auto_prune(row,search,data,r,dots,resampling)
    if(!is.null(why)){candidates$status[i]<-"pruned";candidates$reason[i]<-why;next}
    cid<-row$candidate_id; ans<-tryCatch({
      tr<-transform_spec(row$transform); dfit<-if(row$transform=="none")data else gs_transform(data,r,tr); tr_fit<-attr(dfit,"agrigeostat_transform",exact=TRUE)%||%tr
      anis<-NULL; an_diag<-NULL
      if(isTRUE(row$anisotropy)){
        aa<-.gs_auto_aniso(dfit,r);if(is.null(aa))stop("automatic anisotropy estimation did not yield at least two finite directional practical ranges")
        anis<-aa$spec;an_diag<-aa$diagnostics;candidates$anis_rotation[i]<-aa$rotation;candidates$anis_ratio[i]<-aa$range_ratio
      }
      vs<-vgm_spec(row$model,anisotropy=anis)
      opts<-dots;opts$method<-row$method
      sp_args<-c(list(data=dfit,response=r,covariates=dots$covariates%||%NULL,geometry=geometry,variogram=vs,engine="gstat"),opts[setdiff(names(opts),"covariates")])
      sp<-do.call(gs_spec,sp_args);fit<-gs_fit(sp,seed=seed)
      cv<-if(identical(resampling,"none"))NULL else gs_cv(fit,scheme=resampling,seed=seed)
      if(!is.null(cv))cv<-.gs_auto_cv_original_scale(cv,tr_fit)
      list(fit=fit,cv=cv,transform=tr_fit,anisotropy_diagnostics=an_diag)
    },error=function(e)e)
    if(inherits(ans,"error")){
      candidates$status[i]<-"failed";candidates$reason[i]<-conditionMessage(ans);fail_rows[[length(fail_rows)+1L]]<-tibble::tibble(candidate_id=cid,stage="fit_or_validate",message=conditionMessage(ans),class=class(ans)[1]);next
    }
    candidates$status[i]<-"ok";fits[[cid]]<-ans$fit;cvs[[cid]]<-ans$cv
    if(is.null(ans$cv)) metric_rows[[length(metric_rows)+1L]]<-tibble::tibble(candidate_id=cid,engine=row$engine,method=row$method,me=NA_real_,rmse=NA_real_,mean_se=NA_real_,rms_std=NA_real_)
    else {m<-ans$cv@metrics;metric_rows[[length(metric_rows)+1L]]<-tibble::tibble(candidate_id=cid,engine=row$engine,method=row$method,me=m$me,rmse=m$rmse,mean_se=m$mean_se,rms_std=m$rms_std)}
  }
  if(!length(fits)).gs_abort("All automated-search candidates were pruned or failed. Inspect the declared search and data constraints.","agrigeostat_error_auto")
  metrics<-if(length(metric_rows))do.call(rbind,metric_rows) else tibble::tibble();meta<-merge(candidates,metrics,by="candidate_id",all.x=TRUE,sort=FALSE)
  cmp<-GeoStatCompare(table=tibble::as_tibble(meta),criterion=criterion,metadata=list(source="gs_auto",seed=seed,resampling=resampling))
  ranked<-if(identical(resampling,"none"))cmp else gs_rank_models(cmp,criteria=criterion,pareto=FALSE)
  failures<-if(length(fail_rows))do.call(rbind,fail_rows) else tibble::tibble(candidate_id=character(),stage=character(),message=character(),class=character())
  GeoStatAuto(candidates=tibble::as_tibble(candidates),fits=fits,failures=failures,comparison=ranked,search=search,criterion=criterion,metadata=list(package_version=.gs_package_version(),seed=seed,resampling=resampling,response=r,geometry=geometry,created=as.character(Sys.time()),candidate_count=nrow(candidates),fit_count=length(fits),pruned=sum(candidates$status=="pruned"),failed=sum(candidates$status=="failed")))
}
