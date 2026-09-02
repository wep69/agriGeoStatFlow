.gs_dataset_names <- c("agri_soil_grid","agri_yield_field","agri_salinity_points","agri_pest_points","agri_sampling_covariates","agri_soil_profiles","agri_irrigation_monitoring","agri_mbg_binary","agri_ml_mapping")
#' Load or normalize agronomic spatial data
#' @export
gs_data <- function(data, response=NULL, coords=c("x","y"), crs=NULL, remove=FALSE) {
  if (is.character(data) && length(data)==1L && data %in% .gs_dataset_names) {
    path <- system.file("extdata", paste0(data,".csv"), package="agriGeoStatFlow")
    if (!nzchar(path)) .gs_abort("Teaching dataset file was not found in the installed package.","agrigeostat_error_data")
    data <- utils::read.csv(path, check.names=FALSE)
  }
  if (inherits(data,"sf")) return(gs_validate_data(data,response=response))
  if (!inherits(data,"data.frame")) .gs_abort("`data` must be a data.frame, sf object, or registered teaching dataset name.","agrigeostat_error_data")
  if (length(coords)!=2L || !all(coords %in% names(data))) .gs_abort("`coords` must name two existing coordinate columns.","agrigeostat_error_data")
  if (is.null(crs)) .gs_abort("Supply an explicit CRS when converting tabular coordinates to sf.","agrigeostat_error_crs")
  out <- sf::st_as_sf(data, coords=coords, crs=crs, remove=remove)
  gs_validate_data(out,response=response)
}
