.gs_multivar_gstat <- function(data, vars) {
  g <- NULL
  for (nm in vars) g <- gstat::gstat(g, id=nm, formula=stats::reformulate(character(0),response=nm), data=data)
  g
}
#' Estimate direct and cross-variograms
#'
#' Replicated locations are averaged by variable (mean, with a counted
#' warning) before estimation/prediction: two or more duplicated
#' locations would make the cokriging system singular.
#' @export
gs_cross_variogram <- function(data, primary, secondary, lag=NULL, n_lags=15L, direction=NULL, ...) {
  data<-.gs_point_sf(data,"gs_cross_variogram()");pq<-rlang::enquo(primary);p<-.gs_col_name(data,pq);secondary<-as.character(secondary);vars<-unique(c(p,secondary));miss<-setdiff(vars,names(data));if(length(miss)).gs_abort(paste0("Unknown multivariate variable(s): ",paste(miss,collapse=", "),"."),"agrigeostat_error_multivariate");if(length(vars)<2L||any(!vapply(sf::st_drop_geometry(data)[vars], is.numeric, logical(1)))).gs_abort("Primary and secondary variables must provide at least two numeric columns.","agrigeostat_error_multivariate");if(any(!stats::complete.cases(sf::st_drop_geometry(data)[vars]))).gs_abort("Multivariate variography requires complete paired values in version 0.3.0.","agrigeostat_error_multivariate");gs_crs_check(data,require_projected=TRUE,action="error");dup<-.gs_warn_duplicates(data,p,"gs_cross_variogram()");agg<-.gs_aggregate_duplicates(data,vars);data<-agg$data;g<-.gs_multivar_gstat(data,vars);cc<-.gs_coords(data);md<-max(stats::dist(cc));if(is.null(lag))lag<-md/(2*n_lags);cutoff<-lag*n_lags;args<-c(list(object=g,cutoff=cutoff,width=lag,cross=TRUE),list(...));if(!is.null(direction))args$alpha<-as.numeric(direction);v<-do.call(gstat::variogram,args);GeoStatVariogram(data=v,backend_data=g,response=p,settings=list(primary=p,secondary=secondary,variables=vars,lag=lag,n_lags=n_lags,direction=direction,cross=TRUE,duplicates=c(dup,list(aggregated_for_prediction=isTRUE(agg$aggregated),aggregation=if(isTRUE(agg$aggregated))"mean_by_location" else "none"))),engine="gstat")
}


