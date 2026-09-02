#' Semivariogram cloud
#' @export
gs_vario_cloud <- function(data,response,direction=NULL,tolerance=22.5) {data<-.gs_point_sf(data,"gs_vario_cloud()");q<-rlang::enquo(response);r<-.gs_col_name(data,q);v<-gstat::variogram(.gs_formula(r),data,cloud=TRUE,alpha=if(is.null(direction))0 else direction,tol.hor=tolerance);tibble::as_tibble(v)}
