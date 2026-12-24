\name{gs_fit_st}
\alias{gs_fit_st}
\title{Fit a spatiotemporal covariance model (gstat-ST)}
\usage{
gs_fit_st(spec,
    empirical = NULL,
    engine = "gstat-st",
    fit_method = 6L,
    bounds = NULL,
    ...)
}
\arguments{
\item{spec}{A GeoStatVariogramST (with covariance = st_cov(...) in ...) or a list(data, response, st, covariance).}
\item{empirical}{Empirical ST variogram from gs_variogram_st() (NULL = computed from the spec list).}
\item{engine}{ST engine name; only "gstat-st" is supported.}
\item{fit_method}{Integer fit.method passed to gstat::fit.StVariogram() (default 6).}
\item{bounds}{Optional list(lower=, upper=) parameter bounds passed to gstat::fit.StVariogram().}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatFit object (method "st").
}
\description{
Fit a spatiotemporal covariance model (gstat-ST).
}
\details{
Module: Spatiotemporal geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{st_spec}}, \code{\link{st_cov}}, \code{\link{gs_variogram_st}}, \code{\link{gs_predict_st}}, \code{\link{gs_temporal_grid}}, \code{\link{STSpec}}, \code{\link{STCovSpec}}, \code{\link{GeoStatVariogramST}}
}
\references{
Gräler, B., Pebesma, E. & Heuvelink, G. (2016). Spatio-temporal interpolation using gstat. The R Journal, 8, 204-218. doi:10.32614/RJ-2016-014
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
d <- d[1:8, ]
dst <- do.call(rbind, lapply(1:4, function(i) {
  w <- d; w$date <- as.Date("2026-01-01") + (i - 1) * 30
  w$pH <- w$pH + 0.05 * i; w
}))
vst <- gs_variogram_st(dst, "pH", st_spec(date, units = "days"),
                       temporal_lags = 0:3)
cov <- st_cov("separable", sill = 4,
              space = vgm_spec("Exp", psill = 1, range = 100),
              time = vgm_spec("Exp", psill = 1, range = 2))
gs_fit_st(vst, covariance = cov)
}
