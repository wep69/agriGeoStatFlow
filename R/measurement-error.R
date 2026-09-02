#' Declare measurement error
#' @export
meas_error <- function(variance=NULL,fraction=NULL,known=FALSE){MeasurementErrorSpec(variance=if(is.null(variance))numeric() else as.numeric(variance),fraction=if(is.null(fraction))numeric() else as.numeric(fraction),known=isTRUE(known))}

