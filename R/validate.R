.gs_overlap_xy<-function(a,b){aa<-round(.gs_coords(a),8);bb<-round(.gs_coords(b),8);any(paste(bb[,1],bb[,2])%in%paste(aa[,1],aa[,2]))}
#' Validate on withheld data
#'
#' Metrics follow the same contract as [gs_cv()]: missing predictions
#' are counted and headline metrics are NA rather than silently
#' complete-case. Unknown metric names are an error.
#' @export
gs_validate <- function(object,test,metrics=c("me","rmse","mae"),...){
  if(!.gs_is_s7(object,GeoStatFit)) .gs_abort("object must be GeoStatFit.","agrigeostat_error_cv")
  dots<-list(...)
  unknown<-setdiff(names(dots),c("levels","estimand"))
  if(length(unknown)) .gs_abort(paste0("Unknown gs_validate() argument(s): ",paste(unknown,collapse=", "),". Declare `levels`/`estimand`."),"agrigeostat_error_cv")
  levels<-.gs_check_levels(dots$levels %||% c(0.5,0.8,0.9,0.95))
  fit<-object
  if(.gs_is_s7(test,GeoStatPartition)){
    fit<-gs_fit(object@spec,data=test@train);te<-test@test;scheme<-paste0("withheld_",test@scheme)
  }else{
    te<-.gs_point_sf(test,"gs_validate()");scheme<-"external"
    if(.gs_overlap_xy(object@data,te)) .gs_abort("Validation sites overlap training data; use gs_subset() to trigger training-only refit.","agrigeostat_error_cv")
  }
  r<-object@response
  if(!r%in%names(te)) .gs_abort("Test data lack response.","agrigeostat_error_cv")
  pr<-if(fit@method %in% c("ml","rk")) gs_predict(fit,te,aoa="skip_declared",aoa_skip_reason="withheld validation product; AOA assessed on the final prediction support") else gs_predict(fit,te)
  obs<-as.numeric(te[[r]]);pred<-as.numeric(pr$prediction)
  se<-if("se"%in%names(pr))as.numeric(pr$se) else rep(NA_real_,length(obs))
  if(all(!is.finite(se))&&fit@method %in% c("ok","sk","uk","block")){
    pr_se<-tryCatch(gs_predict(fit,te,type="se"),error=function(e)NULL)
    if(!is.null(pr_se)&&"se" %in% names(pr_se)) se<-as.numeric(pr_se$se)
    else if(!is.null(pr_se)&&.gs_is_s7(pr_se,GeoStatSurface)) se<-as.numeric(pr_se@data[[1]])
  }
  xy_te<-.gs_coords(te)
  pp<-tibble::tibble(row_id=seq_along(obs),x=xy_te[,1],y=xy_te[,2],
                     observed=obs,predicted=pred,se=se,error=pred-obs,
                     std_error=ifelse(is.finite(se)&se>0,(pred-obs)/se,NA_real_),
                     fold=1L,rep=1L)
  train_xy<-.gs_coords(if(.gs_is_s7(test,GeoStatPartition)) test@train else object@data)
  nn<-data.frame(row_id=seq_along(obs),rep=1L,fold=1L,
                 nn_dist=.gs_nn_dist(xy_te,train_xy))
  enr<-.gs_cv_enrich(pp,levels=levels,nn=nn)
  pp<-enr$predictions
  mc<-.gs_cv_metrics_checked(pp,metrics,context="gs_validate()")
  info<-.gs_estimand_info("blocks",dots$estimand)
  # A declared estimand is checked against the realised geometry,
  # as in gs_cv(): extrapolation without distance matching warns
  # and is labelled as such (previously gs_validate() recorded the
  # declared type silently), and a declared interpolation whose
  # test locations are far from the training sample warns too.
  estimand_status<-"withheld_data_not_distance_matched"
  if(identical(dots$estimand,"extrapolation_new_area")){
    estimand_status<-"declared_extrapolation_without_distance_matching"
    .gs_warn(info$text,"agrigeostat_warning_cv")
  } else if(identical(dots$estimand,"interpolation")){
    # Reference spacing: median NN distance within the training
    # sample (leave-self-out via the second-nearest neighbour).
    dtr<-as.matrix(stats::dist(train_xy)); diag(dtr)<-Inf
    sample_nn<-apply(dtr,1,min)
    ratio<-mean(nn$nn_dist)/stats::median(sample_nn)
    if(is.finite(ratio)&&ratio>3){
      estimand_status<-"declared_interpolation_geometry_suspect"
      .gs_warn(sprintf(paste0(
        "Declared estimand = 'interpolation' but mean test-to-",
        "training NN distance is %.1f, %.1fx the median within-",
        "sample NN spacing (%.1f): this geometry is extrapolation-",
        "like, not interpolation among sampled locations. The ",
        "declaration is recorded with status ",
        "'declared_interpolation_geometry_suspect'."),
        mean(nn$nn_dist),ratio,stats::median(sample_nn)),
        "agrigeostat_warning_cv")
    } else estimand_status<-"declared_interpolation_geometry_checked"
  }
  GeoStatCV(predictions=pp,metrics=mc$metrics,engine=fit@engine,method=fit@method,
            metadata=list(scheme=scheme,n=length(obs),withheld=TRUE,
                          estimand_type=if(!is.null(dots$estimand)) info$type else "held_out_blocks",
                          estimand_status=estimand_status,
                          nn_wasserstein1=enr$nn_wasserstein1,
                          nn_wasserstein1_weighting=enr$nn_wasserstein1_weighting,
                          calibration=enr$calibration,
                          calibration_summary=enr$calibration_summary,
                          nn_distances=enr$nn_distances,
                          estimand=paste0("Withheld-data validation: predictions at locations not used to fit the model (training-only refit for partitions). Train-test NN distances are stored; without NNDM matching to a declared prediction support this is not automatically a new-area estimate. ",info$text)))
}
