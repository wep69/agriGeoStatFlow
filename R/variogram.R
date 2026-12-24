
#' Compute an empirical variogram
#'
#' `direction` is an azimuth in degrees clockwise from north, in
#' [0, 360); `tolerance` is the angular half-width in (0, 90].
#' Invalid lags, cutoffs, directions or tolerances are errors, and a
#' constant or non-finite response is refused explicitly.
#' Estimators: `"matheron"` (classical), `"cressie"` /
#' `"cressie_hawkins"` (robust Cressie-Hawkins, via gstat) and
#' `"median"` (robust median of half squared differences, divided by
#' the Gaussian consistency factor `qchisq(0.5, 1)`; computed by the
#' package with the same lag binning, isotropic or single-direction
#' 2D only). The estimator is stored in `settings$estimator`, and
#' locations/response are stored in settings so
#' [gs_fit_variogram()] can calculate a simulation/bootstrap
#' envelope for exactly this estimator.
#' @export
gs_variogram <- function(data,response,lag=NULL,n_lags=12L,direction=NULL,tolerance=22.5,estimator=c("matheron","cressie","cressie_hawkins","median"),cutoff=NULL,geometry=NULL) {
  data<-.gs_point_sf(data,"gs_variogram()"); if(is.null(geometry)) geometry<-geom_2d()
  if(!.gs_is_s7(geometry,GeometrySpec)) .gs_abort("`geometry` must be a GeometrySpec.","agrigeostat_error_variogram")
  if(geometry@dimension==3L && geometry@mode=="3d") data<-.gs_prepare_3d(data,geometry,"gs_variogram()") else gs_crs_check(data,TRUE,"error")
  q<-rlang::enquo(response);r<-.gs_col_name(data,q)
  if(!r%in%names(data)||!is.numeric(data[[r]])) .gs_abort("`response` must name a numeric column.","agrigeostat_error_variogram")
  .gs_check_response_values(data[[r]],r,"gs_variogram()",require_variation=TRUE,min_n=5L)
  estimator<-match.arg(estimator)
  if(length(n_lags)!=1L||!is.finite(n_lags)||as.integer(n_lags)<1L) .gs_abort("`n_lags` must be a positive integer.","agrigeostat_error_variogram")
  n_lags<-as.integer(n_lags)
  if(!is.null(lag)&&(length(lag)!=1L||!is.finite(lag)||lag<=0)) .gs_abort("`lag` must be a positive finite distance.","agrigeostat_error_variogram")
  if(!is.null(cutoff)&&(length(cutoff)!=1L||!is.finite(cutoff)||cutoff<=0)) .gs_abort("`cutoff` must be a positive finite distance.","agrigeostat_error_variogram")
  if(length(tolerance)!=1L||!is.finite(tolerance)||tolerance<=0||tolerance>90) .gs_abort("`tolerance` must lie in (0, 90] degrees.","agrigeostat_error_variogram")
  if(!is.null(direction)&&!.gs_is_s7(direction,Direction3DSpec)){
    if(!is.numeric(direction)||!length(direction)||any(!is.finite(direction))||any(direction<0|direction>=360))
      .gs_abort("`direction` must be azimuth(s) in degrees clockwise from north, in [0, 360).","agrigeostat_error_variogram")
  }
  xyz<-sf::st_coordinates(data);maxd<-max(stats::dist(xyz))
  if(!is.finite(maxd)||maxd<=0) .gs_abort("All locations coincide; an empirical variogram is not identifiable.","agrigeostat_error_variogram")
  if(is.null(cutoff)) cutoff <- if(is.null(lag)) maxd/2 else lag * n_lags
  if(is.null(lag)) lag<-cutoff/n_lags
  if(estimator=="median"){
    if(geometry@dimension==3L) .gs_abort("The median variogram estimator is defined for 2D geometry; refusing to pool 3D pairs silently.","agrigeostat_error_variogram")
    if(.gs_is_s7(direction,Direction3DSpec)||length(direction)>1L) .gs_abort("The median variogram estimator supports isotropic or a single 2D direction; declare one direction at a time.","agrigeostat_error_variogram")
    v<-.gs_empirical_gamma(xyz[,1:2,drop=FALSE],as.numeric(data[[r]]),lag,n_lags,cutoff,estimator="median",direction=direction,tolerance=tolerance)
    bins<-v$bin; v$bin<-NULL
    v$id<-r; class(v)<-c("gstatVariogram","data.frame")
    if(!nrow(v)||all(!is.finite(v$gamma))) .gs_abort("The empirical variogram has no finite lag estimates; check `lag`/`cutoff`/`direction` against the sampling geometry.","agrigeostat_error_variogram")
    return(GeoStatVariogram(data=tibble::as_tibble(v),backend_data=v,response=r,settings=list(lag=lag,n_lags=n_lags,direction=direction,tolerance=tolerance,estimator=estimator,cutoff=cutoff,geometry=geometry,locations_xy=xyz[,1:2,drop=FALSE],response_values=as.numeric(data[[r]]),estimator_note="median of 0.5*(difference)^2 divided by qchisq(0.5,1) (Gaussian consistency factor); robust to outliers, less efficient under Gaussianity"),engine="gstat"))
  }
  base<-list(object=.gs_formula(r),locations=data,cutoff=cutoff,width=lag,cressie=estimator%in%c("cressie","cressie_hawkins"))
  if(.gs_is_s7(direction,Direction3DSpec)){
    comb<-expand.grid(azimuth=direction@azimuth,dip=direction@dip,KEEP.OUT.ATTRS=FALSE)
    vv<-lapply(seq_len(nrow(comb)),function(i){a<-base;a$alpha<-comb$azimuth[i];a$beta<-comb$dip[i];a$tol.hor<-direction@tol_hor;a$tol.ver<-direction@tol_ver;z<-do.call(gstat::variogram,a);z$azimuth<-comb$azimuth[i];z$dip<-comb$dip[i];z})
    v<-do.call(rbind,vv); class(v)<-class(vv[[1]])
  }else if(!is.null(direction)&&length(direction)>1L){
    vv<-lapply(direction,function(a0){a<-base;a$alpha<-a0;a$tol.hor<-tolerance;z<-do.call(gstat::variogram,a);z$azimuth<-a0;z})
    v<-do.call(rbind,vv); class(v)<-class(vv[[1]])
  }else{args<-base;if(!is.null(direction)){args$alpha<-direction;args$tol.hor<-tolerance};v<-do.call(gstat::variogram,args)}
  if(!nrow(v)||all(!is.finite(v$gamma)))
    .gs_abort("The empirical variogram has no finite lag estimates; check `lag`/`cutoff`/`direction` against the sampling geometry.","agrigeostat_error_variogram")
  GeoStatVariogram(data=tibble::as_tibble(v),backend_data=v,response=r,settings=list(lag=lag,n_lags=n_lags,direction=direction,tolerance=tolerance,estimator=estimator,cutoff=cutoff,geometry=geometry,locations_xy=if(geometry@dimension==2L) xyz[,1:2,drop=FALSE] else NULL,response_values=as.numeric(data[[r]]),estimator_note=if(estimator%in%c("cressie","cressie_hawkins")) "Cressie-Hawkins robust estimator (gstat cressie = TRUE)" else "Matheron classical estimator"),engine="gstat")
}

# Declustering-weighted empirical variogram (isotropic). Pair weights are
# w_i * w_j from cell declustering; the result mimics a gstatVariogram so
# fit.variogram() can consume it. Declared in settings$declustered.
.gs_weighted_variogram <- function(data, response, decluster_spec) {
  w <- gs_decluster(data, response, decluster_spec, diagnostic = FALSE)@weights
  w <- w / mean(w)
  xy <- .gs_coords(data); y <- as.numeric(data[[response]])
  n <- length(y); maxd <- max(stats::dist(xy)); cutoff <- maxd / 2
  n_lags <- 12L; lag <- cutoff / n_lags
  ii <- rep(seq_len(n), each = n); jj <- rep(seq_len(n), times = n)
  keep <- ii < jj; ii <- ii[keep]; jj <- jj[keep]
  d <- sqrt((xy[ii,1]-xy[jj,1])^2 + (xy[ii,2]-xy[jj,2])^2)
  g2 <- 0.5 * (y[ii] - y[jj])^2
  pw <- w[ii] * w[jj]
  bin <- pmin(n_lags, floor(d / lag) + 1L)
  rows <- lapply(seq_len(n_lags), function(b) {
    s <- bin == b & d <= cutoff
    if (!any(s)) return(NULL)
    data.frame(np = as.numeric(sum(s)), dist = sum(pw[s] * d[s]) / sum(pw[s]),
               gamma = sum(pw[s] * g2[s]) / sum(pw[s]),
               dir.hor = 0, dir.ver = 0, id = response,
               stringsAsFactors = FALSE)
  })
  v <- do.call(rbind, rows)
  if (is.null(v) || nrow(v) < 3L)
    .gs_abort("Declustering-weighted variogram has fewer than three populated lags.","agrigeostat_error_variogram")
  class(v) <- c("gstatVariogram", "data.frame")
  GeoStatVariogram(data = tibble::as_tibble(v), backend_data = v, response = response,
                   settings = list(lag = lag, n_lags = n_lags, direction = NULL,
                                   tolerance = 22.5, estimator = "decluster_weighted",
                                   cutoff = cutoff, geometry = geom_2d(),
                                   declustered = TRUE, decluster_spec = decluster_spec,
                                   locations_xy = xy, response_values = y),
                   engine = "gstat")
}
