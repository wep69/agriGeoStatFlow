\name{prior_spec}
\alias{prior_spec}
\title{Declare engine-neutral prior intent (translated per engine; unhonourable priors error)}
\usage{
prior_spec(range = NULL,
    sigma = NULL,
    nugget = NULL,
    fixed = NULL,
    reference = FALSE,
    options = list())
}
\arguments{
\item{range}{Prior declaration for the spatial range (e.g. list(value=, prob=) PC-prior intent); meaning is engine-specific.}
\item{sigma}{Spatial standard-deviation prior/parameter declaration.}
\item{nugget}{Nugget prior declaration.}
\item{fixed}{Fixed-effect prior scale declaration.}
\item{reference}{Logical: if TRUE, use the data-scaled empirical reference prior preset; it warns on every fit because the data inform the prior.}
\item{options}{Named list of declared options stored with the specification; unknown options are an error where the verb validates them.}
}
\value{
A PriorSpec object.
}
\description{
Declare engine-neutral prior intent (translated per engine; unhonourable priors error).
}
\details{
Module: Bayesian model-based geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Prior meaning is engine-specific: the same prior_spec() is a PC prior on practical range in INLA/sdmTMB, a lognormal on the GP length scale in brms, and inverse-gamma variance priors in spBayes. Declared priors an engine cannot honour are errors unless explicitly allowed. INLA posterior surfaces are latent/response-mean posteriors (observation noise excluded). FAILED diagnostics warn downstream.
}
\seealso{
\code{\link{mesh_auto}}, \code{\link{gs_bayes}}, \code{\link{gs_prior_predictive}}, \code{\link{gs_posterior_predict}}, \code{\link{gs_pp_check}}, \code{\link{gs_loo}}, \code{\link{gs_bayes_diagnostics}}, \code{\link{PriorSpec}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
prior_spec(range = list(value = 800, prob = 0.05), sigma = 1.5)
}
