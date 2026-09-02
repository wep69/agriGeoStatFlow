.gs_interval_summary <- function(M, level){a<-(1-level)/2;tibble::tibble(mean=rowMeans(M,na.rm=TRUE),sd=apply(M,1,stats::sd,na.rm=TRUE),lower=apply(M,1,stats::quantile,probs=a,na.rm=TRUE,names=FALSE),median=apply(M,1,stats::median,na.rm=TRUE),upper=apply(M,1,stats::quantile,probs=1-a,na.rm=TRUE,names=FALSE))}
#' Standardize uncertainty summaries without merging uncertainty sources
#' @export
gs_uncertainty <- function(object, type = c("se","interval","simulation","coverage"), level = 0.95, ...) {
  type<-match.arg(type);if(length(level)!=1L||!is.finite(level)||level<=0||level>=1).gs_abort("`level` must lie in (0,1).","agrigeostat_error_uncertainty");dots<-list(...)
  if(.gs_is_s7(object,GeoStatFit)){
    if(type!="se").gs_abort("A fitted GeoStatFit directly supplies kriging standard error only; use gs_simulate() or gs_bootstrap() for interval distributions.","agrigeostat_error_uncertainty");nd<-dots$newdata %||% NULL;if(is.null(nd)).gs_abort("For a GeoStatFit, supply `newdata =` to summarize kriging standard error.","agrigeostat_error_uncertainty");d<-gs_predict(object,nd,type="se");return(GeoStatUncertainty(data=d,source="kriging_standard_error",type="se",level=as.numeric(level),metadata=list(method=object@method,engine=object@engine)))
  }
  if(.gs_is_s7(object,GeoStatSimulation))source<-if(object@conditional)"conditional_simulation" else "unconditional_simulation" else if(.gs_is_s7(object,GeoStatBootstrap))source<-paste0("bootstrap_",object@scheme) else .gs_abort("`object` must be GeoStatFit, GeoStatSimulation, or GeoStatBootstrap.","agrigeostat_error_uncertainty")
  M<-.gs_sim_matrix(object)
  if(type=="simulation")return(GeoStatUncertainty(data=M,source=source,type="simulation",level=as.numeric(level),metadata=list(n=ncol(M))))
  sm<-.gs_interval_summary(M,level)
  if(type=="coverage"){
    truth<-dots$truth %||% NULL;if(is.null(truth)).gs_abort("Coverage summaries require `truth =` on the same support.","agrigeostat_error_uncertainty");truth<-as.numeric(truth);if(length(truth)!=nrow(sm)).gs_abort("`truth` length must equal the simulation/bootstrap support size.","agrigeostat_error_uncertainty");cov<-mean(truth>=sm$lower & truth<=sm$upper,na.rm=TRUE);return(GeoStatUncertainty(data=tibble::tibble(coverage=cov,level=level,n=sum(is.finite(truth))),source=source,type="coverage",level=as.numeric(level),metadata=list(n_rep=ncol(M))))
  }
  GeoStatUncertainty(data=sm,source=source,type="interval",level=as.numeric(level),metadata=list(n_rep=ncol(M)))
}
