\name{gs_provenance}
\alias{gs_provenance}
\title{Extract provenance from a package object}
\usage{
gs_provenance(object, format = c("list", "json", "text"))
}
\arguments{
\item{object}{An agriGeoStatFlow object of the class the verb requires (e.g. GeoStatFit for gs_predict()/gs_cv(), GeoStatVoxel for gs_slice()/gs_section()/gs_write_ncdf(), ML/residual-kriging fit for gs_aoa()/gs_explain()); wrong classes are explicit errors.}
\item{format}{Output format name (see Usage for the accepted values).}
}
\value{
Provenance as a list, JSON character, or text, as declared in `format`.
}
\description{
Extract provenance from a package object.
}
\details{
Module: Automation, Python and provenance. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{auto_search}}, \code{\link{gs_auto}}, \code{\link{gs_rank_models}}, \code{\link{gs_py_status}}, \code{\link{gs_py_install}}, \code{\link{AutoSearchSpec}}, \code{\link{GeoStatAuto}}
}
\references{
Sandve, G.K. et al. (2013). Ten simple rules for reproducible computational research. PLOS Computational Biology, 9, e1003285. doi:10.1371/journal.pcbi.1003285
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
fit <- gs_fit(
  gs_spec(d, "pH", variogram = vgm_spec("Sph", nugget = 0.002, psill = 0.03, range = 180),
  method = "ok"))
grid <- gs_prediction_grid(d, nx = 10, ny = 8)
gs_provenance(fit, "text")
}
