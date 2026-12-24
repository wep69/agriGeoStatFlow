\name{gs_tour}
\alias{gs_tour}
\title{Guided teaching tour of the workflow blocks}
\usage{
gs_tour(topic = c("soil_mapping",
    "sampling",
    "3d_soil",
    "spatiotemporal",
    "bayesian",
    "geo_ml"),
    run = FALSE,
    seed = 260901)
}
\arguments{
\item{topic}{Tour/help topic.}
\item{run}{If TRUE, also create the lightweight deterministic artifact from the teaching dataset; no optional engine is run.}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
}
\value{
A list(topic, dataset, steps, seed, artifact, package_version), returned visibly.
}
\description{
Guided teaching tour of the workflow blocks.
}
\details{
Module: Tables, figures, reports and teaching. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_table}}, \code{\link{gs_plot}}, \code{\link{gs_report}}, \code{\link{gs_reproducibility_bundle}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
gs_tour("soil_mapping", run = FALSE)
}
