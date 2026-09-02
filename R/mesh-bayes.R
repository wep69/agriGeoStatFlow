#' Propose an SPDE mesh specification
#' @export
mesh_auto <- function(data,strategy=c("conservative","balanced","fast"),max_edge=NULL,cutoff=NULL,offset=NULL){
  strategy<-match.arg(strategy);data<-.gs_point_sf(data,"mesh_auto()");gs_crs_check(data,require_projected=TRUE,action="error")
  xy<-.gs_coords(data); xr<-diff(range(xy[,1]));yr<-diff(range(xy[,2]));diag<-sqrt(xr^2+yr^2);if(!is.finite(diag)||diag<=0).gs_abort("Mesh construction requires non-degenerate spatial extent.","agrigeostat_error_mesh")
  defs<-switch(strategy,conservative=list(max_edge=c(diag/18,diag/5),cutoff=diag/180,offset=c(diag/8,diag/3)),balanced=list(max_edge=c(diag/12,diag/4),cutoff=diag/120,offset=c(diag/10,diag/3)),fast=list(max_edge=c(diag/8,diag/3),cutoff=diag/80,offset=c(diag/12,diag/4)))
  me<-as.numeric(max_edge%||%defs$max_edge);co<-as.numeric(cutoff%||%defs$cutoff);of<-as.numeric(offset%||%defs$offset)
  MeshSpec(strategy=strategy,max_edge=me,cutoff=co,offset=of,crs=sf::st_crs(data),engine_object=NULL,provenance=list(package_version=.gs_package_version(),extent=diag,n=nrow(data),timestamp=as.character(Sys.time())))
}
