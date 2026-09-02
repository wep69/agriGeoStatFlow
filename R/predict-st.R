#' Predict from a fitted spatiotemporal geostatistical model
#' @export
gs_predict_st <- function(object, newdata, type = c("prediction","se"), neighborhood = NULL, chunk_size = NULL, ...) {
  if(!.gs_is_s7(object,GeoStatFit)||object@method!="st"||object@engine!="gstat-st") .gs_abort("`object` must be a fitted gstat-ST GeoStatFit.","agrigeostat_error_st")
  type<-match.arg(type); st<-object@provenance$st_spec; cov<-object@provenance$covariance
  grid_mode<-inherits(newdata,"stars")
  if(grid_mode){if(!all(c("x","y","time")%in%names(stars::st_dimensions(newdata)))) .gs_abort("ST prediction grid must contain x, y and time dimensions.","agrigeostat_error_st");nd<-.gs_temporal_grid_stidf(newdata,st)} else {nd<-.gs_stidf(newdata,st,NULL,"gs_predict_st()")}
  nmax<-Inf; stani<-if(length(cov@st_ani))cov@st_ani[1] else NULL
  if(!is.null(neighborhood)){if(.gs_is_s7(neighborhood,NeighborhoodSpec))nmax<-neighborhood@max_n else if(is.numeric(neighborhood)&&length(neighborhood)==1)nmax<-as.numeric(neighborhood) else .gs_abort("`neighborhood` must be a NeighborhoodSpec or numeric nmax.","agrigeostat_error_st")}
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
