#' Write a voxel product to NetCDF
#' @export
gs_write_ncdf <- function(object, path, variable = NULL, overwrite = FALSE, compression = 4L) {
  if(!.gs_is_s7(object,GeoStatVoxel)) .gs_abort("`object` must be a GeoStatVoxel.","agrigeostat_error_3d")
  if(!requireNamespace("ncdf4",quietly=TRUE)) .gs_abort("NetCDF export requires optional package `ncdf4`.","agrigeostat_error_engine")
  path<-normalizePath(path,mustWork=FALSE); if(file.exists(path)&&!isTRUE(overwrite)) .gs_abort("NetCDF path already exists; set `overwrite = TRUE`.","agrigeostat_error_io")
  dat<-object@data; nms<-names(dat); if(is.null(variable))variable<-nms[1]; if(!variable%in%nms).gs_abort("Requested voxel variable is absent.","agrigeostat_error_io")
  x<-as.numeric(stars::st_get_dimension_values(dat,"x")); y<-as.numeric(stars::st_get_dimension_values(dat,"y")); z<-as.numeric(stars::st_get_dimension_values(dat,"z")); a<-dat[[variable]]
  dx<-ncdf4::ncdim_def("x","m",x); dy<-ncdf4::ncdim_def("y","m",y); dz<-ncdf4::ncdim_def("z",object@geometry@z_units,z)
  vv<-ncdf4::ncvar_def(variable,"1",list(dx,dy,dz),missval=NA_real_,compression=max(0L,min(9L,as.integer(compression))))
  nc<-ncdf4::nc_create(path,list(vv),force_v4=TRUE); on.exit(ncdf4::nc_close(nc),add=TRUE); ncdf4::ncvar_put(nc,vv,a)
  ncdf4::ncatt_put(nc,0,"Conventions","CF-1.8"); ncdf4::ncatt_put(nc,"z","positive",object@geometry@z_sign); ncdf4::ncatt_put(nc,"z","agriGeoStatFlow_scale_to_m",object@geometry@z_scale); ncdf4::ncatt_put(nc,0,"crs_wkt",sf::st_crs(dat)$wkt %||% "")
  invisible(path)
}
