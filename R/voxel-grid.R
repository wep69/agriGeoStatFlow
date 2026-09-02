#' Build an x-y-z voxel prediction grid
#' @export
gs_voxel_grid <- function(data, nx = 100L, ny = 100L, z, geometry = NULL) {
  src<-if(.gs_is_s7(data,GeoStatFit)) data@data else .gs_point_sf(data,"gs_voxel_grid()")
  if(is.null(geometry) && .gs_is_s7(data,GeoStatFit)) geometry<-data@spec@geometry
  if(is.null(geometry)||!.gs_is_s7(geometry,GeometrySpec)||geometry@dimension!=3L) .gs_abort("A 3D GeometrySpec is required.","agrigeostat_error_3d")
  nx<-as.integer(nx); ny<-as.integer(ny); z<-as.numeric(z)
  if(nx<2L||ny<2L||!length(z)||any(!is.finite(z))) .gs_abort("`nx`, `ny` must be >=2 and `z` finite.","agrigeostat_error_3d")
  bb<-sf::st_bbox(src); xv<-seq(bb[["xmin"]],bb[["xmax"]],length.out=nx); yv<-seq(bb[["ymin"]],bb[["ymax"]],length.out=ny)
  arr<-array(NA_real_,dim=c(nx,ny,length(z)))
  dims<-stars::st_dimensions(x=xv,y=yv,z=z)
  out<-stars::st_as_stars(list(value=arr),dimensions=dims)
  sf::st_crs(out)<-sf::st_crs(src)
  attr(out,"agrigeostat_geometry")<-geometry
  attr(out,"agrigeostat_voxel")<-TRUE
  out
}

.gs_voxel_points <- function(grid, geometry) {
  dx<-stars::st_get_dimension_values(grid,"x"); dy<-stars::st_get_dimension_values(grid,"y"); dz<-stars::st_get_dimension_values(grid,"z")
  eg<-expand.grid(x=dx,y=dy,z=dz,KEEP.OUT.ATTRS=FALSE)
  zi<-as.numeric(eg$z)*geometry@z_scale; if(geometry@z_sign=="down")zi<--zi
  pts<-lapply(seq_len(nrow(eg)),function(i)sf::st_point(c(eg$x[i],eg$y[i],zi[i]),dim="XYZ"))
  sf::st_sf(.voxel_id=seq_len(nrow(eg)),geometry=sf::st_sfc(pts,crs=sf::st_crs(grid)))
}
