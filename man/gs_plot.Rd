\name{gs_plot}
\alias{gs_plot}
\title{Plot a package object (uncertainty labelled in the figure)}
\usage{
gs_plot(object, type = NULL, file = NULL, width = 7, height = 5, dpi = 600, ...)
}
\arguments{
\item{object}{An agriGeoStatFlow object of the class the verb requires (e.g. GeoStatFit for gs_predict()/gs_cv(), GeoStatVoxel for gs_slice()/gs_section()/gs_write_ncdf(), ML/residual-kriging fit for gs_aoa()/gs_explain()); wrong classes are explicit errors.}
\item{type}{Plot type name for the object (NULL = default plot for its class).}
\item{file}{Optional output figure file; NULL (default) returns the ggplot without writing.}
\item{width}{Figure width in inches (when writing to `file`).}
\item{height}{Figure height in inches (when writing to `file`).}
\item{dpi}{Figure resolution in dots per inch (when writing to `file`).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A ggplot object (written to `file` instead when a file is declared).
}
\description{
Plot a package object (uncertainty labelled in the figure).
}
\details{
Module: Tables, figures, reports and teaching. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_table}}, \code{\link{gs_report}}, \code{\link{gs_reproducibility_bundle}}, \code{\link{gs_tour}}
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
gs_plot(gs_variogram(d, "pH", lag = 75, n_lags = 6))
}
