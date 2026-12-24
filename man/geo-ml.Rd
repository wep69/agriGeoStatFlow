\name{geo-ml}
\alias{geo-ml}
\title{Spatial machine learning and residual kriging}
\description{Spatially validated quantile random forests, residual kriging, Area of
Applicability diagnostics, and model interpretation for agronomic spatial mapping.}
\details{Version 0.8.0 uses ranger as the default R-native regression engine.
Hyperparameter tuning is performed under a declared spatial resampling specification and
carries paired fold-bootstrap criterion uncertainty; tuning selection is not external
performance (nested spatial CV or a held-out area is required for that). Anti-leakage
guards refuse response-derived predictors (Pearson/Spearman/transformed-response
correlation > 0.999, covering monotone log/rank and lightly noised copies; > 0.99 warns
and is recorded), duplicated predictors and, by default, coordinate predictors by name,
exact value, correlation/monotone transform of a coordinate, or exact linear combination
of coordinates (declare \code{ml_ranger(..., allow_coordinate_predictors = TRUE)} only
for a declared interpolation estimand with AOA control). These are declared checks, not
a proof that no leakage exists: a sufficiently noised or non-monotone derivation cannot
be detected from the training frame alone, and the guard status says so. Declared
\code{preprocess} functions are called inside every fold with a validated contract
(exact row counts, row order when the injected row-id column/rownames are retained,
finite predictors, unchanged training response; response transformation inside
preprocess is refused). Limitation: preprocess receives the test predictors, so
transductive use of the test distribution cannot be prevented; a batch-dependence probe
is recorded in the leakage guard and the CV estimand is inductive only if the function
uses training-fold statistics exclusively. AOA is computed in the preprocessed model
space when preprocess is declared (provenance records it); preprocess with stars newdata
is an explicit error in \code{gs_aoa()} and a warned, recorded non-computation on
prediction, never a raw-space substitute. Residual kriging uses cross-fitted ML
residuals by default; in-sample residuals require the explicit
\code{allow_insample_residuals = TRUE} declaration. AOA is delegated to CAST using the
training predictors, model importance weights, and the actual spatial folds retained by
the fit, and is the declared default on ML/residual-kriging prediction (computed when
CAST is available, warned/recorded when not, skippable only with a declared reason). QRF
quantiles, residual-kriging variance, and AOA are distinct products and should not be
reported as interchangeable uncertainty measures.}
\value{The specification and fitting functions return S7 objects. Prediction functions
use the common \code{GeoStatFit} and \code{GeoStatSurface} contracts.}
\examples{
## Declared skip (optional engine / side effect):
if (identical(Sys.getenv("AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES"), "true")) {
d <- gs_data("agri_ml_mapping", response = "yield_t_ha",
             coords = c("x", "y"), crs = 31985)
fit <- gs_ml(d, yield_t_ha,
             predictors = c("ndvi", "elevation_m", "EC_dS_m", "clay_g_kg"),
             seed = 260901)
rk <- gs_residual_kriging(fit)
gs_explain(fit, "permutation")
} else {
  message("SKIP (declared): geo-ml topic example not run; ",
          "set AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES=true to run it.")
}
}
