#' Build a compact ESDA bundle
#' @export
gs_esda <- function(data,response,views=c("hist","qq","voronoi","trend","cloud")) {q<-rlang::enquo(response);r<-.gs_col_name(data,q);comp<-list();if("hist"%in%views)comp$hist<-gs_hist(data,r);if("qq"%in%views)comp$qq<-gs_qq(data,r);if("voronoi"%in%views)comp$voronoi<-gs_voronoi(data,r);if("trend"%in%views)comp$trend<-gs_trend(data,r);if("cloud"%in%views)comp$cloud<-gs_vario_cloud(data,r);GeoStatESDA(components=comp,response=r,metadata=list(views=views))}
