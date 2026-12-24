\name{automation-python}
\alias{automation-python}
\title{Auditable automation, engine registry, Python bridge, and provenance}
\description{Version 0.9.0 adds an auditable candidate-ledger workflow, deterministic
model ranking, a unified engine capability registry, optional Python environment
helpers, and cryptographic provenance extraction. Python is never imported at package
load and is not required for R-native workflows.}
\details{
The automated search is a declared Cartesian product followed by explicit pruning,
fitting, validation, and ranking. Candidate failures are retained rather than silently
discarded. \code{gs_auto(criterion = )} is validated before any candidate is fitted;
available criteria are the computed metrics (me, rmse, mae, mean_se, rms_std, crps,
mcse_crps, coverage_50/80/90/95, interval_score_95, pit_mean/sd/ks). Ranking in
\code{gs_auto()}, \code{gs_rank_models()} and \code{gs_compare()} scores every criterion
on its declared direction/target scale (me at 0, rms_std at 1, coverage at its nominal
level, interval_score_95/crps lower-is-better, PIT summaries at their uniform values),
never by raw minimisation; paired difference-vs-best intervals use the same scale. In
validation workflows, data-fitted transformations such as normal-score transformation
and automatically estimated Box-Cox lambda are pruned in 0.9.0 until fold-local
transformation refitting is available. This prevents information leakage.

The Python bridge is opt-in. The package does not call reticulate from .onLoad(), does
not initialize Python when \code{library(agriGeoStatFlow)} is called, and does not
silently substitute a Python backend for an R backend. Version 0.9.0 exposes status,
environment installation, numeric round-trip infrastructure, and an internal PyKrige
comparison adapter for local validation. Direct public Python model fitting remains
outside the common API until adapter-specific numerical gates pass.

\code{gs_provenance()} hashes normalized metadata and a data signature. It does not
embed the raw spatial observations in the returned provenance record.
}
\value{
\code{auto_search()} returns \code{AutoSearchSpec}; \code{gs_auto()} returns
\code{GeoStatAuto}; \code{gs_rank_models()} returns \code{GeoStatCompare}; engine/Python
status functions return tibbles or an invisible installation record;
\code{gs_provenance()} returns a list or character representation.
}
\examples{
## Declared skip (optional engine / side effect):
if (identical(Sys.getenv("AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES"), "true")) {
d <- gs_data("agri_soil_grid", response = "P_mg_dm3",
             coords = c("x", "y"), crs = 31985)
s <- auto_search(transforms = c("none", "log"),
                 models = c("Sph", "Exp", "Mat"),
                 anisotropy = c(FALSE, TRUE))
a <- gs_auto(d, P_mg_dm3, search = s, seed = 260901)
gs_rank_models(a, criteria = c("rmse", "abs_me"))
geostat_engines(capability = "kriging")
gs_py_status()
gs_provenance(a, "json")
} else {
  message("SKIP (declared): automation-python topic example not run; ",
          "set AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES=true to run it.")
}
}
