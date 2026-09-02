#' Extract a vertical section from a voxel product
#' @export
gs_section <- function(object, orientation = c("NS","EW"), at = NULL, tolerance = NULL) {
  if(!.gs_is_s7(object,GeoStatVoxel)) .gs_abort("`object` must be a GeoStatVoxel.","agrigeostat_error_3d")
  orientation<-match.arg(orientation); x<-stars::st_get_dimension_values(object@data,"x"); y<-stars::st_get_dimension_values(object@data,"y")
  vals<-if(orientation=="NS")x else y; if(is.null(at))at<-stats::median(vals); i<-which.min(abs(vals-at)); if(is.null(tolerance))tolerance<-if(length(vals)>1)min(diff(sort(unique(vals))))/2 else Inf
  if(abs(vals[i]-at)>tolerance) .gs_abort("Requested section is outside coordinate tolerance.","agrigeostat_error_3d")
  if(orientation=="NS") object@data[i,,,drop=FALSE] else object@data[,i,,drop=FALSE]
}
