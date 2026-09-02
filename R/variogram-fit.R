.gs_vgm_initial <- function(spec,emp){
  g <- emp@backend_data
  vr <- max(g$gamma,na.rm=TRUE)
  rg <- max(g$dist,na.rm=TRUE)/3
  nug <- if(length(spec@nugget)) spec@nugget else max(0, min(g$gamma,na.rm=TRUE)/2)
  ps <- if(length(spec@psill)) spec@psill else max(vr - nug, .Machine$double.eps)
  r <- if(length(spec@range)) spec@range else rg
  an <- if(.gs_is_s7(spec@anisotropy,AnisotropySpec)) c(spec@anisotropy@rotation, spec@anisotropy@range_ratio) else if(.gs_is_s7(spec@anisotropy,Anisotropy3DSpec)) c(spec@anisotropy@azimuth,spec@anisotropy@dip,spec@anisotropy@roll,spec@anisotropy@ratio_h,spec@anisotropy@ratio_v) else NULL
  args <- list(psill=ps, model=spec@models[1], range=r, nugget=nug, kappa=if(length(spec@kappa)) spec@kappa[1] else 0.5)
  if(!is.null(an)) args$anis <- an
  do.call(gstat::vgm, args)
}
#' Fit a variogram specification
#' @export
gs_fit_variogram <- function(spec,empirical,weights=c("cressie","equal")) {if(!.gs_is_s7(spec,VariogramSpec)||!.gs_is_s7(empirical,GeoStatVariogram)) .gs_abort("Use vgm_spec() and gs_variogram().","agrigeostat_error_variogram");weights<-match.arg(weights);init<-.gs_vgm_initial(spec,empirical);fit<-tryCatch(gstat::fit.variogram(empirical@backend_data,init,fit.sills=isTRUE(spec@fit),fit.ranges=isTRUE(spec@fit),fit.kappa=FALSE,fit.method=if(weights=="cressie")7 else 6),error=function(e).gs_abort(paste0("Variogram fitting failed: ",conditionMessage(e)),"agrigeostat_error_numerical",parent=e));GeoStatVariogramFit(model=tibble::as_tibble(fit),backend_fit=fit,spec=spec,empirical=empirical,engine="gstat",diagnostics=list(sserr=attr(fit,"SSErr"),singular=attr(fit,"singular")))}
.gs_auto_variogram_fit <- function(data,response){e<-gs_variogram(data,response);cands<-c("Sph","Exp","Gau");fits<-lapply(cands,function(m)try(gs_fit_variogram(vgm_spec(m),e),silent=TRUE));ok<-!vapply(fits,inherits,logical(1),what="try-error");if(!any(ok)).gs_abort("Automatic variogram candidates all failed.","agrigeostat_error_variogram");score<-vapply(fits[ok],function(x)x@diagnostics$sserr%||%Inf,numeric(1));fits[ok][[which.min(score)]]}
