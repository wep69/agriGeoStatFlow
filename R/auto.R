.gs_auto_inverse <- function(x,spec){
  x<-as.numeric(x); if(is.null(spec)||!.gs_is_s7(spec,TransformSpec)||spec@method=="none")return(x)
  .gs_inverse_transform_values(x,spec)
}

.gs_auto_cv_original_scale <- function(cv,tr_spec){
  if(is.null(tr_spec)||tr_spec@method=="none")return(cv)
  p<-cv@predictions
  obs<-.gs_auto_inverse(p$observed,tr_spec); pred<-.gs_auto_inverse(p$predicted,tr_spec)
  p$observed<-obs;p$predicted<-pred;p$error<-pred-obs;p$se<-NA_real_;p$std_error<-NA_real_
  met<-.gs_metrics(obs,pred,NULL)
  GeoStatCV(predictions=p,metrics=met,engine=cv@engine,method=cv@method,metadata=c(cv@metadata,list(scale="original",transformation=tr_spec@method,
    backtransform="naive_median_scale_no_bias_correction_declared")))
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
  # Validate the ranking criterion BEFORE fitting/validating any
  # candidate: previously an unavailable criterion (e.g.
  # coverage_50, or a typo) errored only after the whole portfolio
  # had been fitted. Available criteria are exactly the metrics
  # gs_auto() computes, each with a declared direction/target.
  auto_criteria<-c("me","rmse","mae","mean_se","rms_std","crps",
                   "mcse_crps","coverage_50","coverage_80",
                   "coverage_90","coverage_95","interval_score_95",
                   "pit_mean","pit_sd","pit_ks")
  if(length(criterion)!=1L||!criterion%in%auto_criteria)
    .gs_abort(sprintf(paste0(
      "`criterion` '%s' is not available in gs_auto() (validated ",
      "before any candidate is fitted). Available: %s. ",
      "Direction/target: me at 0, rms_std at 1, ",
      "coverage_50/80/90/95 at nominal, the rest lower-is-better ",
      "except pit_mean/pit_sd, which rank by distance to the ",
      "uniform-PIT values 0.5 and 1/sqrt(12) via their score ",
      "columns in gs_rank_models()."),
      paste(criterion,collapse=","),paste(auto_criteria,collapse=", ")),
      "agrigeostat_error_auto")
  if(!.gs_is_s7(search,AutoSearchSpec)).gs_abort("`search` must be created by auto_search().","agrigeostat_error_auto")
  data<-.gs_point_sf(data,"gs_auto()");gs_crs_check(data,TRUE,"error");rq<-rlang::enquo(response);r<-.gs_col_name(data,rq)
  if(!r%in%names(data)||!is.numeric(data[[r]])||any(!is.finite(data[[r]]))).gs_abort("`response` must be a finite numeric column.","agrigeostat_error_auto")
  if(!identical(resampling,"loo")&&!identical(resampling,"none")&&!.gs_is_s7(resampling,SpatialCVSpec)).gs_abort("`resampling` must be 'loo', 'none', or a SpatialCVSpec.","agrigeostat_error_auto")
  if(length(seed)>1L||(length(seed)&&!is.finite(seed))).gs_abort("`seed` must be NULL or a finite scalar.","agrigeostat_error_auto")
  dots<-list(...)
  reserved<-intersect(names(dots),c("data","response","geometry","variogram","engine","transform","neighborhood"))
  if(length(reserved)).gs_abort(paste0("Reserved gs_auto() argument(s) cannot be supplied through `...`: ",paste(reserved,collapse=", "),"."),"agrigeostat_error_auto")
  eff_seed<-if(!is.null(seed))seed else if(.gs_is_s7(resampling,SpatialCVSpec)&&length(resampling@seed))resampling@seed else NULL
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
      if(isTRUE(row$anisotropy)) opts$auto_anisotropy<-TRUE
      sp_args<-c(list(data=dfit,response=r,covariates=if(row$method=="uk")dots$covariates else NULL,geometry=geometry,variogram=vs,engine="gstat"),opts[setdiff(names(opts),"covariates")])
      sp<-do.call(gs_spec,sp_args);fit<-gs_fit(sp,seed=eff_seed)
      cv<-if(identical(resampling,"none"))NULL else gs_cv(fit,scheme=resampling,seed=eff_seed)
      if(!is.null(cv))cv<-.gs_auto_cv_original_scale(cv,tr_fit)
      list(fit=fit,cv=cv,transform=tr_fit,anisotropy_diagnostics=an_diag)
    },error=function(e)e)
    if(inherits(ans,"error")){
      candidates$status[i]<-"failed";candidates$reason[i]<-conditionMessage(ans);fail_rows[[length(fail_rows)+1L]]<-tibble::tibble(candidate_id=cid,stage="fit_or_validate",message=conditionMessage(ans),class=class(ans)[1]);next
    }
    candidates$status[i]<-"ok";fits[[cid]]<-ans$fit;cvs[[cid]]<-ans$cv
    if(is.null(ans$cv)) metric_rows[[length(metric_rows)+1L]]<-tibble::tibble(candidate_id=cid,engine=row$engine,method=row$method,me=NA_real_,rmse=NA_real_,mae=NA_real_,mean_se=NA_real_,rms_std=NA_real_,crps=NA_real_,mcse_crps=NA_real_,coverage_50=NA_real_,coverage_80=NA_real_,coverage_90=NA_real_,coverage_95=NA_real_,interval_score_95=NA_real_,pit_mean=NA_real_,pit_sd=NA_real_,pit_ks=NA_real_)
    else {m<-ans$cv@metrics;full<-.gs_metrics(ans$cv@predictions$observed,ans$cv@predictions$predicted,if("se" %in% names(ans$cv@predictions)) ans$cv@predictions$se else NULL);metric_rows[[length(metric_rows)+1L]]<-tibble::tibble(candidate_id=cid,engine=row$engine,method=row$method,me=full$me,rmse=full$rmse,mae=full$mae,mean_se=full$mean_se,rms_std=full$rms_std,crps=full$crps,mcse_crps=full$mcse_crps,coverage_50=full$coverage_50,coverage_80=full$coverage_80,coverage_90=full$coverage_90,coverage_95=full$coverage_95,interval_score_95=full$interval_score_95,pit_mean=full$pit_mean,pit_sd=full$pit_sd,pit_ks=full$pit_ks)}
  }
  if(!length(fits)).gs_abort("All automated-search candidates were pruned or failed. Inspect the declared search and data constraints.","agrigeostat_error_auto")
  metrics<-if(length(metric_rows))do.call(rbind,metric_rows) else tibble::tibble();meta<-merge(candidates,metrics,by="candidate_id",all.x=TRUE,sort=FALSE)
  # Phase 3A: fold-cluster bootstrap uncertainty of the ranking
  # criterion from the stored per-candidate CV predictions (paired
  # folds). Pruned/failed candidates keep NA uncertainty with the
  # reason in the status column; resampling = 'none' has no
  # replicate structure and says so.
  unc_method<-"none: no validation replicate (resampling = 'none')"
  if(!identical(resampling,"none")&&length(cvs)){
    ok_ids<-names(cvs)[!vapply(cvs,is.null,logical(1))]
    if(length(ok_ids)){
      unc<-.gs_criterion_uncertainty(lapply(ok_ids,function(cid)cvs[[cid]]@predictions),criterion,seed=eff_seed %||% 20261224L)
      unc_method<-unc$method
      pos<-match(ok_ids,meta$candidate_id)
      meta$uncertainty_criterion<-criterion
      for(cc in names(unc$table)) meta[[cc]]<-NA
      for(cc in names(unc$table)) meta[[cc]][pos]<-unc$table[[cc]]
      meta$criterion_uncertainty_status[is.na(meta$criterion_uncertainty_status)]<-"candidate_not_validated"
      meta$n_folds<-as.integer(meta$n_folds)
    }
  } else {
    meta$uncertainty_criterion<-criterion
    meta$criterion_se<-NA_real_;meta$criterion_lower<-NA_real_;meta$criterion_upper<-NA_real_
    meta$diff_vs_best<-NA_real_;meta$diff_se<-NA_real_;meta$diff_lower<-NA_real_;meta$diff_upper<-NA_real_
    meta$n_folds<-NA_integer_
    meta$criterion_uncertainty_status<-"no_validation_replicate"
  }
  cmp<-GeoStatCompare(table=tibble::as_tibble(meta),criterion=criterion,metadata=list(source="gs_auto",seed=eff_seed,resampling=resampling,paired_folds=TRUE,uncertainty_criterion=criterion,criterion_uncertainty_method=unc_method,selection_bias="Ranking uses the same cross-validation that reports performance; the winning CV score is optimistic (selection bias) and is not an external performance estimate. Criterion-uncertainty intervals do not remove that selection bias."))
  ranked<-if(identical(resampling,"none"))cmp else gs_rank_models(cmp,criteria=criterion,pareto=FALSE)
  failures<-if(length(fail_rows))do.call(rbind,fail_rows) else tibble::tibble(candidate_id=character(),stage=character(),message=character(),class=character())
  GeoStatAuto(candidates=tibble::as_tibble(candidates),fits=fits,failures=failures,comparison=ranked,search=search,criterion=criterion,metadata=list(package_version=.gs_package_version(),seed=eff_seed,paired_folds=TRUE,selection_bias_declared=TRUE,resampling=resampling,response=r,geometry=geometry,created=as.character(Sys.time()),candidate_count=nrow(candidates),fit_count=length(fits),pruned=sum(candidates$status=="pruned"),failed=sum(candidates$status=="failed"),criterion_uncertainty_method=unc_method,estimand_type=if(length(cvs)&&!is.null(cvs[[1]])) cvs[[1]]@metadata$estimand_type else NULL,cv_predictions=lapply(cvs,function(z)if(is.null(z))NULL else z@predictions)))
}
