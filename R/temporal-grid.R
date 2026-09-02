#' Build an x-y-time prediction grid
#' @export
gs_temporal_grid <- function(data, times, spatial_grid = NULL, geometry = NULL) {
  src<-if(.gs_is_s7(data,GeoStatFit)){if(inherits(data@data,"ST")) sf::st_as_sf(data@data@sp) else data@data}else data
  if(is.null(spatial_grid))spatial_grid<-gs_prediction_grid(src,nx=40,ny=40)
  if(!inherits(spatial_grid,"stars")) .gs_abort("`spatial_grid` must be a stars x-y grid.","agrigeostat_error_st")
  if(inherits(times,"Date"))times<-as.POSIXct(times,tz="UTC"); if(is.character(times))times<-as.POSIXct(times,tz="UTC")
  if(!inherits(times,"POSIXct")||any(is.na(times))||!length(times)) .gs_abort("`times` must be finite Date/POSIXct or ISO-like values.","agrigeostat_error_st")
  x<-stars::st_get_dimension_values(spatial_grid,"x"); y<-stars::st_get_dimension_values(spatial_grid,"y"); arr<-array(NA_real_,dim=c(length(x),length(y),length(times)))
  out<-stars::st_as_stars(list(value=arr),dimensions=stars::st_dimensions(x=x,y=y,time=times)); sf::st_crs(out)<-sf::st_crs(spatial_grid); attr(out,"agrigeostat_temporal_grid")<-TRUE; out
}

.gs_temporal_grid_stidf <- function(grid, st) {
  if(!requireNamespace("spacetime",quietly=TRUE)||!requireNamespace("sp",quietly=TRUE)) .gs_abort("Temporal-grid prediction requires optional packages `spacetime` and `sp`.","agrigeostat_error_engine")
  x<-stars::st_get_dimension_values(grid,"x"); y<-stars::st_get_dimension_values(grid,"y"); tt<-stars::st_get_dimension_values(grid,"time"); if(!inherits(tt,"POSIXct"))tt<-as.POSIXct(tt,origin="1970-01-01",tz="UTC")
  eg<-expand.grid(x=x,y=y,ti=seq_along(tt),KEEP.OUT.ATTRS=FALSE); sfp<-sf::st_as_sf(eg,coords=c("x","y"),crs=sf::st_crs(grid)); spobj<-methods::as(sfp,"Spatial"); spacetime::STIDF(sp=spobj,time=tt[eg$ti],data=data.frame(.grid_id=seq_len(nrow(eg))))
}
