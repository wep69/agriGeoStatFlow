#' Fit a spatiotemporal covariance model
#' @export
gs_fit_st <- function(spec, empirical = NULL, engine = "gstat-st", fit_method = 6L, bounds = NULL, ...) {
  if(engine!="gstat-st") .gs_abort("The space-time module currently supports `engine = 'gstat-st'`.","agrigeostat_error_engine")
  dots<-list(...)
  if(.gs_is_s7(spec,GeoStatVariogramST)) {
    if(is.null(empirical)) empirical<-spec
    cov<-dots$covariance %||% NULL; if(is.null(cov)) .gs_abort("When `spec` is a GeoStatVariogramST, supply `covariance = st_cov(...)`.","agrigeostat_error_st")
    data<-spec@data; rn<-spec@response; st<-spec@st
  } else if(is.list(spec)) {
    req<-c("data","response","st","covariance"); miss<-setdiff(req,names(spec)); if(length(miss)) .gs_abort(paste0("ST model list is missing: ",paste(miss,collapse=", ")),"agrigeostat_error_st")
    data<-spec$data; rn<-as.character(spec$response)[1]; st<-spec$st; cov<-spec$covariance
    if(is.null(empirical)) empirical<-gs_variogram_st(data, rn, st)
  } else .gs_abort("`spec` must be a GeoStatVariogramST or a list containing data, response, st, and covariance.","agrigeostat_error_st")
  if(!.gs_is_s7(empirical,GeoStatVariogramST)||!.gs_is_s7(st,STSpec)||!.gs_is_s7(cov,STCovSpec)) .gs_abort("Invalid ST fit components.","agrigeostat_error_st")
  init<-.gs_st_backend_model(cov,empirical,st@units)
  args<-list(object=empirical@backend_data,model=init,fit.method=as.integer(fit_method)); if(!is.null(bounds)){if(!is.list(bounds)||is.null(bounds$lower)||is.null(bounds$upper)).gs_abort("`bounds` must be list(lower=, upper=).","agrigeostat_error_st");args$lower<-bounds$lower;args$upper<-bounds$upper}
  fit<-tryCatch(do.call(gstat::fit.StVariogram,args),error=function(e).gs_abort(paste0("ST covariance fitting failed: ",conditionMessage(e)),"agrigeostat_error_numerical",parent=e))
  backend<-.gs_stidf(data,st,rn,"gs_fit_st()")
  prov<-list(package_version=.gs_package_version(),engine="gstat-st",engine_version=as.character(utils::packageVersion("gstat")),method="st",st_spec=st,covariance=cov,fit_method=fit_method,MSE=attr(fit,"MSE"),timestamp=as.character(Sys.time()))
  GeoStatFit(spec=list(st=st,covariance=cov),engine_fit=fit,engine="gstat-st",method="st",data=backend,response=rn,variogram_fit=empirical,provenance=prov)
}
