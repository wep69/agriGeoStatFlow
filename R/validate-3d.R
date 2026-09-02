#' Validate a 3D spatial dataset and vertical-axis contract
#' @export
gs_validate_3d <- function(data, geometry, check_duplicates = TRUE, check_units = TRUE) {
  if (!.gs_is_s7(geometry,GeometrySpec) || geometry@dimension!=3L) .gs_abort("`geometry` must be a 3D GeometrySpec.","agrigeostat_error_3d")
  if (geometry@mode=="depth_function") return(GeoStatDiagnostics(checks=tibble::tibble(check=c("geometry_mode","depths"),status=c("PASS","PASS")),details=list(depths=geometry@depths),context="3d_validation"))
  x<-.gs_prepare_3d(data,geometry,"gs_validate_3d()")
  cc<-sf::st_coordinates(x); dup<-duplicated(data.frame(X=cc[,1],Y=cc[,2],Z=cc[,3]))
  if(isTRUE(check_duplicates)&&any(dup)) .gs_abort("Duplicated x-y-z locations detected.","agrigeostat_error_3d")
  GeoStatDiagnostics(checks=tibble::tibble(check=c("projected_metre_crs","finite_z","unique_xyz"),status=c("PASS","PASS",if(any(dup))"FAIL" else "PASS")),details=list(n=nrow(x),z_range=range(cc[,3]),z_sign=geometry@z_sign,z_units=geometry@z_units,z_scale=geometry@z_scale),context="3d_validation")
}
