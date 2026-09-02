.gs_engine_registry <- function(){
  tibble::tibble(
    engine=c("gstat","fields","BalancedSampling","clhs","spsann","INLA-SPDE","brms","spBayes","spTimer","sdmTMB","ranger","CAST","GSTools","PyKrige","scikit-gstat","GStatSim","PyMC"),
    language=c(rep("R",12),rep("Python",5)),
    package=c("gstat","fields","BalancedSampling","clhs","spsann","INLA","brms","spBayes","spTimer","sdmTMB","ranger","CAST","gstools","pykrige","scikit-gstat","gstatsim","pymc"),
    capability=c(
      "variogram;kriging;cokriging;3d;spatiotemporal;simulation",
      "rbf;tps",
      "sampling_balanced",
      "sampling_clhs",
      "sampling_annealing",
      "bayes;spde",
      "bayes;gp;hsgp;loo",
      "bayes;gp",
      "bayes;spatiotemporal",
      "bayes;spde",
      "ml;qrf",
      "aoa;spatial_validation",
      "variogram;kriging;simulation;spatiotemporal",
      "kriging;3d;regression_kriging",
      "variogram;kriging",
      "kriging;simulation",
      "bayes;probabilistic_programming"
    ),
    introduced=c("0.1.0","0.2.0",rep("0.3.0",3),rep("0.7.0",5),rep("0.8.0",2),rep("0.9.0",5)),
    status=c(rep("supported",12),"bridge_status_roundtrip","bridge_status_roundtrip","bridge_status_roundtrip","bridge_status_roundtrip","bridge_status_roundtrip")
  )
}

#' List geostatistical engines and runtime capabilities
#' @param capability Optional capability substring.
#' @param python NULL for all engines, TRUE for Python only, FALSE for R only.
#' @param available NULL for all, TRUE for available only, FALSE for unavailable only.
#' @export
geostat_engines <- function(capability=NULL,python=NULL,available=NULL){
  x<-.gs_engine_registry();x$available<-NA
  ir<-x$language=="R";x$available[ir]<-vapply(x$package[ir],requireNamespace,quietly=TRUE,FUN.VALUE=logical(1))
  if(isTRUE(python)||!is.null(available)){
    ps<-gs_py_status();mp<-setNames(ps$available,ps$package);ip<-x$language=="Python";x$available[ip]<-unname(mp[x$package[ip]])
  }
  if(!is.null(python)){if(length(python)!=1L||is.na(python)).gs_abort("`python` must be NULL, TRUE, or FALSE.","agrigeostat_error_engine");x<-x[x$language==if(python)"Python" else "R",,drop=FALSE]}
  if(!is.null(capability)){capability<-as.character(capability);if(length(capability)!=1L||!nzchar(capability)).gs_abort("`capability` must be a non-empty string.","agrigeostat_error_engine");keep<-vapply(strsplit(x$capability,";",fixed=TRUE),function(z)capability%in%z,logical(1));x<-x[keep,,drop=FALSE]}
  if(!is.null(available)){if(length(available)!=1L||is.na(available)).gs_abort("`available` must be NULL, TRUE, or FALSE.","agrigeostat_error_engine");x<-x[!is.na(x$available)&x$available==available,,drop=FALSE]}
  tibble::as_tibble(x)
}
