
#' Declare measurement error
#'
#' Pass the result to [gs_spec()] as `meas_error = meas_error(...)`.
#' The declared variance is then honoured: prediction targets the latent
#' signal excluding measurement error (filtered kriging), so prediction
#' at an observed location is no longer exact and its standard error is
#' no longer zero. `variance` is an absolute variance; `fraction` is the
#' share of the total fitted sill attributed to measurement error.
#' `known = TRUE` records that the value comes from instrument/replicate
#' information rather than being a modelling assumption; either way the
#' value used is recorded in the fit provenance.
#' @export
meas_error <- function(variance=NULL,fraction=NULL,known=FALSE){
  if(!is.null(variance)&&(length(variance)!=1L||!is.finite(variance)||variance<0))
    .gs_abort("`variance` must be a single non-negative finite value.","agrigeostat_error_spec")
  if(!is.null(fraction)&&(length(fraction)!=1L||!is.finite(fraction)||fraction<0||fraction>1))
    .gs_abort("`fraction` must be a single value in [0, 1].","agrigeostat_error_spec")
  if(!is.null(variance)&&!is.null(fraction))
    .gs_abort("Supply `variance` or `fraction`, not both.","agrigeostat_error_spec")
  MeasurementErrorSpec(variance=if(is.null(variance))numeric() else as.numeric(variance),fraction=if(is.null(fraction))numeric() else as.numeric(fraction),known=isTRUE(known))
}
