#' Inverse distance weighted interpolation
#' @export
gs_idw <- function(data, response, newdata, power = 2, neighborhood = nb(), engine = "gstat") {
  power <- as.numeric(power)
  if (length(power) != 1L || !is.finite(power) || power <= 0)
    .gs_abort("`power` must be positive.", "agrigeostat_error_interpolation")
  data <- .gs_point_sf(data, "gs_idw()")
  q <- rlang::enquo(response)
  r <- .gs_col_name(data, q)
  fit <- gs_interpolate(data, r, method = "idw", engine = engine,
                        neighborhood = neighborhood, idp = power)
  gs_predict(fit, newdata)
}
