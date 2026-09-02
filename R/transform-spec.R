#' Declare a reversible response transformation
#' @export
transform_spec <- function(method = c("none","log","boxcox","arcsine","nst"),
                           lambda = NULL,
                           backtransform = c("naive","bias_corrected"),
                           options = NULL) {
  method <- match.arg(method)
  backtransform <- match.arg(backtransform)
  if (method == "nst") {
    if (is.null(options)) options <- nst_options()
    if (!inherits(options, "agrigeostat_nst_options"))
      .gs_abort("NST `options` must be created by nst_options().", "agrigeostat_error_transform")
  } else {
    if (!is.null(options))
      .gs_warn("`options` is ignored for non-NST transformations.", "agrigeostat_warning_transform")
    options <- list()
  }
  TransformSpec(
    method = method,
    lambda = if (is.null(lambda)) numeric() else as.numeric(lambda),
    backtransform = backtransform,
    options = options,
    state = list()
  )
}
