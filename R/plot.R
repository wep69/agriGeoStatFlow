#' Publication-oriented plot and export wrapper
#' @param object agriGeoStatFlow object.
#' @param type Plot type. The default is class-aware.
#' @param file Optional output path. Raster output uses `dpi`; PDF/SVG remain vector.
#' @param width,height Plot size in inches.
#' @param dpi Raster resolution; default 600.
#' @param ... Additional graphical arguments reserved for future use.
#' @return A ggplot object when `file` is NULL, otherwise the normalized file path invisibly.
#' @export
gs_plot <- function(object, type = NULL, file = NULL, width = 7, height = 5, dpi = 600, ...) {
  if (!is.numeric(width)||length(width)!=1L||!is.finite(width)||width<=0||!is.numeric(height)||length(height)!=1L||!is.finite(height)||height<=0) .gs_abort("`width` and `height` must be positive finite numbers.","agrigeostat_error_output")
  if (!is.numeric(dpi)||length(dpi)!=1L||!is.finite(dpi)||dpi<72) .gs_abort("`dpi` must be a finite number >= 72.","agrigeostat_error_output")
  p <- NULL
  if (.gs_is_s7(object, GeoStatVariogram)) {
    d<-as.data.frame(object@data); p<-ggplot2::ggplot(d,ggplot2::aes(x=.data$dist,y=.data$gamma))+ggplot2::geom_point()+ggplot2::labs(x="Distance",y="Semivariance")
  } else if (.gs_is_s7(object, GeoStatVariogramFit)) {
    d<-as.data.frame(object@empirical@data); p<-ggplot2::ggplot(d,ggplot2::aes(x=.data$dist,y=.data$gamma))+ggplot2::geom_point()
    ln<-tryCatch(gstat::variogramLine(object@backend_fit,maxdist=max(d$dist,na.rm=TRUE),n=200),error=function(e)NULL)
    if(!is.null(ln)) p<-p+ggplot2::geom_line(data=ln,ggplot2::aes(x=.data$dist,y=.data$gamma),inherit.aes=FALSE)
    p<-p+ggplot2::labs(x="Distance",y="Semivariance")
  } else if (.gs_is_s7(object, GeoStatCV)) {
    d<-as.data.frame(object@predictions); tp<-type %||% "observed_predicted"
    if(tp%in%c("observed_predicted","prediction")) p<-ggplot2::ggplot(d,ggplot2::aes(x=.data$observed,y=.data$predicted))+ggplot2::geom_point()+ggplot2::geom_abline(slope=1,intercept=0,linetype=2)+ggplot2::labs(x="Observed",y="Predicted")
    else if(tp=="residuals") p<-ggplot2::ggplot(d,ggplot2::aes(x=.data$predicted,y=.data$error))+ggplot2::geom_point()+ggplot2::geom_hline(yintercept=0,linetype=2)+ggplot2::labs(x="Predicted",y="Prediction error")
    else .gs_abort("Unsupported `type` for GeoStatCV.","agrigeostat_error_output")
  } else if (.gs_is_s7(object, GeoStatCompare) || (exists("GeoStatAuto",inherits=TRUE)&&tryCatch(.gs_is_s7(object,GeoStatAuto),error=function(e)FALSE))) {
    d<-if(.gs_is_s7(object,GeoStatCompare))as.data.frame(object@table) else as.data.frame(object@comparison); num<-names(d)[vapply(d,is.numeric,logical(1))]
    if(!length(num)).gs_abort("Comparison object has no numeric criterion to plot.","agrigeostat_error_output")
    y<-if(!is.null(type)&&type%in%num)type else num[1]; id<-if("candidate_id"%in%names(d))"candidate_id" else if("model"%in%names(d))"model" else names(d)[1]
    dd<-data.frame(id=as.character(d[[id]]),value=as.numeric(d[[y]]));p<-ggplot2::ggplot(dd,ggplot2::aes(x=stats::reorder(.data$id,.data$value),y=.data$value))+ggplot2::geom_col()+ggplot2::coord_flip()+ggplot2::labs(x=NULL,y=y)
  } else {
    d<-tryCatch(.gs_table_data(object, type),error=function(e)NULL)
    if(is.null(d)).gs_abort("No supported plot representation is available for this object.","agrigeostat_error_output")
    # Spatial product if x/y or coordinates are available.
    xy<-intersect(c("x","y"),names(d)); num<-setdiff(names(d)[vapply(d,is.numeric,logical(1))],xy)
    if(length(xy)==2L && length(num)) {val<-num[1];dd<-data.frame(x=d[[xy[1]]],y=d[[xy[2]]],value=d[[val]]);p<-ggplot2::ggplot(dd,ggplot2::aes(x=.data$x,y=.data$y,fill=.data$value))+ggplot2::geom_raster()+ggplot2::coord_equal()+ggplot2::labs(fill=val)}
    else if(ncol(d)>=2L && length(num)) {val<-num[1];dd<-data.frame(index=seq_len(nrow(d)),value=d[[val]]);p<-ggplot2::ggplot(dd,ggplot2::aes(x=.data$index,y=.data$value))+ggplot2::geom_line()+ggplot2::geom_point()+ggplot2::labs(x="Index",y=val)}
    else .gs_abort("The selected component has no plottable numeric data.","agrigeostat_error_output")
  }
  p<-p+ggplot2::theme_minimal()
  if(is.null(file))return(p)
  if(length(file)!=1L||!nzchar(file)).gs_abort("`file` must be a non-empty path.","agrigeostat_error_output")
  dirp<-dirname(file);if(!dir.exists(dirp)).gs_abort("The plot destination directory does not exist.","agrigeostat_error_output")
  ext<-tolower(tools::file_ext(file));if(!ext%in%c("png","tif","tiff","jpg","jpeg","pdf","svg")).gs_abort("Unsupported plot extension. Use png, tif/tiff, jpg/jpeg, pdf, or svg.","agrigeostat_error_output")
  args<-list(filename=file,plot=p,width=width,height=height,units="in");if(ext%in%c("png","tif","tiff","jpg","jpeg"))args$dpi<-dpi
  do.call(ggplot2::ggsave,args);invisible(normalizePath(file,mustWork=TRUE))
}
