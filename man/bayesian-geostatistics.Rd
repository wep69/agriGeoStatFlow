\name{bayesian-geostatistics}
\alias{bayesian-geostatistics}
\title{Bayesian model-based geostatistics}
\description{Version 0.7.0 helpers for engine-neutral prior intent, mesh proposals, Bayesian spatial fitting, posterior prediction, predictive checks, diagnostics, and compatible PSIS-LOO comparison.}
\usage{
prior_spec(range = NULL, sigma = NULL, nugget = NULL, fixed = NULL, reference = FALSE, options = list())
mesh_auto(data, strategy = c("conservative", "balanced", "fast"), max_edge = NULL, cutoff = NULL, offset = NULL)
gs_bayes(data, response, covariates = NULL, engine = c("inla-spde", "brms", "spbayes", "sptimer", "sdmTMB"), family = stats::gaussian(), priors = prior_spec(reference = TRUE), mesh = NULL, time = NULL, seed = NULL, ...)
gs_prior_predictive(object, draws = 500L, seed = NULL, ...)
gs_posterior_predict(object, newdata, draws = 1000L, probs = c(0.025, 0.5, 0.975), seed = NULL, ...)
gs_pp_check(object, type = c("distribution", "residual", "spatial", "coverage"), ndraws = 200L, level = 0.95, ...)
gs_loo(..., moment_match = FALSE)
gs_bayes_diagnostics(object, rhat = 1.01, ess_bulk = 400, ess_tail = 400, ...)
}
\details{The common interface preserves engine-specific semantics. INLA diagnostics are not relabelled as MCMC diagnostics. PSIS-LOO is restricted to compatible brms fits in this release. Posterior prediction is gated where an installed backend does not expose a validated draw-to-prediction adapter.}
\keyword{spatial}
