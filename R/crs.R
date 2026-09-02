#' Check coordinate reference system suitability
#' @export
gs_crs_check <- function(data,require_projected=TRUE,action=c("error","warn","return")) {
  action<-match.arg(action); if(!inherits(data,c("sf","stars"))) .gs_abort("CRS checks require sf or stars data.","agrigeostat_error_crs")
  crs<-sf::st_crs(data); ok<-!is.na(crs)
  projected<-ok && !isTRUE(sf::st_is_longlat(data)); valid<-ok && (!isTRUE(require_projected)||projected)
  msg<-if(!ok)"CRS is undefined." else if(isTRUE(require_projected)&&!projected)"Distance-based geostatistics require an appropriate projected CRS; geographic longitude/latitude is not silently treated as planar distance." else "CRS is suitable for the requested check."
  if(!valid&&action=="error") .gs_abort(msg,"agrigeostat_error_crs"); if(!valid&&action=="warn") .gs_warn(msg,"agrigeostat_warning_crs")
  structure(list(valid=valid,projected=projected,crs=crs,message=msg),class="agrigeostat_crs_check")
}
