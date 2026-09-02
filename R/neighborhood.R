#' Declare a local search neighborhood
#' @export
nb <- function(shape=c("circle","ellipse"),radius=Inf,min_n=1L,max_n=Inf,sectors=1L,major=NULL,minor=NULL,angle=0) {
 shape<-match.arg(shape); NeighborhoodSpec(shape=shape,radius=as.numeric(radius),min_n=as.integer(min_n),max_n=as.numeric(max_n),sectors=as.integer(sectors),major=if(is.null(major))numeric() else as.numeric(major),minor=if(is.null(minor))numeric() else as.numeric(minor),angle=as.numeric(angle))
}
