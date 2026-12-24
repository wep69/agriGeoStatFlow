\name{gs_bayes}
\alias{gs_bayes}
\title{Fit a Bayesian model-based geostatistical model via a declared engine (INLA/brms/spBayes/...)}
\usage{
gs_bayes(data,
    response,
    covariates = NULL,
    engine = c("inla-spde",
    "brms",
    "spbayes",
    "sptimer",
    "sdmTMB"),
    family = stats::gaussian(),
    priors = prior_spec(reference = TRUE),
    mesh = NULL,
    time = NULL,
    seed = NULL,
    ...)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{covariates}{Names of fixed-effect covariate columns.}
\item{engine}{Bayesian engine name: "inla-spde", "brms", "spbayes", "sptimer" or "sdmTMB" (Suggests, opt-in).}
\item{family}{Response family (e.g. gaussian(), binomial()) where the engine supports it.}
\item{priors}{Prior specification (see prior_spec()); components an engine cannot honour are errors unless explicitly allowed.}
\item{mesh}{Mesh specification (see mesh_auto()) where the engine uses one.}
\item{time}{Optional time column name for spatiotemporal Bayesian engines.}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A Bayesian GeoStatFit object with prior-translation table.
}
\description{
Fit a Bayesian model-based geostatistical model via a declared engine (INLA/brms/spBayes/...).
}
\details{
Module: Bayesian model-based geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Prior meaning is engine-specific: the same prior_spec() is a PC prior on practical range in INLA/sdmTMB, a lognormal on the GP length scale in brms, and inverse-gamma variance priors in spBayes. Declared priors an engine cannot honour are errors unless explicitly allowed. INLA posterior surfaces are latent/response-mean posteriors (observation noise excluded). FAILED diagnostics warn downstream.
}
\seealso{
\code{\link{prior_spec}}, \code{\link{mesh_auto}}, \code{\link{gs_prior_predictive}}, \code{\link{gs_posterior_predict}}, \code{\link{gs_pp_check}}, \code{\link{gs_loo}}, \code{\link{gs_bayes_diagnostics}}, \code{\link{PriorSpec}}
}
\references{
Lindgren, F., Rue, H. & Lindström, J. (2011). An explicit link between Gaussian fields and Gaussian Markov random fields: the stochastic partial differential equation approach. JRSS-B, 73, 423-498 (see inst/references/agriGeoStatFlow_verified.bib).
}
\examples{
## Declared skip: Bayesian engine fit (INLA in Suggests; seconds-to-minutes scale). The
## real call below runs only under AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES=true with INLA
## installed.
if (identical(Sys.getenv("AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES"),
            "true") && requireNamespace("INLA", quietly = TRUE)) {
  set.seed(1)
  d <- expand.grid(x = seq(0, 400, length.out = 8),
                   y = seq(0, 300, length.out = 6))
  d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
    0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
    rnorm(nrow(d), 0, 0.04)
  d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
  pr <- prior_spec(range = list(value = 800, prob = 0.05), sigma = 1.5)
  mesh <- mesh_auto(d, strategy = "balanced")
  fit_b <- gs_bayes(d, "pH", engine = "inla-spde", priors = pr, mesh = mesh,
                    seed = 1)
  fit_b
} else {
  message("SKIP (declared): gs_bayes example not run; ",
          "set AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES=true with INLA installed to run it.")
}
}
