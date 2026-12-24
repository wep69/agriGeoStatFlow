\name{gs_write_ncdf}
\alias{gs_write_ncdf}
\title{Write a voxel/surface product to NetCDF (requires the optional ncdf4 package)}
\usage{
gs_write_ncdf(object, path, variable = NULL, overwrite = FALSE, compression = 4L)
}
\arguments{
\item{object}{A GeoStatVoxel (or surface) product to write.}
\item{path}{Output path: bundle directory (gs_reproducibility_bundle()) or NetCDF file (gs_write_ncdf()).}
\item{variable}{Name of the NetCDF variable to write (NULL = the product attribute name).}
\item{overwrite}{If TRUE, overwrite an existing file; otherwise an existing file is an error.}
\item{compression}{NetCDF compression declaration.}
}
\value{
The output path, invisibly.
}
\description{
Write a voxel/surface product to NetCDF (requires the optional ncdf4 package).
}
\details{
Module: Three-dimensional soil geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{geom_3d}}, \code{\link{dirs_3d}}, \code{\link{aniso_3d}}, \code{\link{depth_function}}, \code{\link{gs_depth_standardise}}, \code{\link{gs_validate_3d}}, \code{\link{gs_voxel_grid}}, \code{\link{gs_slice}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
## Runs when the optional Suggests package(s) ncdf4 are installed; otherwise prints a
## declared SKIP. Writing NetCDF needs the optional Suggests package ncdf4; the file is
## written to tempdir().
if (requireNamespace("ncdf4", quietly = TRUE)) {
  set.seed(1)
  d <- expand.grid(x = seq(0, 400, length.out = 8),
                   y = seq(0, 300, length.out = 6))
  d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
    0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
    rnorm(nrow(d), 0, 0.04)
  d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
  d$depth_cm <- rep(c(5, 15, 30), length.out = nrow(d))
  g3 <- geom_3d(depth_cm, z_units = "cm")
  fit3 <- gs_fit(
  gs_spec(d, "pH",
    variogram = vgm_spec("Sph", nugget = 0.002, psill = 0.03, range = 180,
                         fit = FALSE),
    method = "ok", geometry = g3))
  vox <- gs_predict(fit3, gs_voxel_grid(d, nx = 5, ny = 4, z = c(5, 15, 30),
                                        geometry = g3))
  nc_file <- tempfile(fileext = ".nc")
  gs_write_ncdf(vox, nc_file)
  file.exists(nc_file)
} else {
  message("SKIP (declared): gs_write_ncdf example not run; ",
          "install ncdf4 (Suggests) to run it.")
}
}
