#' Declare three-dimensional geometry
#' @export
geom_3d <- function(z, z_sign = c("down","up"), z_units = NULL, z_scale = NULL) {
  zq <- rlang::enquo(z); zn <- rlang::as_name(zq)
  z_sign <- match.arg(z_sign)
  if (is.null(z_units) || !length(z_units)) .gs_abort("`z_units` must be declared explicitly for 3D geometry.", "agrigeostat_error_3d")
  z_units <- as.character(z_units)[1]
  if (is.null(z_scale)) {
    conv <- c(m=1, metre=1, meter=1, cm=.01, mm=.001, km=1000)
    key <- tolower(z_units)
    if (!key %in% names(conv)) .gs_abort("Unknown vertical unit. Supply explicit `z_scale` to metres.", "agrigeostat_error_3d")
    z_scale <- unname(conv[key])
  }
  if (length(z_scale)!=1L || !is.finite(z_scale) || z_scale<=0) .gs_abort("`z_scale` must be a positive conversion factor to metres.", "agrigeostat_error_3d")
  GeometrySpec(dimension=3L,x=character(),y=character(),units="m",z=zn,z_sign=z_sign,z_units=z_units,z_scale=as.numeric(z_scale),mode="3d",depths=numeric(),method="none",extrapolate=FALSE)
}

.gs_horizontal_unit_m <- function(x) {
  cr <- sf::st_crs(x)
  if (is.na(cr)) return(FALSE)
  u <- tryCatch(cr$units_gdal, error=function(e) NA_character_)
  isTRUE(tolower(u %||% "") %in% c("metre","meter","metres","meters","m"))
}

.gs_prepare_3d <- function(data, geometry, context="3D operation") {
  if (!.gs_is_s7(geometry, GeometrySpec) || geometry@dimension != 3L || geometry@mode != "3d") .gs_abort("A full `geom_3d()` specification is required.", "agrigeostat_error_3d")
  data <- .gs_point_sf(data, context)
  gs_crs_check(data, require_projected=TRUE, action="error")
  if (!.gs_horizontal_unit_m(data)) .gs_abort("Full 3D workflows in version 0.4.0 require a projected CRS with horizontal units in metres.", "agrigeostat_error_3d")
  if (!geometry@z %in% names(data) || !is.numeric(data[[geometry@z]])) .gs_abort(paste0("Vertical column `",geometry@z,"` is missing or non-numeric."), "agrigeostat_error_3d")
  xy <- sf::st_coordinates(data)[,1:2,drop=FALSE]
  z0 <- as.numeric(data[[geometry@z]]) * geometry@z_scale
  zi <- if (geometry@z_sign == "down") -z0 else z0
  if (any(!is.finite(zi))) .gs_abort("Vertical coordinate contains non-finite values.", "agrigeostat_error_3d")
  attrs <- sf::st_drop_geometry(data)
  pts <- lapply(seq_len(nrow(attrs)), function(i) sf::st_point(c(xy[i,1],xy[i,2],zi[i]), dim="XYZ"))
  sf::st_sf(attrs, geometry=sf::st_sfc(pts, crs=sf::st_crs(data)))
}
