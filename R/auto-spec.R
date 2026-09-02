#' Declare an auditable automated geostatistical search space
#'
#' @param transforms Character vector of response transformations.
#' @param models Character vector of variogram model codes understood by gstat.
#' @param anisotropy Logical vector indicating whether automatic 2D anisotropy is considered.
#' @param methods Character vector of prediction methods.
#' @param engines Character vector of engine identifiers.
#' @param max_candidates Maximum number of Cartesian-product candidates before pruning.
#' @export
auto_search <- function(transforms=c("none","log","nst"), models=c("Sph","Exp","Mat"), anisotropy=c(FALSE,TRUE), methods="ok", engines="gstat", max_candidates=100L){
  transforms<-unique(as.character(transforms)); models<-unique(as.character(models)); anisotropy<-unique(as.logical(anisotropy)); methods<-unique(as.character(methods)); engines<-unique(as.character(engines)); max_candidates<-as.integer(max_candidates)
  if(!length(transforms)||any(!transforms%in%c("none","log","boxcox","arcsine","nst"))) .gs_abort("`transforms` contains an unsupported transformation.","agrigeostat_error_auto")
  if(!length(models)||any(!models%in%c("Sph","Exp","Gau","Mat","Ste","Cir","Lin","Pow"))) .gs_abort("`models` contains an unsupported gstat variogram model.","agrigeostat_error_auto")
  if(!length(anisotropy)||anyNA(anisotropy)) .gs_abort("`anisotropy` must contain TRUE/FALSE values.","agrigeostat_error_auto")
  if(!length(methods)||any(!methods%in%c("ok","sk","uk","block","idw"))) .gs_abort("`methods` contains an unsupported method.","agrigeostat_error_auto")
  known<-geostat_engines()$engine
  if(!length(engines)||any(!engines%in%known)) .gs_abort("`engines` contains an unknown engine identifier. Inspect geostat_engines().","agrigeostat_error_auto")
  if(length(max_candidates)!=1L||is.na(max_candidates)||max_candidates<1L) .gs_abort("`max_candidates` must be a positive integer.","agrigeostat_error_auto")
  n<-length(transforms)*length(models)*length(anisotropy)*length(methods)*length(engines)
  if(n>max_candidates) .gs_abort(paste0("Declared search contains ",n," candidates, exceeding `max_candidates = ",max_candidates,"`."),"agrigeostat_error_auto")
  AutoSearchSpec(transforms=transforms,models=models,anisotropy=anisotropy,methods=methods,engines=engines,max_candidates=max_candidates,options=list())
}

.gs_auto_candidates <- function(search){
  stopifnot(.gs_is_s7(search,AutoSearchSpec))
  x<-expand.grid(transform=search@transforms,model=search@models,anisotropy=search@anisotropy,method=search@methods,engine=search@engines,KEEP.OUT.ATTRS=FALSE,stringsAsFactors=FALSE)
  x$candidate_id<-sprintf("C%03d",seq_len(nrow(x))); x<-x[,c("candidate_id","transform","model","anisotropy","method","engine")]
  tibble::as_tibble(x)
}

.gs_auto_aniso <- function(data,response){
  dirs<-c(0,45,90,135); ranges<-rep(NA_real_,length(dirs))
  for(i in seq_along(dirs)){
    ev<-try(gs_variogram(data,response,direction=dirs[i],tolerance=22.5),silent=TRUE)
    if(inherits(ev,"try-error")||nrow(ev@data)<3L) next
    d<-ev@data$dist; g<-ev@data$gamma; ok<-is.finite(d)&is.finite(g);d<-d[ok];g<-g[ok]
    if(length(d)<3L) next
    target<-0.95*max(g); hit<-which(g>=target); ranges[i]<-if(length(hit))min(d[hit]) else max(d)
  }
  if(sum(is.finite(ranges))<2L) return(NULL)
  major<-max(ranges,na.rm=TRUE); minor<-min(ranges,na.rm=TRUE); if(!is.finite(major)||major<=0||!is.finite(minor)||minor<=0)return(NULL)
  rotation<-dirs[which.max(ranges)]; ratio<-max(minor/major,.05)
  list(spec=aniso(range_ratio=ratio,rotation=rotation),diagnostics=tibble::tibble(direction=dirs,practical_range=ranges),rotation=rotation,range_ratio=ratio)
}
