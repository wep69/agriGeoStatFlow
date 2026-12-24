\name{gs_auto}
\alias{gs_auto}
\title{Run auditable automated model search (candidate ledger, failures retained)}
\usage{
gs_auto(data,
    response,
    search = auto_search(),
    criterion = "rmse",
    resampling = "loo",
    geometry = geom_2d(),
    seed = NULL,
    ...)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{search}{Automated-search specification (see auto_search()).}
\item{criterion}{Search criterion name minimised over candidates (default "rmse").}
\item{resampling}{Resampling declaration for candidate assessment ("loo" or a SpatialCVSpec).}
\item{geometry}{Geometry specification from geom_2d() (default) or geom_3d().}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatAuto object.
}
\description{
Run auditable automated model search (candidate ledger, failures retained).
}
\details{
Module: Automation, Python and provenance. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{auto_search}}, \code{\link{gs_rank_models}}, \code{\link{gs_py_status}}, \code{\link{gs_py_install}}, \code{\link{gs_provenance}}, \code{\link{AutoSearchSpec}}, \code{\link{GeoStatAuto}}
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
gs_auto(d, pH, resampling = "loo", seed = 1,
  search = auto_search(transforms = "none", models = c("Sph", "Exp"),
                       anisotropy = FALSE, max_candidates = 10))
}
