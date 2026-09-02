#' Declare two-dimensional geometry
#' @export
geom_2d <- function(x=NULL,y=NULL,units="m") GeometrySpec(dimension=2L,x=if(is.null(x))character() else as.character(x),y=if(is.null(y))character() else as.character(y),units=as.character(units),z=character(),z_sign="none",z_units="none",z_scale=1,mode="2d",depths=numeric(),method="none",extrapolate=FALSE)
