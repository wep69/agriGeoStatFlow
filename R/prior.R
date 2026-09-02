#' Define engine-neutral Bayesian prior intent
#' @export
prior_spec <- function(range=NULL,sigma=NULL,nugget=NULL,fixed=NULL,reference=FALSE,options=list()) {
  parse_pos <- function(x,nm,zero=FALSE){if(is.null(x))return(numeric());x<-as.numeric(x);if(length(x)!=1L||!is.finite(x)||if(zero)x<0 else x<=0).gs_abort(paste0("`",nm,"` must be a finite ",if(zero)"non-negative" else "positive"," scalar."),"agrigeostat_error_prior");x}
  rr<-NULL
  if(!is.null(range)){
    if(is.numeric(range)){v<-parse_pos(range,"range");rr<-list(value=v,prob=0.05)}
    else if(is.list(range)&&!is.null(range$value)){v<-parse_pos(range$value,"range$value");pr<-as.numeric(range$prob%||%0.05);if(length(pr)!=1L||!is.finite(pr)||pr<=0||pr>=1).gs_abort("`range$prob` must lie in (0,1).","agrigeostat_error_prior");rr<-list(value=v,prob=pr)}
    else .gs_abort("`range` must be a positive scalar or list(value=, prob=).","agrigeostat_error_prior")
  }
  PriorSpec(range=rr,sigma=parse_pos(sigma,"sigma"),nugget=parse_pos(nugget,"nugget",TRUE),fixed=parse_pos(fixed,"fixed"),reference=isTRUE(reference),options=options)
}

.gs_prior_resolve <- function(priors,data,response,covariates=character()){
  if(!.gs_is_s7(priors,PriorSpec)).gs_abort("`priors` must be created by prior_spec().","agrigeostat_error_prior")
  xy<-.gs_coords(data); d<-as.matrix(stats::dist(xy)); dp<-d[upper.tri(d)]; dp<-dp[is.finite(dp)&dp>0]
  span<-if(length(dp))max(dp) else 1; y<-data[[response]]; sy<-stats::sd(y,na.rm=TRUE);if(!is.finite(sy)||sy<=0)sy<-1
  rr<-priors@range
  if(is.null(rr)&&isTRUE(priors@reference))rr<-list(value=max(span/3,.Machine$double.eps),prob=0.05)
  sg<-if(length(priors@sigma))priors@sigma else if(isTRUE(priors@reference))sy else numeric()
  ng<-if(length(priors@nugget))priors@nugget else if(isTRUE(priors@reference))sy/2 else numeric()
  fx<-if(length(priors@fixed))priors@fixed else if(isTRUE(priors@reference))2.5*sy else numeric()
  list(range=rr,sigma=sg,nugget=ng,fixed=fx,reference=priors@reference,options=priors@options)
}
