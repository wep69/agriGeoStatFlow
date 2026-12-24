#' Fit multi-threshold indicator kriging
#'
#' Replicated locations enter prediction as their mean indicator
#' (proportion at/below the threshold), with a counted warning; two or
#' more duplicated locations would otherwise make every prediction NA.
#' @export
gs_indicator <- function(data, response, thresholds, ordered=TRUE, engine="gstat", ...) {
  if(engine!="gstat").gs_abort("Version 0.3.0 supports engine='gstat' for indicator kriging.","agrigeostat_error_engine");data<-.gs_point_sf(data,"gs_indicator()");rq<-rlang::enquo(response);r<-.gs_col_name(data,rq);if(!is.numeric(data[[r]])||any(!is.finite(data[[r]]))).gs_abort("Indicator kriging response must be finite numeric data.","agrigeostat_error_kriging_family");th<-.gs_thresholds(data[[r]],thresholds);dup<-.gs_warn_duplicates(data,r,"gs_indicator()");fits<-lapply(th,function(t).gs_fit_indicator_one(data,r,t));GeoStatFit(spec=list(thresholds=th,ordered=isTRUE(ordered)),engine_fit=fits,engine="gstat",method="ik",data=data,response=r,variogram_fit=NULL,provenance=list(package_version=.gs_package_version(),engine="gstat",method="ik",thresholds=th,ordered=isTRUE(ordered),duplicates=c(dup,list(aggregated_for_prediction=dup$n_duplicated_rows>0L,aggregation=if(dup$n_duplicated_rows>0L)"mean_indicator_by_location" else "none")),timestamp=as.character(Sys.time())))
}
