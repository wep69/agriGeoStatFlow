#' Declare a depth-function geometry route
#' @export
depth_function <- function(depths, method = c("equal_area_spline","layerwise"), extrapolate = FALSE) {
  method <- match.arg(method); depths <- sort(unique(as.numeric(depths)))
  if (!length(depths) || any(!is.finite(depths)) || any(depths<0)) .gs_abort("`depths` must contain finite non-negative standard depths.", "agrigeostat_error_3d")
  GeometrySpec(dimension=3L,x=character(),y=character(),units="m",z=character(),z_sign="down",z_units="cm",z_scale=.01,mode="depth_function",depths=depths,method=method,extrapolate=isTRUE(extrapolate))
}
