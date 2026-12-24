# Print methods that state the estimand/interpretation up front, so a
# bootstrap or CV object never presents itself as more than it is.
S7::method(print, GeoStatBootstrap) <- function(x, ...) {
  cat(sprintf("<GeoStatBootstrap> scheme=%s n=%d level=%.2f predictive=%s failures=%d/%d\n",
              x@scheme, x@n, x@level,
              isTRUE(x@metadata$predictive),
              x@metadata$n_failed %||% 0L, x@metadata$requested_n %||% x@n))
  cat(x@metadata$interpretation %||% "", "\n", sep = "")
  invisible(x)
}
S7::method(print, GeoStatCV) <- function(x, ...) {
  cat(sprintf("<GeoStatCV> method=%s scheme=%s n=%d\n",
              x@method, x@metadata$scheme %||% "?", x@metadata$n %||% nrow(x@predictions)))
  print(x@metrics)
  if (!is.null(x@metadata$estimand)) cat(x@metadata$estimand, "\n", sep = "")
  invisible(x)
}
S7::method(print, GeoStatUncertainty) <- function(x, ...) {
  cat(sprintf("<GeoStatUncertainty> source=%s type=%s level=%.2f\n",
              x@source, x@type, x@level))
  print(x@data)
  invisible(x)
}
.onLoad <- function(libname, pkgname) {
  S7::methods_register()
  invisible(NULL)
}
