
.gs_fit_probability_one <- function(data,response,threshold) {
  ind<-.gs_indicator_name(threshold);d<-data;d[[ind]]<-as.numeric(d[[response]]<=threshold)
  if (length(unique(d[[ind]])) < 2L)
    .gs_abort("Probability-kriging threshold produces a constant indicator; choose a threshold inside the observed response range.","agrigeostat_error_kriging_family")
  d<-.gs_aggregate_duplicates(d,c(response,ind))$data
  g<-NULL
  g<-gstat::gstat(g,id=response,formula=stats::reformulate(character(0),response=response),data=d)
  g<-gstat::gstat(g,id=ind,formula=stats::reformulate(character(0),response=ind),data=d)
  v<-gstat::variogram(g,cross=TRUE)
  res<-.gs_fit_lmc_ranges(v,g,"Sph")
  list(name=ind,threshold=threshold,gstat=res$fit,empirical=v,
       diagnostics=list(range_fitted=TRUE,range_starts=res$starts,
                        range_scores=res$scores,chosen_start=res$chosen_start))
}
#' Fit probability kriging at one threshold
#'
#' The LMC common range is estimated from the data by profiling,
#' never held at a geometry-derived starting value.
#' @export
gs_probability <- function(data, response, threshold, engine="gstat", ...) {
  if(engine!="gstat") .gs_abort("Only engine='gstat' is supported for probability kriging.","agrigeostat_error_engine")
  dots<-list(...)
  if(length(dots)) .gs_abort(paste0("Unknown gs_probability() argument(s): ",paste(names(dots),collapse=", "),"."),"agrigeostat_error_kriging_family")
  data<-.gs_point_sf(data,"gs_probability()");rq<-rlang::enquo(response);r<-.gs_col_name(data,rq)
  if(!is.numeric(data[[r]])) .gs_abort("Probability kriging response must be numeric data.","agrigeostat_error_kriging_family")
  .gs_check_response_values(data[[r]],r,"gs_probability()",require_variation=TRUE,min_n=5L)
  th<-.gs_thresholds(data[[r]],threshold)
  if(length(th)!=1L) .gs_abort("`gs_probability()` accepts one threshold; use gs_indicator() for several thresholds.","agrigeostat_error_kriging_family")
  dup<-.gs_warn_duplicates(data,r,"gs_probability()");fit<-.gs_fit_probability_one(data,r,th)
  GeoStatFit(spec=list(threshold=th),engine_fit=fit,engine="gstat",method="pk",data=data,response=r,variogram_fit=NULL,
             provenance=list(package_version=.gs_package_version(),engine="gstat",method="pk",threshold=th,
                             lmc_diagnostics=fit$diagnostics,duplicates=c(dup,list(aggregated_for_prediction=dup$n_duplicated_rows>0L,aggregation=if(dup$n_duplicated_rows>0L)"mean_by_location" else "none")),timestamp=as.character(Sys.time())))
}
