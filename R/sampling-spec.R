.gs_sampling_inference <- function(method) {
  if (method %in% c("random","balanced")) "design_based" else if (method %in% c("clhs","annealing")) "calibration" else "geometric"
}
#' Declare a spatial sampling design
#' @export
sampling_spec <- function(method, n=NULL, probs=NULL, covariates=NULL, legacy=NULL, cost=NULL, seed=NULL, ...) {
  method <- match.arg(method, c("random","regular","hexagonal","balanced","clhs","annealing"))
  if (!is.null(n)) { n <- as.integer(n); if(length(n)!=1L||is.na(n)||n<1L) .gs_abort("`n` must be a positive integer.","agrigeostat_error_design") } else n <- integer()
  if (!is.null(probs)) { probs <- as.numeric(probs); if(!length(probs)||any(!is.finite(probs)|probs<0|probs>1)) .gs_abort("`probs` must contain finite inclusion probabilities in [0,1].","agrigeostat_error_design") }
  if (!is.null(cost) && is.numeric(cost) && any(!is.finite(cost)|cost<0)) .gs_abort("Sampling cost must be finite and non-negative.","agrigeostat_error_design")
  if (!is.null(seed)) {seed<-as.numeric(seed);if(length(seed)!=1L||!is.finite(seed)).gs_abort("`seed` must be a finite scalar.","agrigeostat_error_design")} else seed<-numeric()
  SamplingSpec(method=method,n=n,probs=probs,covariates=if(is.null(covariates))character() else as.character(covariates),legacy=legacy,cost=cost,seed=seed,inference=.gs_sampling_inference(method),options=list(...))
}
