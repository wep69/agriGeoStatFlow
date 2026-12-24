.gs_capability_registry <- function() tibble::tibble(
  module = c("core","esda","variography","prediction","validation","preprocessing","deterministic","rbf_tps","rbf_crs","interactive_esda","raster_interop","sampling_balanced","sampling_clhs","sampling_annealing","multivariate","indicator","probability","disjunctive","soil_3d","depth_spline","netcdf","spatiotemporal","spatial_cv","conditional_simulation","bootstrap_uncertainty","bayes_inla","bayes_brms","bayes_spbayes","bayes_sptimer","bayes_sdmtmb","geo_ml_qrf","geo_ml_residual_kriging","geo_ml_aoa"),
  engine = c("gstat","base","gstat","gstat","gstat","base/stats","base/gstat","fields","expint","plotly/crosstalk","terra","BalancedSampling","clhs","spsann","gstat","gstat","gstat","native+gstat","gstat","mpspline2","ncdf4","gstat-st","native; optional sperrorest/CAST","gstat","native","INLA-SPDE","brms/Stan","spBayes","spTimer","sdmTMB+tmbstan","ranger QRF","ranger+gstat","CAST"),
  package = c("gstat",NA,"gstat","gstat","gstat",NA,"gstat","fields","expint","plotly","terra","BalancedSampling","clhs","spsann","gstat","gstat","gstat","gstat","gstat","mpspline2","ncdf4","spacetime",NA,"gstat",NA,"INLA","brms","spBayes","spTimer","sdmTMB","ranger",NA,"CAST"),
  introduced = c(rep("0.1.0",5),"0.2.0","0.2.0","0.2.0","0.2.0","0.1.0","0.1.0",rep("0.3.0",7),rep("0.4.0",3),"0.5.0",rep("0.6.0",3),rep("0.7.0",5),rep("0.8.0",3)),
  required = c(TRUE,TRUE,TRUE,TRUE,TRUE,TRUE,TRUE,FALSE,FALSE,FALSE,FALSE,FALSE,FALSE,FALSE,TRUE,TRUE,TRUE,TRUE,TRUE,FALSE,FALSE,FALSE,TRUE,TRUE,TRUE,FALSE,FALSE,FALSE,FALSE,FALSE,FALSE,TRUE,FALSE)
)
#' Report capabilities
#' @export
gs_capabilities <- function(module=NULL,engine=NULL,installed_only=FALSE){
  x <- .gs_capability_registry();x$installed <- vapply(x$package,function(p)is.na(p)||requireNamespace(p,quietly=TRUE),logical(1));if(!is.null(module)){if(!module%in%unique(x$module)).gs_abort("Unknown module.","agrigeostat_error_registry");x<-x[x$module==module,,drop=FALSE]};if(!is.null(engine)){if(!engine%in%unique(x$engine)).gs_abort("Unknown engine.","agrigeostat_error_registry");x<-x[x$engine==engine,,drop=FALSE]};if(installed_only)x<-x[x$installed,,drop=FALSE];tibble::as_tibble(x)
}

.gs_capability_registry_legacy <- .gs_capability_registry
.gs_capability_registry <- function(){
  x <- .gs_capability_registry_legacy()
  add <- tibble::tibble(
    module=c("automation","engine_registry","python_bridge","provenance",
             "decision_products","conformal_labelled","posterior_hdi"),
    engine=c("native+gstat","native","reticulate","native",
             "native","native","native; optional INLA/brms/spBayes"),
    package=c(NA,NA,"reticulate","digest",NA,NA,NA),
    introduced=c(rep("0.9.0",4),rep("1.3.0",3)),
    required=c(TRUE,TRUE,FALSE,TRUE,TRUE,TRUE,TRUE)
  )
  # base-compatible row bind; no dplyr dependency
  tibble::as_tibble(rbind(as.data.frame(x),as.data.frame(add)))
}
