#' Declare the temporal axis of a spatiotemporal workflow
#' @export
st_spec <- function(time, units = NULL, regular = NULL, geometry = geom_2d()) {
  tq<-rlang::enquo(time); tn<-rlang::as_name(tq)
  if(is.null(units)) .gs_abort("`units` must be declared explicitly; the wrapper does not assume days.","agrigeostat_error_st")
  u<-tolower(as.character(units)[1]); map<-c(sec="secs",second="secs",seconds="secs",secs="secs",min="mins",minute="mins",minutes="mins",mins="mins",hour="hours",hours="hours",day="days",days="days",week="weeks",weeks="weeks")
  if(!u%in%names(map)) .gs_abort("Unsupported time unit. Use seconds/minutes/hours/days/weeks.","agrigeostat_error_st")
  if(!.gs_is_s7(geometry,GeometrySpec)) .gs_abort("`geometry` must be a GeometrySpec.","agrigeostat_error_st")
  if(geometry@dimension!=2L) .gs_abort("The current spatiotemporal gate implements x-y-t geostatistics. x-y-z-t remains outside this release gate.","agrigeostat_error_st")
  STSpec(time=tn,units=unname(map[u]),regular=if(is.null(regular)) NA else isTRUE(regular),geometry=geometry)
}

.gs_time_vector <- function(data, st) {
  if(!st@time%in%names(data)) .gs_abort(paste0("Time column `",st@time,"` is absent."),"agrigeostat_error_st")
  x<-data[[st@time]]
  if(inherits(x,"Date")) x<-as.POSIXct(x,tz="UTC")
  if(is.character(x)) {
    y<-suppressWarnings(as.POSIXct(x,tz="UTC")); if(all(is.na(y))) y<-suppressWarnings(as.POSIXct(as.Date(x),tz="UTC")); x<-y
  }
  if(!inherits(x,"POSIXct")||any(is.na(x))) .gs_abort("Time values must be Date/POSIXct or ISO-like character values convertible without loss.","agrigeostat_error_st")
  x
}

.gs_stidf <- function(data, st, response=NULL, context="spatiotemporal operation") {
  if(!requireNamespace("spacetime",quietly=TRUE)||!requireNamespace("sp",quietly=TRUE)) .gs_abort("The gstat-ST adapter requires optional packages `spacetime` and `sp`.","agrigeostat_error_engine")
  if(inherits(data,"stars")) .gs_abort("Convert stars observations to point records before empirical ST variography in 0.5.0.","agrigeostat_error_st")
  if(!inherits(data,"sf")) .gs_abort("Point observations must be sf/sftime.","agrigeostat_error_st")
  gs_crs_check(data,TRUE,"error"); tt<-.gs_time_vector(data,st)
  cc<-sf::st_coordinates(data)[,1:2,drop=FALSE]; key<-paste(format(cc[,1],digits=15),format(cc[,2],digits=15),format(tt,"%Y-%m-%dT%H:%M:%OS6",tz="UTC"),sep="|")
  if(anyDuplicated(key)) .gs_abort("Duplicated space-time keys detected. Aggregate or resolve duplicates explicitly before modeling.","agrigeostat_error_st")
  spobj<-methods::as(sf::st_geometry(data),"Spatial")
  df<-sf::st_drop_geometry(data); if(!is.null(response) && !response%in%names(df)) .gs_abort("Response column is absent.","agrigeostat_error_st")
  spacetime::STIDF(sp=spobj,time=tt,data=df)
}

