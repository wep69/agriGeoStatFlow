#' Build inclusion probabilities from ancillary covariates
#' @export
gs_inclusion_probs <- function(x, formula=NULL, weights=NULL, n=NULL, normalize=TRUE) {
  cand <- .gs_point_candidates(x,"gs_inclusion_probs()")
  N<-nrow(cand); if(is.null(n))n<-N else n<-as.integer(n);if(n<1L||n>N).gs_abort("`n` must be between 1 and the number of candidates.","agrigeostat_error_design")
  if(is.null(formula)){score<-rep(1,N);vars<-character()} else {if(!inherits(formula,"formula")).gs_abort("`formula` must be a one-sided formula such as ~ elevation + ndvi.","agrigeostat_error_design");vars<-all.vars(formula);miss<-setdiff(vars,names(cand));if(length(miss)).gs_abort(paste0("Unknown inclusion covariate(s): ",paste(miss,collapse=", "),"."),"agrigeostat_error_design");attrs<-sf::st_drop_geometry(cand);if(any(!vapply(attrs[vars],is.numeric,logical(1)))).gs_abort("Inclusion-probability covariates must be numeric in version 0.3.0.","agrigeostat_error_design");if(is.null(weights))weights<-rep(1,length(vars));weights<-as.numeric(weights);if(length(weights)!=length(vars)||any(!is.finite(weights)|weights<0)).gs_abort("`weights` must be non-negative and match the covariates.","agrigeostat_error_design");M<-vapply(attrs[vars],.gs_rescale01,numeric(N));if(is.null(dim(M)))M<-matrix(M,ncol=1);score<-as.numeric(M%*%weights)+sqrt(.Machine$double.eps)}
  p<-if(normalize).gs_normalize_probs(score,n) else score
  attr(p,"n")<-n;attr(p,"covariates")<-vars;attr(p,"normalized")<-isTRUE(normalize);p
}
