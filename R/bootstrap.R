
.gs_boot_spec <- function(object,data,variogram=NULL) GeoStatSpec(data=data,response=object@spec@response,covariates=object@spec@covariates,geometry=object@spec@geometry,variogram=variogram,neighborhood=object@spec@neighborhood,transform=object@spec@transform,engine=object@spec@engine,options=object@spec@options)
.gs_prediction_vector <- function(fit,newdata){p<-gs_predict(fit,newdata);if(.gs_is_s7(p,GeoStatSurface))return(as.numeric(p@data[[1]]));if(.gs_is_s7(p,GeoStatVoxel))return(as.numeric(p@data[[1]]));as.numeric(p$prediction)}

# One conditional-simulation draw at newdata under a refitted variogram,
# given the observed response. This is what makes the bootstrap product
# predictive: parameter/refit uncertainty plus conditional spatial
# uncertainty, instead of the distribution of the predictor alone.
.gs_conditional_draw <- function(object, variogram_fit, newdata) {
  fitb <- suppressWarnings(gs_fit(.gs_boot_spec(object, object@data, variogram_fit)))
  raw <- stats::predict(fitb@engine_fit, newdata = newdata, nsim = 1L, debug.level = 0)
  if (inherits(raw, "stars")) return(as.numeric(raw[[1]]))
  nm <- grep("(^sim[0-9]+$|\\.sim)", names(raw), value = TRUE)[1]
  if (is.na(nm)) .gs_abort("Conditional simulation returned no draw.","agrigeostat_error_simulation")
  as.numeric(raw[[nm]])
}

#' Bootstrap predictive distribution through refit resampling
#'
#' Decision (Phase 1): `gs_bootstrap()` returns a *predictive*
#' distribution, not the distribution of the refitted predictor. Each
#' replicate refits the variogram under the declared scheme and then
#' draws one conditional simulation at `newdata` given the observed
#' response under the refitted parameters, so intervals from
#' [gs_uncertainty()] combine parameter uncertainty with conditional
#' spatial uncertainty. This applies to ok/sk fits under all schemes and
#' to uk fits under `spatial_blocks`. For block/idw fits (no conditional
#' simulator) the product is explicitly labelled a sensitivity
#' distribution in `metadata$predictive = FALSE` and
#' `metadata$interpretation`, and [gs_uncertainty()] warns when it is
#' summarized as an interval.
#'
#' Refit failures are counted, reported in `metadata$failures` /
#' `metadata$failure_rate`, and warned about; a replicate with any
#' non-finite value counts as failed. More than 20% failures is an
#' error. Monte Carlo standard errors for interval endpoints are
#' reported by [gs_uncertainty()]; a median endpoint MCSE is recorded
#' in `metadata$mcse_median`.
#' @export
gs_bootstrap <- function(object, newdata = NULL, n = 999L, scheme = c("variogram","parametric","spatial_blocks"), level = 0.95, seed = NULL, ...) {
  if(!.gs_is_s7(object,GeoStatFit)||object@engine!="gstat") .gs_abort("`object` must be a fitted gstat GeoStatFit.","agrigeostat_error_simulation")
  scheme<-match.arg(scheme)
  if(!object@method%in%c("ok","sk","uk","block","idw")) .gs_abort("Bootstrap/refit workflows are restricted to classical univariate gstat fits.","agrigeostat_error_simulation")
  n<-as.integer(n);if(length(n)!=1L||is.na(n)||n<2L) .gs_abort("`n` must be an integer >= 2.","agrigeostat_error_simulation")
  if(length(level)!=1L||!is.finite(level)||level<=0||level>=1) .gs_abort("`level` must lie in (0,1).","agrigeostat_error_simulation")
  dots<-list(...)
  unknown<-setdiff(names(dots),"cv")
  if(length(unknown)) .gs_abort(paste0("Unknown gs_bootstrap() argument(s): ",paste(unknown,collapse=", "),"."),"agrigeostat_error_simulation")
  if(scheme%in%c("variogram","parametric") && !object@method%in%c("ok","sk"))
    .gs_abort("Variogram/parametric bootstrap is restricted to OK/SK fits (the unconditional simulator is intercept-only). Use scheme = 'spatial_blocks' for uk/block/idw.","agrigeostat_error_simulation")
  if(is.null(newdata)) newdata<-object@data
  if(!inherits(newdata,c("sf","stars"))) .gs_abort("`newdata` must be sf or stars.","agrigeostat_error_simulation")
  .gs_check_crs_pair(object@data,newdata,"bootstrap prediction")
  .gs_memory_gate(.gs_support_n(newdata),n,1,512)
  predictive <- object@method%in%c("ok","sk","uk")
  pred<-matrix(NA_real_,nrow=.gs_support_n(newdata),ncol=n);fail<-character()
  .gs_with_seed(seed, {
    if(scheme%in%c("variogram","parametric")) {
      sims<-.gs_unconditional_values(object,object@data,n,NULL)
      vs<-object@variogram_fit@spec
      for(b in seq_len(n)){
        tryCatch({
          sd<-object@data;tmp<-".gs_boot_value";sd[[tmp]]<-sims[,b]
          emp<-gs_variogram(sd,tmp);vf<-suppressWarnings(gs_fit_variogram(vs,emp))
          pred[,b]<-.gs_conditional_draw(object,vf,newdata)
        },error=function(e){fail<<-c(fail,paste0("replicate ",b,": ",conditionMessage(e)))})
      }
    } else {
      cvspec<-dots$cv %||% spcv_blocks(k=5L,reps=max(1L,ceiling(n/5)))
      folds<-.gs_spatial_folds(object@data,cvspec,seed)
      if(length(folds)<n) folds<-rep(folds,length.out=n)
      for(b in seq_len(n)){
        f<-folds[[b]]
        tryCatch({
          # Refit faithful to the declared spec on the training blocks.
          train<-object@data[f$train,]
          sp<-GeoStatSpec(data=train,response=object@spec@response,
                          covariates=object@spec@covariates,geometry=object@spec@geometry,
                          variogram=.gs_fold_variogram_spec(object,train),
                          neighborhood=object@spec@neighborhood,transform=object@spec@transform,
                          engine=object@spec@engine,options=object@spec@options)
          fitb<-suppressWarnings(gs_fit(sp))
          pred[,b]<-if(predictive && !is.null(fitb@variogram_fit))
            .gs_conditional_draw(object,fitb@variogram_fit,newdata)
          else .gs_prediction_vector(fitb,newdata)
        },error=function(e){fail<<-c(fail,paste0("replicate ",b,": ",conditionMessage(e)))})
      }
    }
  })
  good<-colSums(is.finite(pred))==nrow(pred)
  n_fail<-sum(!good)
  # Replicates that returned non-finite predictions without raising an
  # error are failures too; record them so "First failures" is never empty.
  silent_bad<-setdiff(which(!good),
                      as.integer(sub("^replicate ([0-9]+):.*$","\\1",fail)))
  if(length(silent_bad))
    fail<-c(fail,sprintf("replicate %d: refit produced %d non-finite prediction(s) of %d",
                         silent_bad,
                         colSums(!is.finite(pred[,silent_bad,drop=FALSE])),
                         nrow(pred)))
  if(sum(good)<max(2L,ceiling(.8*n)))
    .gs_abort(sprintf("Too many bootstrap refits failed (%d/%d = %.0f%%). Inspect model stability before using interval summaries. First failures: %s",
                      n_fail,n,100*n_fail/n,paste(utils::head(fail,3),collapse="; ")),
              "agrigeostat_error_numerical")
  if(n_fail>0L)
    .gs_warn(sprintf("%d of %d bootstrap refits failed (%.0f%%) and were excluded; failures are recorded in metadata$failures. Exclusion can bias the predictive distribution if failures are not random.",
                     n_fail,n,100*n_fail/n),
             "agrigeostat_warning_bootstrap")
  pred<-pred[,good,drop=FALSE]
  a<-(1-level)/2
  mcse_lo<-apply(pred,1,.gs_quantile_mcse,p=a)
  mcse_hi<-apply(pred,1,.gs_quantile_mcse,p=1-a)
  GeoStatBootstrap(predictions=pred,scheme=scheme,n=as.integer(ncol(pred)),
    level=as.numeric(level),seed=if(is.null(seed))numeric() else as.numeric(seed),
    metadata=list(requested_n=n,n_failed=n_fail,failure_rate=n_fail/n,failures=fail,
      support=newdata,method=object@method,engine=object@engine,
      predictive=predictive,
      mcse_median=c(lower=stats::median(mcse_lo,na.rm=TRUE),
                    upper=stats::median(mcse_hi,na.rm=TRUE)),
      interpretation=if(!predictive)
        "SENSITIVITY distribution of the refitted predictor (block/idw): NOT a predictive interval; it omits conditional spatial uncertainty."
        else if(scheme=="variogram")
        "Predictive distribution: variogram parameters refitted from parametric simulations, then one conditional simulation given the observed response per replicate."
        else if(scheme=="parametric")
        "Predictive distribution: full parametric refit of response and covariance, then one conditional simulation given the observed response per replicate."
        else
        "Predictive distribution: variogram refitted on delete-block training subsets (declared spec), then one conditional simulation given the full observed response per replicate; not an iid bootstrap."))
}
