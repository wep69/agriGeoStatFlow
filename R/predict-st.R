#' Predict from a fitted spatiotemporal geostatistical model
#'
#' `chunk_size` chunks point (non-grid) prediction rows for real;
#' chunked grid prediction is an explicit error. A NeighborhoodSpec
#' contributes `max_n` only: radius/min_n/ellipse/sector restrictions
#' are refused explicitly instead of being silently dropped.
#' @export
gs_predict_st <- function(object, newdata, type = c("prediction","se"), neighborhood = NULL, chunk_size = NULL, ...) {
  if(!.gs_is_s7(object,GeoStatFit)||object@method!="st"||object@engine!="gstat-st") .gs_abort("`object` must be a fitted gstat-ST GeoStatFit.","agrigeostat_error_st")
  type<-match.arg(type); st<-object@provenance$st_spec; cov<-object@provenance$covariance
  grid_mode<-inherits(newdata,"stars")
  if(!is.null(chunk_size)){
    if(length(chunk_size)!=1L||!is.finite(chunk_size)||chunk_size<1) .gs_abort("`chunk_size` must be a positive integer.","agrigeostat_error_st")
    if(grid_mode) .gs_abort("Chunked ST grid prediction is not implemented; refusing to silently ignore `chunk_size`. Predict points in chunks or drop chunk_size.","agrigeostat_error_st")
    chunk_size<-as.integer(chunk_size)
    if(nrow(newdata)>chunk_size){
      idx<-split(seq_len(nrow(newdata)),ceiling(seq_len(nrow(newdata))/chunk_size))
      parts<-lapply(idx,function(ii)gs_predict_st(object,newdata[ii,,drop=FALSE],type=type,neighborhood=neighborhood,chunk_size=NULL,...))
      return(do.call(rbind,parts))
    }
  }
  if(grid_mode){if(!all(c("x","y","time")%in%names(stars::st_dimensions(newdata)))) .gs_abort("ST prediction grid must contain x, y and time dimensions.","agrigeostat_error_st");nd<-.gs_temporal_grid_stidf(newdata,st)} else {nd<-.gs_stidf(newdata,st,NULL,"gs_predict_st()")}
  nmax<-Inf; stani<-if(length(cov@st_ani))cov@st_ani[1] else NULL
  if(!is.null(neighborhood)){
    if(.gs_is_s7(neighborhood,NeighborhoodSpec)){
      if(neighborhood@shape!="circle"||neighborhood@sectors!=1L||is.finite(neighborhood@radius)||neighborhood@min_n>1L)
        .gs_abort("ST prediction honours only max_n from a NeighborhoodSpec; radius/min_n/ellipse/sector restrictions are refused rather than silently dropped.","agrigeostat_error_st")
      nmax<-neighborhood@max_n
    } else if(is.numeric(neighborhood)&&length(neighborhood)==1) nmax<-as.numeric(neighborhood)
    else .gs_abort("`neighborhood` must be a NeighborhoodSpec or numeric nmax.","agrigeostat_error_st")
  }
  raw<-tryCatch(gstat::krigeST(.gs_formula(object@response),data=object@data,newdata=nd,modelList=object@engine_fit,nmax=nmax,stAni=stani,computeVar=TRUE,progress=FALSE,...),error=function(e).gs_abort(paste0("gstat::krigeST() failed: ",conditionMessage(e)),"agrigeostat_error_prediction",parent=e))
  dd<-raw@data; pn<-grep("\\.pred$",names(dd),value=TRUE)[1]; vn<-grep("\\.var$",names(dd),value=TRUE)[1]; if(!length(pn)||is.na(pn)) .gs_abort("ST backend returned no prediction column.","agrigeostat_error_prediction")
  vals<-if(type=="prediction")as.numeric(dd[[pn]]) else {if(!length(vn)||is.na(vn)).gs_abort("ST prediction variance unavailable.","agrigeostat_error_prediction");sqrt(pmax(as.numeric(dd[[vn]]),0))}
  if(grid_mode){dims<-dim(newdata[[1]]); out<-newdata; out[[1]]<-array(vals,dim=dims); names(out)<-if(type=="prediction")"prediction" else "se"; return(GeoStatSurface(data=out,type=type,provenance=object@provenance))}
  spout <- sf::st_as_sf(raw@sp)
  tvals <- as.POSIXct(raw@time, tz = "UTC")
  spout[[st@time]] <- tvals
  spout[[if(type=="prediction") "prediction" else "se"]] <- vals
  spout
}
