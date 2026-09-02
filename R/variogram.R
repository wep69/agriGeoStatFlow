#' Compute an empirical variogram
#' @export
gs_variogram <- function(data,response,lag=NULL,n_lags=12L,direction=NULL,tolerance=22.5,estimator=c("matheron","cressie"),cutoff=NULL,geometry=NULL) {
  data<-.gs_point_sf(data,"gs_variogram()"); if(is.null(geometry)) geometry<-geom_2d()
  if(!.gs_is_s7(geometry,GeometrySpec)) .gs_abort("`geometry` must be a GeometrySpec.","agrigeostat_error_variogram")
  if(geometry@dimension==3L && geometry@mode=="3d") data<-.gs_prepare_3d(data,geometry,"gs_variogram()") else gs_crs_check(data,TRUE,"error")
  q<-rlang::enquo(response);r<-.gs_col_name(data,q);estimator<-match.arg(estimator);xyz<-sf::st_coordinates(data);maxd<-max(stats::dist(xyz));if(is.null(cutoff)) cutoff <- if(is.null(lag)) maxd/2 else lag * as.integer(n_lags);if(is.null(lag))lag<-cutoff/as.integer(n_lags)
  base<-list(object=.gs_formula(r),locations=data,cutoff=cutoff,width=lag,cressie=estimator=="cressie")
  if(.gs_is_s7(direction,Direction3DSpec)){
    comb<-expand.grid(azimuth=direction@azimuth,dip=direction@dip,KEEP.OUT.ATTRS=FALSE)
    vv<-lapply(seq_len(nrow(comb)),function(i){a<-base;a$alpha<-comb$azimuth[i];a$beta<-comb$dip[i];a$tol.hor<-direction@tol_hor;a$tol.ver<-direction@tol_ver;z<-do.call(gstat::variogram,a);z$azimuth<-comb$azimuth[i];z$dip<-comb$dip[i];z})
    v<-do.call(rbind,vv); class(v)<-class(vv[[1]])
  }else{args<-base;if(!is.null(direction)){args$alpha<-direction;args$tol.hor<-tolerance};v<-do.call(gstat::variogram,args)}
  GeoStatVariogram(data=tibble::as_tibble(v),backend_data=v,response=r,settings=list(lag=lag,n_lags=n_lags,direction=direction,tolerance=tolerance,estimator=estimator,cutoff=cutoff,geometry=geometry),engine="gstat")
}

