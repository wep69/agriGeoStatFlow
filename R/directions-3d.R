#' Declare 3D directional variogram sets
#' @export
dirs_3d <- function(azimuth, dip, tol_hor = NULL, tol_ver = NULL) {
  azimuth <- as.numeric(azimuth); dip <- as.numeric(dip)
  if (is.null(tol_hor)) tol_hor <- 22.5
  if (is.null(tol_ver)) tol_ver <- 22.5
  Direction3DSpec(azimuth=azimuth,dip=dip,tol_hor=as.numeric(tol_hor),tol_ver=as.numeric(tol_ver))
}
