
#' Declare 2D geometric anisotropy
#'
#' `rotation` is the azimuth of the major (longest-range) axis in degrees,
#' measured clockwise from north (the +y axis): `rotation = 0` means the
#' major axis runs north-south, `rotation = 90` east-west. This is the
#' gstat `anis` convention, verified against the backend; it is *not* the
#' mathematical angle from the +x axis (convert with
#' `rotation = (90 - math_angle) %% 180`). Values are normalized modulo
#' 180. `range_ratio` is minor/major range, in (0, 1]. Anisotropy declared
#' here is held fixed during variogram fitting; it is not estimated, and
#' the fitted object records that.
#' @export
aniso <- function(range_ratio=1,rotation=0) {
  if(length(range_ratio)!=1L||!is.finite(range_ratio)||range_ratio<=0||range_ratio>1)
    .gs_abort("`range_ratio` must be a single value in (0, 1].","agrigeostat_error_variogram")
  if(length(rotation)!=1L||!is.finite(rotation))
    .gs_abort("`rotation` must be a single finite azimuth in degrees (clockwise from north).","agrigeostat_error_variogram")
  AnisotropySpec(rotation=as.numeric(rotation) %% 180,range_ratio=as.numeric(range_ratio))
}
