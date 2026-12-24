\name{gs_reproducibility_bundle}
\alias{gs_reproducibility_bundle}
\title{Create a checksummed reproducibility bundle (raw data excluded unless requested)}
\usage{
gs_reproducibility_bundle(object,
    path,
    include_data = FALSE,
    include_predictions = TRUE,
    include_session = TRUE,
    checksum = "sha256")
}
\arguments{
\item{object}{An agriGeoStatFlow object of the class the verb requires (e.g. GeoStatFit for gs_predict()/gs_cv(), GeoStatVoxel for gs_slice()/gs_section()/gs_write_ncdf(), ML/residual-kriging fit for gs_aoa()/gs_explain()); wrong classes are explicit errors.}
\item{path}{Output path: bundle directory (gs_reproducibility_bundle()) or NetCDF file (gs_write_ncdf()).}
\item{include_data}{If TRUE, explicitly include the stored data in the bundle; excluded by default.}
\item{include_predictions}{If TRUE (default), include stored prediction products when available.}
\item{include_session}{If TRUE (default), include session information in the bundle.}
\item{checksum}{Checksum algorithm; currently "sha256".}
}
\value{
The normalised bundle path, invisibly.
}
\description{
Create a checksummed reproducibility bundle (raw data excluded unless requested).
}
\details{
Module: Tables, figures, reports and teaching. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_table}}, \code{\link{gs_plot}}, \code{\link{gs_report}}, \code{\link{gs_tour}}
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
bundle_dir <- file.path(tempdir(), "agrigeostatflow-bundle-example")
if (dir.exists(bundle_dir)) unlink(bundle_dir, recursive = TRUE)
gs_reproducibility_bundle(fit, bundle_dir, include_session = FALSE)
list.files(bundle_dir)
}
