\name{geo-ml}
\alias{MLSpec}
\alias{GeoStatExplain}
\alias{ml_ranger}
\alias{gs_ml}
\alias{gs_ml_tune}
\alias{gs_residual_kriging}
\alias{gs_aoa}
\alias{gs_explain}
\title{Spatial machine learning and residual kriging}
\description{Spatially validated quantile random forests, residual kriging, Area of Applicability diagnostics, and model interpretation for agronomic spatial mapping.}
\usage{
ml_ranger(mtry = NULL, min_node_size = NULL, num_trees = 1000L,
  quantiles = c(0.05, 0.5, 0.95), importance = "permutation",
  num_threads = 1L, replace = TRUE, sample_fraction = 1, ...)

gs_ml(data, response, predictors, learner = ml_ranger(),
  resampling = spcv_blocks(k = 5), seed = NULL, ...)

gs_ml_tune(object_or_spec, grid = NULL, metric = "rmse",
  resampling = NULL, seed = NULL, ...)

gs_residual_kriging(ml_fit, variogram = "auto", engine = "gstat",
  crossfit = TRUE, ...)

gs_aoa(object, newdata, threshold = NULL, ...)

gs_explain(object, method = c("permutation", "pdp", "ale"),
  variables = NULL, ...)
}
\details{Version 0.8.0 uses ranger as the default R-native regression engine. Hyperparameter tuning is performed under a declared spatial resampling specification. Residual kriging uses cross-fitted ML residuals by default. AOA is delegated to CAST using the training predictors, model importance weights, and the actual spatial folds retained by the fit. QRF quantiles, residual-kriging variance, and AOA are distinct products and should not be reported as interchangeable uncertainty measures.}
\value{The specification and fitting functions return S7 objects. Prediction functions use the common \code{GeoStatFit} and \code{GeoStatSurface} contracts.}
\examples{
\dontrun{
d <- gs_data("agri_ml_mapping", response = "yield_t_ha",
             coords = c("x", "y"), crs = 31985)
fit <- gs_ml(d, yield_t_ha,
             predictors = c("ndvi", "elevation_m", "EC_dS_m", "clay_g_kg"),
             seed = 260901)
rk <- gs_residual_kriging(fit)
gs_explain(fit, "permutation")
}
}
