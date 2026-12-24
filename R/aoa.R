
# Phase 3A: AOA is the declared default on ML/residual-kriging
# prediction, not an optional silent extra. aoa = "auto" (default)
# computes CAST DI/AOA when CAST is available and warns + records
# the status when it is not; "required" errors without CAST;
# "skip_declared" is accepted only with a declared reason, recorded
# on the product. Predictions outside the AOA are counted in the
# product attribute/provenance, never silently extrapolated.
.gs_parse_aoa_opts <- function(dots) {
  unknown <- setdiff(names(dots), c("aoa", "aoa_skip_reason",
                                    "aoa_threshold"))
  if (length(unknown))
    .gs_abort(paste0("Unknown ML prediction argument(s): ",
                     paste(unknown, collapse = ", "),
                     ". Declare `aoa`, `aoa_skip_reason`, ",
                     "`aoa_threshold`."),
              "agrigeostat_error_ml")
  aoa <- dots$aoa %||% "auto"
  if (!aoa %in% c("auto", "required", "skip_declared"))
    .gs_abort("`aoa` must be 'auto' (default), 'required', or 'skip_declared' with `aoa_skip_reason`. AOA is not silently optional for Geo-ML prediction.",
              "agrigeostat_error_ml")
  if (identical(aoa, "skip_declared") &&
      (is.null(dots$aoa_skip_reason) ||
       !nzchar(as.character(dots$aoa_skip_reason)[1])))
    .gs_abort("Skipping AOA requires a declared `aoa_skip_reason`; silent skipping is refused.",
              "agrigeostat_error_ml")
  list(aoa = aoa, aoa_skip_reason = dots$aoa_skip_reason,
       aoa_threshold = dots$aoa_threshold)
}

.gs_aoa_attach <- function(object, newdata, out, aoa_opts = list()) {
  aoa_opts <- .gs_parse_aoa_opts(aoa_opts)
  base <- if (object@method == "rk") object@engine_fit$ml_fit else object
  record <- function(status, extra = list()) {
    info <- c(list(status = status, default = "auto",
                   skip_reason = aoa_opts$aoa_skip_reason), extra)
    if (.gs_is_s7(out, GeoStatSurface)) {
      prov <- out@provenance; prov$aoa <- info
      out@provenance <- prov
    } else attr(out, "agrigeostat_aoa") <- info
    out
  }
  if (identical(aoa_opts$aoa, "skip_declared"))
    return(record("skipped_declared"))
  if (!requireNamespace("CAST", quietly = TRUE)) {
    if (identical(aoa_opts$aoa, "required"))
      .gs_abort("AOA is required but optional package 'CAST' is not available; install CAST or declare aoa = 'skip_declared' with a reason.",
                "agrigeostat_error_ml")
    .gs_warn(paste0(
      "AOA not computed: optional package 'CAST' is unavailable, so ",
      "this Geo-ML prediction carries no area-of-applicability ",
      "control (recorded on the product). Install CAST or declare ",
      "aoa = 'skip_declared' with a reason to make the omission ",
      "explicit."), "agrigeostat_warning_ml")
    return(record("not_computed_CAST_unavailable"))
  }
  if (!is.null(base@spec@options$preprocess) &&
      inherits(newdata, "stars")) {
    if (identical(aoa_opts$aoa, "required"))
      .gs_abort("AOA is required but cannot be computed in the preprocessed model space for `stars` newdata; supply sf newdata or declare aoa = 'skip_declared' with a reason. Refusing a raw-space substitute.",
                "agrigeostat_error_ml")
    .gs_warn(paste0(
      "AOA not computed: the learner declares `preprocess`, so ",
      "DI/AOA must be computed in the preprocessed model space, ",
      "which is not supported for `stars` newdata. Recorded on ",
      "the product; no raw-space AOA was substituted."),
      "agrigeostat_warning_ml")
    return(record("not_computed_preprocess_stars_unsupported",
                  list(preprocess_applied = FALSE,
                       space = "preprocessed_model_space_required")))
  }
  aoa_obj <- gs_aoa(base, newdata, threshold = aoa_opts$aoa_threshold)
  info <- aoa_obj@provenance$aoa
  if (inherits(out, "sf")) {
    ad <- sf::st_drop_geometry(aoa_obj@data)
    out$DI <- as.numeric(ad$DI); out$AOA <- as.integer(ad$AOA)
    return(record("computed", info))
  }
  if (.gs_is_s7(out, GeoStatSurface)) {
    dat <- out@data
    if (inherits(dat, "stars") && inherits(aoa_obj@data, "stars")) {
      dat$DI <- aoa_obj@data$DI[[1]]; dat$AOA <- aoa_obj@data$AOA[[1]]
      out@data <- dat
    }
    return(record("computed", info))
  }
  record("computed_not_attached_unsupported_container", info)
}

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
#'
#' AOA (CAST dissimilarity index with the cross-validation DI
#' threshold, unless `threshold` is declared) is also the declared
#' default on [gs_predict()] for ML/residual-kriging fits: it is
#' computed when CAST is available, warned about and recorded when
#' it is not, and skippable only with a declared reason
#' (`aoa = "skip_declared"`, `aoa_skip_reason =`). Provenance
#' records the threshold source and the count/fraction of
#' prediction locations outside the AOA. When the learner declares
#' `preprocess`, DI/AOA are computed in the preprocessed (model)
#' predictor space -- training and new data are passed through the
#' declared function first -- never silently in the raw space the
#' model did not see; provenance records `preprocess_applied` and
#' `space`. (The AOA preprocess fit uses the full training data,
#' so the CV DI threshold is approximate when preprocessing is
#' data-fitted.) Preprocess with a `stars` newdata is an explicit
#' error in `gs_aoa()` and a warned, recorded non-computation on
#' the `gs_predict()` auto route, not a raw-space substitute.
#' @export
gs_aoa <- function(object,newdata,threshold=NULL,...) {
  if(!.gs_is_s7(object,GeoStatFit)||!object@method%in%c("ml","rk")) .gs_abort("`object` must be an ML or residual-kriging GeoStatFit.","agrigeostat_error_ml")
  if(!is.null(threshold)&&(length(threshold)!=1L||!is.finite(threshold)||threshold<0)) .gs_abort("`threshold` must be NULL or one non-negative finite DI value.","agrigeostat_error_ml")
  .gs_require("CAST","Area of Applicability")
  base<-if(object@method=="rk")object@engine_fit$ml_fit else object
  p<-base@provenance$predictors;train<-sf::st_drop_geometry(base@data)[,p,drop=FALSE];weight<-.gs_cast_weights(base)
  folds<-base@provenance$cv_folds;CVtest<-if(length(folds))lapply(folds,function(z)z$test) else NULL;CVtrain<-if(length(folds))lapply(folds,function(z)z$train) else NULL
  nd<-if(inherits(newdata,"sf"))sf::st_drop_geometry(newdata)[,p,drop=FALSE] else if(inherits(newdata,"stars"))newdata[p] else .gs_abort("`newdata` must be sf or stars.","agrigeostat_error_ml")
  # AOA must live in the model's predictor space. With a declared
  # preprocess, raw-space DI can flip AOA classification (verified:
  # DI 0.22 raw vs 0.71 in model space at the same point).
  has_pp<-!is.null(base@spec@options$preprocess)
  if(has_pp){
    if(inherits(newdata,"stars"))
      .gs_abort("AOA with a declared `preprocess` is computed in the preprocessed model space, which is not supported for `stars` newdata; supply sf newdata for gs_aoa(), or declare aoa = 'skip_declared' with a reason on gs_predict(). Refusing to substitute a raw-space AOA.",
                "agrigeostat_error_ml")
    train_full<-sf::st_drop_geometry(base@data)[,c(base@response,p),drop=FALSE]
    pp<-.gs_ml_preprocess(base@spec,train_full,nd,p,base@response)
    train<-pp$train[,p,drop=FALSE];nd<-pp$test[,p,drop=FALSE]
  }
  aoa_space<-if(has_pp)"preprocessed_model_space" else "raw_predictor_space_no_preprocess_declared"
  raw<-CAST::aoa(nd,train=train,weight=weight,variables=p,CVtest=CVtest,CVtrain=CVtrain,useWeight=TRUE,useCV=TRUE,verbose=FALSE,...)
  thr<-threshold%||%raw$parameters$threshold;thr_source<-if(!is.null(threshold))"user_declared" else "CAST_cross_validation_DI_threshold"
  if(inherits(newdata,"sf")){out<-.gs_aoa_sf(raw,newdata,threshold);aoa_vals<-as.numeric(out$AOA);aoa_info<-list(threshold=thr,threshold_source=thr_source,preprocess_applied=has_pp,space=aoa_space,n=length(aoa_vals),n_outside=sum(aoa_vals==0,na.rm=TRUE),fraction_outside=mean(aoa_vals==0,na.rm=TRUE),n_missing_di=sum(!is.finite(as.numeric(out$DI))));return(GeoStatSurface(data=out,type="aoa",provenance=list(package_version=.gs_package_version(),engine="CAST",engine_version=as.character(utils::packageVersion("CAST")),threshold=thr,method="DI/AOA",model_engine=base@engine,aoa=aoa_info)))}
  dat<-raw$DI; if(inherits(dat,"stars")){dat$AOA<-raw$AOA[[1]];if(!is.null(threshold))dat$AOA<-dat$DI<=threshold;aoa_vals<-as.numeric(dat$AOA[[1]]);aoa_info<-list(threshold=thr,threshold_source=thr_source,preprocess_applied=has_pp,space=aoa_space,n=length(aoa_vals),n_outside=sum(aoa_vals==0,na.rm=TRUE),fraction_outside=mean(aoa_vals==0,na.rm=TRUE),n_missing_di=sum(!is.finite(as.numeric(dat$DI[[1]]))));return(GeoStatSurface(data=dat,type="aoa",provenance=list(package_version=.gs_package_version(),engine="CAST",engine_version=as.character(utils::packageVersion("CAST")),threshold=thr,method="DI/AOA",model_engine=base@engine,aoa=aoa_info)))}
  .gs_abort("CAST returned an unsupported AOA container for this stars input.","agrigeostat_error_ml")
}
