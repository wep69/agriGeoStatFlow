#' Validate spatial point data
#' @export
gs_validate_data <- function(data,response=NULL,allow_missing=FALSE,allow_duplicates=TRUE) {
  data <- .gs_point_sf(data,"gs_validate_data()")
  if (is.na(sf::st_crs(data))) .gs_abort("Spatial data require a defined CRS.","agrigeostat_error_crs")
  xy <- .gs_coords(data)
  if (any(!is.finite(xy))) .gs_abort("Coordinates must be finite.","agrigeostat_error_data")
  if (!isTRUE(allow_duplicates) && anyDuplicated(data.frame(xy))) .gs_abort("Duplicated coordinates are not allowed by this validation policy.","agrigeostat_error_data")
  if (!is.null(response)) {
    q<-rlang::enquo(response); resp<-.gs_col_name(data,q)
    if (!resp %in% names(data)||!is.numeric(data[[resp]])) .gs_abort("`response` must name a numeric column.","agrigeostat_error_data")
    if (!isTRUE(allow_missing) && any(!is.finite(data[[resp]]))) .gs_abort("Response contains missing/non-finite values.","agrigeostat_error_data")
  }
  data
}
