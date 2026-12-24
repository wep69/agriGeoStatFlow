\name{gs_rank_models}
\alias{gs_rank_models}
\title{Rank candidate models on declared criteria, with Pareto-frontier flags (recomputable from the ledger)}
\usage{
gs_rank_models(compare,
    criteria = c("rmse",
    "abs_me",
    "rms_std"),
    weights = NULL,
    pareto = TRUE)
}
\arguments{
\item{compare}{A GeoStatCompare or GeoStatAuto object whose candidate ledger is ranked.}
\item{criteria}{Declared comparison criteria.}
\item{weights}{Optional named criterion weights for the ranking score.}
\item{pareto}{Logical (default TRUE): also flag candidates on the Pareto frontier of the ranking criteria. Not Pareto-k LOO diagnostics.}
}
\value{
A GeoStatCompare object with scores, ranks and Pareto flags in its table.
}
\description{
Rank candidate models on declared criteria, with Pareto-frontier flags (recomputable from the ledger).
}
\details{
Module: Automation, Python and provenance. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{auto_search}}, \code{\link{gs_auto}}, \code{\link{gs_py_status}}, \code{\link{gs_py_install}}, \code{\link{gs_provenance}}, \code{\link{AutoSearchSpec}}, \code{\link{GeoStatAuto}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
auto <- gs_auto(d, pH, resampling = "loo", seed = 1,
  search = auto_search(transforms = "none", models = c("Sph", "Exp"),
                       anisotropy = FALSE, max_candidates = 10))
gs_rank_models(auto)
}
