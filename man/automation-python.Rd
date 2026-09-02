\name{automation-python}
\alias{AutoSearchSpec}
\alias{GeoStatAuto}
\alias{auto_search}
\alias{gs_auto}
\alias{gs_rank_models}
\alias{geostat_engines}
\alias{gs_py_status}
\alias{gs_py_install}
\alias{gs_provenance}
\title{Auditable automation, engine registry, Python bridge, and provenance}
\description{Version 0.9.0 adds an auditable candidate-ledger workflow, deterministic model ranking, a unified engine capability registry, optional Python environment helpers, and cryptographic provenance extraction. Python is never imported at package load and is not required for R-native workflows.}
\usage{
auto_search(transforms = c("none", "log", "nst"),
  models = c("Sph", "Exp", "Mat"), anisotropy = c(FALSE, TRUE),
  methods = "ok", engines = "gstat", max_candidates = 100L)

gs_auto(data, response, search = auto_search(), criterion = "rmse",
  resampling = "loo", geometry = geom_2d(), seed = NULL, ...)

gs_rank_models(compare, criteria = c("rmse", "abs_me", "rms_std"),
  weights = NULL, pareto = TRUE)

geostat_engines(capability = NULL, python = NULL, available = NULL)

gs_py_status(envname = NULL)

gs_py_install(envname = "r-agrigeostatflow",
  method = c("virtualenv", "conda"), packages = NULL, recreate = FALSE)

gs_provenance(object, format = c("list", "json", "text"))
}
\details{
The automated search is a declared Cartesian product followed by explicit pruning, fitting, validation, and ranking. Candidate failures are retained rather than silently discarded. In validation workflows, data-fitted transformations such as normal-score transformation and automatically estimated Box-Cox lambda are pruned in 0.9.0 until fold-local transformation refitting is available. This prevents information leakage.

The Python bridge is opt-in. The package does not call reticulate from .onLoad(), does not initialize Python when \code{library(agriGeoStatFlow)} is called, and does not silently substitute a Python backend for an R backend. Version 0.9.0 exposes status, environment installation, numeric round-trip infrastructure, and an internal PyKrige comparison adapter for local validation. Direct public Python model fitting remains outside the common API until adapter-specific numerical gates pass.

\code{gs_provenance()} hashes normalized metadata and a data signature. It does not embed the raw spatial observations in the returned provenance record.
}
\value{
\code{auto_search()} returns \code{AutoSearchSpec}; \code{gs_auto()} returns \code{GeoStatAuto}; \code{gs_rank_models()} returns \code{GeoStatCompare}; engine/Python status functions return tibbles or an invisible installation record; \code{gs_provenance()} returns a list or character representation.
}
\examples{
\dontrun{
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
}
}
