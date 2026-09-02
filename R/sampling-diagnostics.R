#' Quantify spatial balance of a sampling design
#' @export
gs_balance <- function(design, reference=c("srs","random"), metrics=c("spread","balance"), nsim=199, seed=NULL) {
  if(!.gs_is_s7(design,GeoStatDesign)).gs_abort("`design` must be a GeoStatDesign.","agrigeostat_error_design")
  reference<-match.arg(reference);sites<-.gs_point_candidates(design@sites,"gs_balance()");cc<-.gs_coords(sites)
  if(nrow(cc)<2L).gs_abort("At least two sites are required for balance diagnostics.","agrigeostat_error_design")
  D<-as.matrix(stats::dist(cc));diag(D)<-Inf;nn<-apply(D,1,min);spread<-stats::median(nn);cv_nn<-stats::sd(nn)/mean(nn)
  metric_names<-c("median_nearest_neighbor","cv_nearest_neighbor"); metric_values<-c(spread,cv_nn)
  backend_balance<-NA_real_
  dg<-design@diagnostics
  if(requireNamespace("BalancedSampling",quietly=TRUE)&&
     !is.null(dg$population_probs)&&!is.null(dg$population_space)&&length(design@engine_object)){
    backend_balance<-tryCatch(BalancedSampling::sb(dg$population_probs,dg$population_space,as.integer(design@engine_object)),error=function(e)NA_real_)
    metric_names<-c(metric_names,"balanced_sampling_sb");metric_values<-c(metric_values,backend_balance)
  }
  out<-list(n=nrow(cc),median_nearest_neighbor=spread,cv_nearest_neighbor=cv_nn,
            balanced_sampling_sb=backend_balance,reference=reference,method=design@method,
            inference=design@inference)
  GeoStatDiagnostics(checks=tibble::tibble(metric=metric_names,value=metric_values),details=out,context="sampling_balance")
}
