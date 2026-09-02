#' Extract horizontal slices from a voxel product
#' @export
gs_slice <- function(object, depth, tolerance = NULL) {
  if(!.gs_is_s7(object,GeoStatVoxel)) .gs_abort("`object` must be a GeoStatVoxel.","agrigeostat_error_3d")
  z<-stars::st_get_dimension_values(object@data,"z"); depth<-as.numeric(depth)
  if(is.null(tolerance)) tolerance<-if(length(z)>1) min(diff(sort(unique(z))))/2 else Inf
  idx<-vapply(depth,function(d)which.min(abs(z-d)),integer(1)); if(any(abs(z[idx]-depth)>tolerance)) .gs_abort("Requested depth is outside slice tolerance.","agrigeostat_error_3d")
  object@data[,,,idx,drop=FALSE]
}
