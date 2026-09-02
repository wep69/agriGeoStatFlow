#' Extract raw engine fit
#' @export
gs_engine_fit <- function(object){if(.gs_is_s7(object,GeoStatFit))return(object@engine_fit);if(.gs_is_s7(object,GeoStatVariogramFit))return(object@backend_fit);.gs_abort("Object must be GeoStatFit or GeoStatVariogramFit.","agrigeostat_error_registry")}
