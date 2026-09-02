# Guided teaching registry.
.gs_tour_registry <- function() list(
  soil_mapping=list(dataset="agri_soil_grid",steps=c("Normalize CRS-aware point data","Audit support and duplicates","Run ESDA","Estimate and fit variogram","Fit OK and deterministic baseline","Validate before mapping","Summarize uncertainty","Export report and provenance")),
  sampling=list(dataset="agri_sampling_covariates",steps=c("Define target population","Declare design inference","Compute inclusion probabilities when applicable","Select sites","Diagnose spatial balance","Protect legacy sites","Record design provenance")),
  `3d_soil`=list(dataset="agri_soil_profiles",steps=c("Audit horizon support","Choose 2.5D or full-3D strategy","Standardize depths explicitly","Declare vertical units","Fit directional structure","Predict voxel/slice products","Validate depth-aware predictions")),
  spatiotemporal=list(dataset="agri_irrigation_monitoring",steps=c("Declare time units","Audit site-time support","Estimate ST variogram","Select covariance family","Fit ST model","Use dependence-aware validation","Predict x-y-time products")),
  bayesian=list(dataset="agri_mbg_binary",steps=c("Define likelihood and estimand","Declare priors","Build/inspect mesh where required","Run prior predictive analysis","Fit Bayesian spatial model","Check posterior diagnostics","Run posterior predictive checks","Validate spatial transfer")),
  geo_ml=list(dataset="agri_ml_mapping",steps=c("Define predictors and prediction domain","Create spatial resampling","Fit ranger/QRF","Tune only inside spatial resampling","Assess AOA","Fit residual kriging only with cross-fitted residuals","Explain associations without causal claims"))
)
.gs_tour_artifact <- function(topic, dataset) {
  f<-system.file("extdata",paste0(dataset,".csv"),package="agriGeoStatFlow")
  if(!nzchar(f)||!file.exists(f))return(list(dataset=dataset,status="dataset_available_after_installation"))
  d<-utils::read.csv(f,check.names=FALSE);nums<-names(d)[vapply(d,is.numeric,logical(1))]
  sm<-if(length(nums))data.frame(variable=nums,mean=vapply(d[nums],mean,numeric(1),na.rm=TRUE),sd=vapply(d[nums],stats::sd,numeric(1),na.rm=TRUE),row.names=NULL) else data.frame()
  list(dataset=dataset,n=nrow(d),p=ncol(d),numeric_summary=sm,sha256=digest::digest(file=f,algo="sha256",serialize=FALSE))
}
#' Guided learning sequence for major geostatistical workflows
#' @param topic One of soil_mapping, sampling, 3d_soil, spatiotemporal, bayesian, or geo_ml.
#' @param run If TRUE, create a lightweight deterministic artifact from a frozen teaching dataset. No heavy optional engine is run.
#' @param seed Seed recorded in the returned object.
#' @return A list containing topic, dataset, ordered steps and optional lightweight artifact.
#' @export
gs_tour <- function(topic = c("soil_mapping","sampling","3d_soil","spatiotemporal","bayesian","geo_ml"), run = FALSE, seed = 260901) {
  topic<-match.arg(topic);if(length(run)!=1L||is.na(run)).gs_abort("`run` must be a logical scalar.","agrigeostat_error_tour");if(length(seed)!=1L||!is.finite(seed)).gs_abort("`seed` must be one finite number.","agrigeostat_error_tour")
  reg<-.gs_tour_registry();z<-reg[[topic]];out<-list(topic=topic,dataset=z$dataset,steps=tibble::tibble(step=seq_along(z$steps),instruction=z$steps),seed=as.numeric(seed),artifact=NULL,package_version=.gs_package_version())
  if(isTRUE(run)){set.seed(seed);out$artifact<-.gs_tour_artifact(topic,z$dataset)}
  out
}
