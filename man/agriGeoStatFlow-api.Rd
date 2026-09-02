\name{agriGeoStatFlow-api}
\alias{agriGeoStatFlow-api}
\alias{gs_capabilities}
\alias{gs_blocks}
\alias{gs_data}
\alias{gs_validate_data}
\alias{gs_crs_check}
\alias{geom_2d}
\alias{gs_spec}
\alias{vgm_spec}
\alias{nb}
\alias{aniso}
\alias{gs_esda}
\alias{gs_hist}
\alias{gs_qq}
\alias{gs_voronoi}
\alias{gs_trend}
\alias{gs_vario_cloud}
\alias{gs_variogram}
\alias{gs_fit_variogram}
\alias{gs_fit}
\alias{gs_predict}
\alias{gs_interpolate}
\alias{gs_cv}
\alias{gs_compare}
\alias{gs_diagnostics}
\alias{gs_prediction_grid}
\alias{transform_spec}
\alias{nst_options}
\alias{gs_transform}
\alias{decluster}
\alias{gs_decluster}
\alias{gs_detrend}
\alias{meas_error}
\alias{gs_idw}
\alias{gs_polynomial}
\alias{gs_rbf}
\alias{gs_validate}
\alias{gs_subset}
\alias{gs_engine_fit}
\alias{sampling_spec}
\alias{gs_inclusion_probs}
\alias{gs_sample}
\alias{gs_balance}
\alias{gs_partition}
\alias{gs_next_campaign}
\alias{gs_cross_variogram}
\alias{gs_lmc}
\alias{gs_interpolate_multi}
\alias{gs_indicator}
\alias{gs_probability}
\alias{gs_disjunctive}
\alias{gs_check_bivariate}
\alias{geom_3d}
\alias{dirs_3d}
\alias{aniso_3d}
\alias{depth_function}
\alias{gs_depth_standardise}
\alias{gs_validate_3d}
\alias{gs_voxel_grid}
\alias{gs_slice}
\alias{gs_section}
\alias{gs_write_ncdf}
\alias{st_spec}
\alias{st_cov}
\alias{gs_variogram_st}
\alias{gs_fit_st}
\alias{gs_predict_st}
\alias{gs_temporal_grid}
\alias{spcv_blocks}
\alias{spcv_kmeans}
\alias{spcv_buffer}
\alias{spcv_ltlo}
\alias{gs_simulate}
\alias{gs_bootstrap}
\alias{gs_uncertainty}
\alias{prior_spec}
\alias{mesh_auto}
\alias{gs_bayes}
\alias{gs_prior_predictive}
\alias{gs_posterior_predict}
\alias{gs_pp_check}
\alias{gs_loo}
\alias{gs_bayes_diagnostics}
\title{agriGeoStatFlow 0.7.0 public API}
\description{
Public functions for data normalization, CRS and geometry checks, exploratory spatial data analysis,
variography, reversible preprocessing, deterministic interpolation, classical kriging, prediction,
cross-validation, withheld validation, model comparison, diagnostics, spatial sampling design, multivariate geostatistics, advanced kriging, and engine inspection.
}
\details{
The API is organized around a specification-then-fit grammar. Functions return standard \code{sf} or
\code{stars} data where appropriate and S7 specification, fit, validation, or product objects when
provenance and model state must be retained. Version 0.7.0 additionally provides engine-aware Bayesian prior, mesh, fitting, prediction, predictive-checking, diagnostics, and compatible PSIS-LOO workflows. Numerical geostatistical kernels are
delegated primarily to \pkg{gstat}; deterministic polynomial and radial-basis helpers are documented
in the package vignettes.
}
\seealso{\code{vignette("v00-foundations-to-advanced-tutorial", package = "agriGeoStatFlow")}}
\keyword{spatial}
