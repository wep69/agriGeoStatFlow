.gs_pareto_front <- function(x,cols){
  M<-as.matrix(x[,cols,drop=FALSE]); M[!is.finite(M)]<-Inf; n<-nrow(M);keep<-rep(TRUE,n)
  for(i in seq_len(n)){if(!keep[i])next;for(j in seq_len(n)){if(i==j)next;if(all(M[j,]<=M[i,])&&any(M[j,]<M[i,])){keep[i]<-FALSE;break}}};keep
}
#' Rank or Pareto-screen geostatistical models
#' @param compare GeoStatCompare or GeoStatAuto.
#' @param criteria Metric columns to minimize.
#' @param weights Optional non-negative weights.
#' @param pareto Whether to identify the non-dominated frontier.
#' @export
gs_rank_models <- function(compare,criteria=c("rmse","abs_me","rms_std"),weights=NULL,pareto=TRUE){
  if(.gs_is_s7(compare,GeoStatAuto))compare<-compare@comparison
  if(!.gs_is_s7(compare,GeoStatCompare)).gs_abort("`compare` must be GeoStatCompare or GeoStatAuto.","agrigeostat_error_auto")
  tab<-tibble::as_tibble(compare@table);if("status"%in%names(tab))tab<-tab[tab$status=="ok",,drop=FALSE]
  if(!nrow(tab)).gs_abort("No successful candidates are available for ranking.","agrigeostat_error_auto")
  if("abs_me"%in%criteria&&!"abs_me"%in%names(tab)&&"me"%in%names(tab))tab$abs_me<-abs(tab$me)
  miss<-setdiff(criteria,names(tab));if(length(miss)).gs_abort(paste0("Unavailable ranking criterion/criteria: ",paste(miss,collapse=", "),"."),"agrigeostat_error_auto")
  if(any(vapply(tab[criteria],function(z)!is.numeric(z),logical(1)))).gs_abort("Ranking criteria must be numeric.","agrigeostat_error_auto")
  usable<-vapply(tab[criteria],function(z)any(is.finite(z)),logical(1));if(!all(usable)){drop<-criteria[!usable];.gs_warn(paste0("Dropping ranking criteria with no finite values: ",paste(drop,collapse=", "),"."),"agrigeostat_warning_auto");criteria<-criteria[usable];if(!length(criteria)).gs_abort("No ranking criterion has finite values.","agrigeostat_error_auto")}
  if(is.null(weights))weights<-rep(1,length(criteria)) else {weights<-as.numeric(weights);if(length(weights)!=length(usable)).gs_abort("Explicit `weights` must match the originally requested criteria.","agrigeostat_error_auto");weights<-weights[usable]};weights<-as.numeric(weights);if(length(weights)!=length(criteria)||any(!is.finite(weights)|weights<0)||sum(weights)<=0).gs_abort("`weights` must be non-negative finite values matching usable `criteria`.","agrigeostat_error_auto");weights<-weights/sum(weights)
  Z<-sapply(criteria,function(nm){z<-tab[[nm]];lo<-min(z,na.rm=TRUE);hi<-max(z,na.rm=TRUE);if(!is.finite(lo)||!is.finite(hi))return(rep(Inf,length(z)));if(abs(hi-lo)<.Machine$double.eps)return(rep(0,length(z)));(z-lo)/(hi-lo)})
  if(is.null(dim(Z)))Z<-matrix(Z,ncol=1L);score<-as.numeric(Z%*%weights);tab$rank_score<-score;tab$pareto<-if(isTRUE(pareto)).gs_pareto_front(tab,criteria) else NA
  tie_id<-if("candidate_id"%in%names(tab))tab$candidate_id else sprintf("M%04d",seq_len(nrow(tab)));ord<-order(tab$rank_score,tie_id,na.last=TRUE);tab<-tab[ord,,drop=FALSE];tab$rank<-seq_len(nrow(tab))
  GeoStatCompare(table=tab,criterion=paste(criteria,collapse="+"),metadata=c(compare@metadata,list(criteria=criteria,weights=weights,pareto=isTRUE(pareto),tie_break="candidate_id lexical after weighted normalized score")))
}
