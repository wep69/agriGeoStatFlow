#' Compute an empirical spatiotemporal variogram surface
#' @export
gs_variogram_st <- function(data, response, st, spatial_lags = NULL, temporal_lags = NULL, cutoff = NULL, ...) {
  if(!.gs_is_s7(st,STSpec)) .gs_abort("`st` must be created by st_spec().","agrigeostat_error_st")
  q<-rlang::enquo(response); rn<-.gs_col_name(data,q); if(!rn%in%names(data)||!is.numeric(data[[rn]])) .gs_abort("`response` must name a numeric column.","agrigeostat_error_st")
  be<-.gs_stidf(data,st,rn,"gs_variogram_st()")
  xy<-sf::st_coordinates(data)[,1:2,drop=FALSE]; if(is.null(cutoff))cutoff<-max(stats::dist(xy))/3
  if(is.null(temporal_lags))temporal_lags<-0:5; temporal_lags<-as.numeric(temporal_lags)
  args<-list(formula=.gs_formula(rn),data=be,tlags=temporal_lags,cutoff=cutoff,tunit=st@units,assumeRegular=isTRUE(st@regular),progress=FALSE)
  if(!is.null(spatial_lags)){sl<-as.numeric(spatial_lags);if(length(sl)>1L){if(any(diff(sl)<=0)).gs_abort("`spatial_lags` boundaries must increase.","agrigeostat_error_st");args$boundaries<-sl;args$width<-stats::median(diff(sl))}else{if(!is.finite(sl)||sl<=0).gs_abort("`spatial_lags` width must be positive.","agrigeostat_error_st");args$width<-sl}}
  args<-c(args,list(...)); v<-tryCatch(do.call(gstat::variogramST,args),error=function(e).gs_abort(paste0("gstat ST variogram failed: ",conditionMessage(e)),"agrigeostat_error_numerical",parent=e))
  GeoStatVariogramST(data=data,backend_data=v,response=rn,st=st,settings=list(spatial_lags=spatial_lags,temporal_lags=temporal_lags,cutoff=cutoff,backend=be),engine="gstat-st")
}
