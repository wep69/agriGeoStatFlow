
#' Declare declustering cells
#'
#' Pass the result to [gs_spec()] as `decluster = decluster(cell = ...)`:
#' the cell weights then enter empirical-variogram estimation (pair
#' weights `w_i * w_j`). Kriging weights themselves are not reweighted;
#' the covariance model already accounts for clustering in prediction.
#' @export
decluster <- function(cell=NULL,aspect=1,angle=0,origin=NULL){
  if(is.null(cell)) .gs_abort("`cell` must be supplied.","agrigeostat_error_decluster")
  if(length(cell)!=1L||!is.finite(cell)||cell<=0) .gs_abort("`cell` must be a positive finite cell size.","agrigeostat_error_decluster")
  if(length(aspect)!=1L||!is.finite(aspect)||aspect<=0) .gs_abort("`aspect` must be positive and finite.","agrigeostat_error_decluster")
  if(length(angle)!=1L||!is.finite(angle)) .gs_abort("`angle` must be a single finite value in degrees.","agrigeostat_error_decluster")
  if(!is.null(origin)&&(length(origin)!=2L||any(!is.finite(origin)))) .gs_abort("`origin` must be a finite length-2 coordinate.","agrigeostat_error_decluster")
  DeclusterSpec(cell=as.numeric(cell),aspect=as.numeric(aspect),angle=as.numeric(angle),origin=if(is.null(origin))numeric() else as.numeric(origin))
}
.gs_rotate_xy<-function(xy,angle){th<-angle*pi/180;R<-matrix(c(cos(th),-sin(th),sin(th),cos(th)),2,2,byrow=TRUE);xy%*%t(R)}
#' Compute declustering weights
#' @export
gs_decluster <- function(data,response,spec,diagnostic=TRUE){
  data<-.gs_point_sf(data,"gs_decluster()")
  if(!.gs_is_s7(spec,DeclusterSpec)) .gs_abort("Use decluster().","agrigeostat_error_decluster")
  q<-rlang::enquo(response);r<-.gs_col_name(data,q)
  if(!r%in%names(data)||!is.numeric(data[[r]])) .gs_abort("`response` must name a numeric column.","agrigeostat_error_decluster")
  .gs_check_response_values(data[[r]],r,"gs_decluster()",require_variation=FALSE,min_n=1L)
  xy<-.gs_rotate_xy(.gs_coords(data),spec@angle);ori<-if(length(spec@origin))spec@origin else c(min(xy[,1]),min(xy[,2]))
  ix<-floor((xy[,1]-ori[1])/spec@cell);iy<-floor((xy[,2]-ori[2])/(spec@cell*spec@aspect))
  key<-paste(ix,iy,sep=":");cnt<-table(key);rw<-1/as.numeric(cnt[key]);w<-rw/sum(rw)
  dg<-if(diagnostic)list(occupied_cells=length(cnt),n=nrow(data),unweighted_mean=mean(data[[r]]),weighted_mean=sum(w*data[[r]]),effective_sample_size=1/sum(w^2)) else list()
  GeoStatDecluster(data=data,weights=w,diagnostics=dg,spec=spec,response=r)
}
