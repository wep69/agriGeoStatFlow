\name{PriorSpec}
\alias{PriorSpec}
\title{S7 class storing prior declarations and options}
\usage{
PriorSpec(range = NULL,
    sigma = integer(0),
    nugget = integer(0),
    fixed = integer(0),
    reference = logical(0),
    options = NULL)
}
\arguments{
\item{range}{Stored range prior declaration.}
\item{sigma}{Spatial standard-deviation prior/parameter declaration.}
\item{nugget}{Stored nugget prior declaration.}
\item{fixed}{Fixed-effect prior scale declaration.}
\item{reference}{Stored logical: whether the empirical reference prior preset was declared.}
\item{options}{Named list of declared options stored with the specification; unknown options are an error where the verb validates them.}
}
\value{
A PriorSpec object.
}
\description{
S7 class storing prior declarations and options.
}
\details{
Module: Bayesian model-based geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Prior meaning is engine-specific: the same prior_spec() is a PC prior on practical range in INLA/sdmTMB, a lognormal on the GP length scale in brms, and inverse-gamma variance priors in spBayes. Declared priors an engine cannot honour are errors unless explicitly allowed. INLA posterior surfaces are latent/response-mean posteriors (observation noise excluded). FAILED diagnostics warn downstream.
}
\seealso{
\code{\link{prior_spec}}, \code{\link{mesh_auto}}, \code{\link{gs_bayes}}, \code{\link{gs_prior_predictive}}, \code{\link{gs_posterior_predict}}, \code{\link{gs_pp_check}}, \code{\link{gs_loo}}, \code{\link{gs_bayes_diagnostics}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
prior_spec(range = list(value = 800, prob = 0.05), sigma = 1.5)
}
