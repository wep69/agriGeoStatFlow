`%||%` <- function(x, y) if (is.null(x)) y else x
.gs_abort <- function(message, class, ..., call = rlang::caller_env()) rlang::abort(message, class = c(class, "agrigeostat_error"), ..., call = call)
.gs_warn <- function(message, class, ..., call = rlang::caller_env()) rlang::warn(message, class = c(class, "agrigeostat_warning"), ..., call = call)
.gs_require <- function(pkg, feature) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    hint <- if (identical(pkg, "INLA"))
      "INLA is not on CRAN; install it from the R-INLA repository (https://inla.r-inla-download.org/R/stable) with install.packages(\"INLA\", repos = c(getOption(\"repos\"), INLA = \"https://inla.r-inla-download.org/R/stable\"), dep = TRUE)."
    else paste0("Install it with install.packages(\"", pkg, "\").")
    .gs_abort(paste0("`", feature, "` requires optional package '", pkg,
                     "', which is not installed. ", hint,
                     " Optional engines are never made mandatory and no substitute engine is used silently."),
              "agrigeostat_error_engine")
  }
  invisible(TRUE)
}
.gs_is_s7 <- function(x, class) isTRUE(tryCatch(S7::S7_inherits(x, class), error = function(e) FALSE))
.gs_col_name <- function(data, quo) {
  expr <- rlang::get_expr(quo)
  if (is.symbol(expr)) { nm <- rlang::as_string(expr); if (nm %in% names(data)) return(nm) }
  val <- tryCatch(rlang::eval_tidy(quo), error = function(e) NULL)
  if (is.character(val) && length(val) == 1L) return(val)
  if (is.symbol(expr)) return(rlang::as_string(expr))
  .gs_abort("Column must be supplied as a column name or a single character string.", "agrigeostat_error_data")
}
.gs_point_sf <- function(data, feature = "this operation") {
  if (!inherits(data, "sf")) .gs_abort(paste0("`", feature, "` requires point data as an `sf` object. Use gs_data() first."), "agrigeostat_error_data")
  gt <- unique(as.character(sf::st_geometry_type(data, by_geometry = TRUE)))
  if (!all(gt %in% "POINT")) .gs_abort(paste0("`", feature, "` currently requires POINT geometry."), "agrigeostat_error_geometry")
  data
}
.gs_coords <- function(data) {
  cc <- sf::st_coordinates(.gs_point_sf(data))
  if (ncol(cc) < 2L) .gs_abort("At least two coordinates are required.", "agrigeostat_error_geometry")
  cc[, 1:2, drop = FALSE]
}
.gs_formula <- function(response) stats::reformulate(termlabels = character(0), response = response)
.gs_safe_name <- function(x) gsub("[^A-Za-z0-9_.]", "_", x)

.gs_package_version <- function() tryCatch(as.character(utils::packageVersion("agriGeoStatFlow")), error = function(e) "unknown_not_installed")


# Comparison table of a GeoStatCompare or GeoStatAuto (whose
# @comparison is itself a GeoStatCompare after ranking).
.gs_compare_table <- function(object) {
  if (.gs_is_s7(object, GeoStatCompare)) return(as.data.frame(object@table))
  cmp <- object@comparison
  if (.gs_is_s7(cmp, GeoStatCompare)) return(as.data.frame(cmp@table))
  as.data.frame(cmp)
}
