#' Declare declustering cells
#' @export
decluster <- function(cell=NULL,aspect=1,angle=0,origin=NULL){if(is.null(cell)).gs_abort("`cell` must be supplied.","agrigeostat_error_decluster");DeclusterSpec(cell=as.numeric(cell),aspect=as.numeric(aspect),angle=as.numeric(angle),origin=if(is.null(origin))numeric() else as.numeric(origin))}
.gs_rotate_xy<-function(xy,angle){th<-angle*pi/180;R<-matrix(c(cos(th),-sin(th),sin(th),cos(th)),2,2,byrow=TRUE);xy%*%t(R)}
#' Compute declustering weights
#' @export
gs_decluster <- function(data,response,spec,diagnostic=TRUE){data<-.gs_point_sf(data,"gs_decluster()");if(!.gs_is_s7(spec,DeclusterSpec)).gs_abort("Use decluster().","agrigeostat_error_decluster");q<-rlang::enquo(response);r<-.gs_col_name(data,q);xy<-.gs_rotate_xy(.gs_coords(data),spec@angle);ori<-if(length(spec@origin))spec@origin else c(min(xy[,1]),min(xy[,2]));ix<-floor((xy[,1]-ori[1])/spec@cell);iy<-floor((xy[,2]-ori[2])/(spec@cell*spec@aspect));key<-paste(ix,iy,sep=":");cnt<-table(key);rw<-1/as.numeric(cnt[key]);w<-rw/sum(rw);dg<-if(diagnostic)list(occupied_cells=length(cnt),n=nrow(data),unweighted_mean=mean(data[[r]],na.rm=TRUE),weighted_mean=sum(w*data[[r]],na.rm=TRUE),effective_sample_size=1/sum(w^2)) else list();GeoStatDecluster(data=data,weights=w,diagnostics=dg,spec=spec,response=r)}
