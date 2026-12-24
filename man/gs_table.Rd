\name{gs_table}
\alias{gs_table}
\title{Publication-ready table from a package object without numerical recomputation}
\usage{
gs_table(object,
    component = NULL,
    format = c("data.frame",
    "markdown",
    "html",
    "csv",
    "flextable"),
    digits = 3,
    ...)
}
\arguments{
\item{object}{An agriGeoStatFlow object of the class the verb requires (e.g. GeoStatFit for gs_predict()/gs_cv(), GeoStatVoxel for gs_slice()/gs_section()/gs_write_ncdf(), ML/residual-kriging fit for gs_aoa()/gs_explain()); wrong classes are explicit errors.}
\item{component}{Named table component to extract (NULL = default for the object); unsupported components error with the available list.}
\item{format}{Output format name (see Usage for the accepted values).}
\item{digits}{Displayed digits in presentation formats (stored numeric columns are never recomputed).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A data.frame by default; character (markdown/html/csv) or flextable when declared in `format`.
}
\description{
Publication-ready table from a package object without numerical recomputation.
}
\details{
Module: Tables, figures, reports and teaching. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_plot}}, \code{\link{gs_report}}, \code{\link{gs_reproducibility_bundle}}, \code{\link{gs_tour}}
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
fit <- gs_fit(
  gs_spec(d, "pH", variogram = vgm_spec("Sph", nugget = 0.002, psill = 0.03, range = 180),
  method = "ok"))
grid <- gs_prediction_grid(d, nx = 10, ny = 8)
gs_table(fit, "interpretation")
}
