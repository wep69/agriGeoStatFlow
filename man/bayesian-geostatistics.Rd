\name{bayesian-geostatistics}
\alias{bayesian-geostatistics}
\title{Bayesian model-based geostatistics}
\description{Engine-neutral prior intent with per-engine translation, mesh proposals,
Bayesian spatial fitting, posterior prediction (HDI/pd/ROPE), predictive checks,
mandatory sampling diagnostics, and compatible PSIS-LOO comparison.}
\details{
Prior intent is translated per engine and the translation table
(component, origin, status, exact meaning) is stored in
\code{provenance$prior_translation} and available as
\code{gs_table(fit, "prior_translation")}. Statuses are
\code{translated}, \code{approximate_translation} (declared scale
reused in a different parametrisation, e.g. brms lognormal on the
GP length scale, which is not the practical range),
\code{engine_default}, and \code{ignored}. An explicitly declared
component the engine cannot honour (any prior for spTimer, range
for spBayes, nugget for sdmTMB, a lone range/sigma for the joint
sdmTMB PC prior) is an error unless
\code{prior_spec(..., options = list(allow_ignored_priors = TRUE))}
is declared. \code{reference = TRUE} is a data-scaled empirical
preset and warns on every fit. \code{options$sigma_prob} declares
P(sigma > sigma) for PC-prior engines (INLA/sdmTMB). Optional
engines stay in Suggests; a missing engine is an instructive error
(INLA is installed from the R-INLA repository, not CRAN).

\code{gs_posterior_predict(..., level, threshold, delta, rope)}
returns posterior mean/SD/median, HDI and equal-tailed intervals,
quantiles at any declared \code{probs}, and P(value > threshold),
probability of direction and ROPE mass against the declared
threshold/delta, with MCSE/ESS where draws exist
(\code{interval_type = "posterior_hdi"}). INLA quantiles are
computed by integrating the stored marginals, never silent NA;
the INLA surface is the latent/response-mean posterior
(\code{includes_observation_noise = FALSE}), unlike draws-based
posterior predictive surfaces. Prediction far outside the fitted
domain warns. sdmTMB/spTimer posterior prediction and non-brms
prior predictive are declared gates.

Diagnostics are mandatory where the engine samples and computed
at fit time: Stan engines report R-hat, ESS bulk/tail, divergences,
treedepth and BFMI (NA R-hat/ESS is not converged); single-chain
engines report post-burn-in ESS with no R-hat; INLA reports
DIC/WAIC/CPO failures and is never relabelled as MCMC.
\code{gs_pp_check()} coverage is in-sample posterior predictive
coverage, not validation. \code{gs_loo()} is pointwise PSIS-LOO
(not spatial/block), refuses fits on different data, and reports
Pareto-k counts and elpd differences with SEs.
}
\keyword{spatial}
