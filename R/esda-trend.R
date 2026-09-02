#' Broad spatial trend analysis
#' @export
gs_trend <- function(data,response,order=2L) {data<-.gs_point_sf(data,"gs_trend()");q<-rlang::enquo(response);r<-.gs_col_name(data,q);xy<-.gs_coords(data);fr<-data.frame(z=data[[r]],x=xy[,1],y=xy[,2]);fits<-list(x=stats::lm(z~stats::poly(x,degree=order,raw=TRUE),data=fr),y=stats::lm(z~stats::poly(y,degree=order,raw=TRUE),data=fr));GeoStatTrend(fits=fits,data=data,response=r)}
