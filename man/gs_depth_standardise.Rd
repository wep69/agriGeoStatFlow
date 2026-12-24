\name{gs_depth_standardise}
\alias{gs_depth_standardise}
\title{Standardise soil-profile values to declared standard depths}
\usage{
gs_depth_standardise(data,
    top,
    bottom,
    response,
    depths,
    id,
    method = "equal_area_spline",
    ...)
}
\arguments{
\item{data}{Profile data (data frame or sf) with top/bottom/response/id columns.}
\item{top}{Top depth column of each soil horizon (name or unquoted symbol).}
\item{bottom}{Bottom depth column of each soil horizon (name or unquoted symbol); must exceed `top`.}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{depths}{Standard depth values (cm) to standardise profile values to.}
\item{id}{Profile identifier column (name or unquoted symbol).}
\item{method}{Standardisation method: "equal_area_spline" (needs mpspline2) or "layerwise" (no optional engine).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A data frame (sf if the input was sf) with standard_depth and standard_value columns; method = "layerwise" needs no optional engine, "equal_area_spline" needs mpspline2.
}
\description{
Standardise soil-profile values to declared standard depths.
}
\details{
Module: Three-dimensional soil geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{geom_3d}}, \code{\link{dirs_3d}}, \code{\link{aniso_3d}}, \code{\link{depth_function}}, \code{\link{gs_validate_3d}}, \code{\link{gs_voxel_grid}}, \code{\link{gs_slice}}, \code{\link{gs_section}}
}
\references{
Bishop, T.F.A., McBratney, A.B. & Laslett, G.M. (1999). Modelling soil attribute depth functions with equal-area quadratic smoothing splines. Geoderma, 91, 27-45. doi:10.1016/S0016-7061(99)00003-8
}
\examples{
prof <- data.frame(
  id = rep(c("P1", "P2"), each = 3),
  top = rep(c(0, 10, 30), 2), bottom = rep(c(10, 30, 60), 2),
  soc = c(28, 22, 15, 25, 19, 12))
gs_depth_standardise(prof, top, bottom, soc, depths = c(5, 20, 45),
                     id = id, method = "layerwise")
}
