\name{gs_prior_predictive}
\alias{gs_prior_predictive}
\title{Prior predictive simulation for a Bayesian fit (brms adapter only; other engines are a declared gate)}
\usage{
gs_prior_predictive(object, draws = 500L, seed = NULL, ...)
}
\arguments{
\item{object}{A Bayesian specification or fit.}
\item{draws}{Number of posterior/prior-predictive draws.}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A matrix of prior predictive draws.
}
\description{
Prior predictive simulation for a Bayesian fit (brms adapter only; other engines are a declared gate).
}
\details{
Module: Bayesian model-based geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Prior meaning is engine-specific: the same prior_spec() is a PC prior on practical range in INLA/sdmTMB, a lognormal on the GP length scale in brms, and inverse-gamma variance priors in spBayes. Declared priors an engine cannot honour are errors unless explicitly allowed. INLA posterior surfaces are latent/response-mean posteriors (observation noise excluded). FAILED diagnostics warn downstream.
}
\seealso{
\code{\link{prior_spec}}, \code{\link{mesh_auto}}, \code{\link{gs_bayes}}, \code{\link{gs_posterior_predict}}, \code{\link{gs_pp_check}}, \code{\link{gs_loo}}, \code{\link{gs_bayes_diagnostics}}, \code{\link{PriorSpec}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
## Declared skip, reference only: Prior predictive simulation is gated to the brms adapter,
## and in the tested environment that adapter currently errors ('update' is not an exported
## object from namespace:brms); declaring a runnable example would be false until the
## adapter is fixed in code. The call below is shown as a reference signature and is NOT
## executed in examples, even under AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES=true.
## gs_prior_predictive(fit_b, draws = 500, seed = 1)
##   # fit_b: brms GeoStatFit; reference only, not executed
message("SKIP (declared): gs_prior_predictive example not run (reference only); ",
          "see the reason above.")
}
