.gs_object_provenance <- function(object){
  z<-tryCatch(S7::prop(object,"provenance"),error=function(e)NULL);if(!is.null(z))return(z)
  z<-tryCatch(S7::prop(object,"metadata"),error=function(e)NULL);if(!is.null(z))return(z)
  list()
}
.gs_signature_data <- function(object){
  d<-tryCatch(S7::prop(object,"data"),error=function(e)NULL);if(is.null(d))d<-tryCatch(S7::prop(object,"sites"),error=function(e)NULL);if(is.null(d)||!inherits(d,"sf"))return(NULL)
  cc<-round(sf::st_coordinates(d),12);attrs<-sf::st_drop_geometry(d);r<-tryCatch(S7::prop(object,"response"),error=function(e)character());payload<-list(n=nrow(d),coordinates=cc,crs=sf::st_crs(d)$wkt%||%sf::st_crs(d)$input,response=if(length(r)&&r%in%names(attrs))round(as.numeric(attrs[[r]]),12) else NULL,column_names=names(attrs));digest::digest(payload,algo="sha256",serialize=TRUE)
}
.gs_clean_provenance <- function(x){
  if(is.null(x)||is.atomic(x)&&length(x)<=1000L)return(x)
  cls<-class(x)
  if(any(cls=="S7_object")||any(grepl("^(GeoStat|.*Spec$|.*Options$|PriorSpec$|MeshSpec$|MLSpec$|STSpec$|STCovSpec$)",cls))){
    # Preserve object identity without serialising embedded observations, engine fits,
    # external pointers, or large S7 property graphs into provenance JSON.
    return(list(class=cls[1],object_sha256=digest::digest(x,algo="sha256",serialize=TRUE)))
  }
  if(is.environment(x)||inherits(x,c("externalptr","python.builtin.object")))return(paste0("<",cls[1],">") )
  if(inherits(x,"sf"))return(list(class="sf",n=nrow(x),crs=sf::st_crs(x)$wkt%||%sf::st_crs(x)$input,sha256=digest::digest(x,algo="sha256",serialize=TRUE)))
  if(is.data.frame(x)){if(nrow(x)>1000L||ncol(x)>100L)return(list(class=cls[1],nrow=nrow(x),ncol=ncol(x),sha256=digest::digest(x,algo="sha256",serialize=TRUE)));return(lapply(as.list(x),.gs_clean_provenance))}
  if(is.list(x))return(lapply(x,.gs_clean_provenance))
  if(length(x)>1000L)return(paste0("<",cls[1]," length=",length(x)," sha256=",digest::digest(x,algo="sha256",serialize=TRUE),">"))
  if(is.object(x)&&!is.atomic(x))return(list(class=cls[1],object_sha256=digest::digest(x,algo="sha256",serialize=TRUE)))
  x
}
#' Extract reproducibility provenance without embedding raw data
#' @param object agriGeoStatFlow object.
#' @param format list, json, or text.
#' @export
gs_provenance <- function(object,format=c("list","json","text")){
  format<-match.arg(format);base<-.gs_clean_provenance(.gs_object_provenance(object));out<-list(object_class=class(object)[1],package="agriGeoStatFlow",package_version=.gs_package_version(),R_version=as.character(getRversion()),data_signature=.gs_signature_data(object),provenance=base)
  if(requireNamespace("sessioninfo",quietly=TRUE))out$session_platform<-tryCatch(sessioninfo::platform_info(),error=function(e)NULL)
  canon<-jsonlite::toJSON(out,auto_unbox=TRUE,null="null",digits=NA,POSIXt="ISO8601",force=TRUE);out$sha256<-digest::digest(canon,algo="sha256",serialize=FALSE)
  if(format=="list")return(out)
  js<-jsonlite::toJSON(out,auto_unbox=TRUE,null="null",digits=NA,POSIXt="ISO8601",pretty=format=="json",force=TRUE)
  if(format=="json")return(as.character(js))
  paste0("agriGeoStatFlow provenance\nclass: ",out$object_class,"\npackage_version: ",out$package_version,"\nR_version: ",out$R_version,"\ndata_signature: ",out$data_signature%||%"NA","\nsha256: ",out$sha256)
}
