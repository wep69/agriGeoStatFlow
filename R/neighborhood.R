
#' Declare a local search neighborhood
#'
#' Elliptical (`shape = "ellipse"`, with `major`/`minor` radii and
#' `angle` = azimuth of the major axis, degrees clockwise from north)
#' and sector (`sectors` 4 or 8) neighborhoods are honoured by point
#' prediction for ok/sk/uk/idw fits on `sf` newdata: neighbours are
#' selected by scaled elliptical distance and, with sectors, at most
#' `ceiling(max_n / sectors)` nearest neighbours per sector. Combinations
#' the backend cannot honour (ellipse/sectors on a `stars` grid, or with
#' block/cokriging/indicator fits) are explicit errors, never silently
#' reduced to a circle.
#' @export
nb <- function(shape=c("circle","ellipse"),radius=Inf,min_n=1L,max_n=Inf,sectors=1L,major=NULL,minor=NULL,angle=0) {
 shape<-match.arg(shape)
 if(length(radius)!=1L||is.na(radius)||radius<=0) .gs_abort("`radius` must be positive (Inf allowed).","agrigeostat_error_spec")
 if(length(min_n)!=1L||is.na(min_n)||min_n<0) .gs_abort("`min_n` must be a non-negative integer.","agrigeostat_error_spec")
 if(length(max_n)!=1L||is.na(max_n)||max_n<1) .gs_abort("`max_n` must be >= 1 (Inf allowed).","agrigeostat_error_spec")
 if(max_n<min_n) .gs_abort("`max_n` must be >= `min_n`.","agrigeostat_error_spec")
 if(length(sectors)!=1L||!sectors%in%c(1L,4L,8L)) .gs_abort("`sectors` must be 1, 4 or 8.","agrigeostat_error_spec")
 if(shape=="ellipse"){
   if(is.null(major)||is.null(minor)||length(major)!=1L||length(minor)!=1L||
      !is.finite(major)||!is.finite(minor)||major<=0||minor<=0)
     .gs_abort("Elliptical neighborhoods require positive finite `major` and `minor` radii.","agrigeostat_error_spec")
   if(minor>major) .gs_abort("`minor` must not exceed `major`; rotate `angle` by 90 degrees instead.","agrigeostat_error_spec")
 } else if(!is.null(major)||!is.null(minor)) {
   .gs_abort("`major`/`minor` apply only to shape = 'ellipse'; supplying them for a circle is an error rather than a silent no-op.","agrigeostat_error_spec")
 }
 if(length(angle)!=1L||!is.finite(angle)) .gs_abort("`angle` must be a single finite azimuth in degrees (clockwise from north).","agrigeostat_error_spec")
 NeighborhoodSpec(shape=shape,radius=as.numeric(radius),min_n=as.integer(min_n),max_n=as.numeric(max_n),sectors=as.integer(sectors),major=if(is.null(major))numeric() else as.numeric(major),minor=if(is.null(minor))numeric() else as.numeric(minor),angle=as.numeric(angle) %% 180)
}
