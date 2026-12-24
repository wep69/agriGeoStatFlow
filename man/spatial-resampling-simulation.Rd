\name{spatial-resampling-simulation}
\alias{spatial-resampling-simulation}
\title{Spatial resampling, simulation, bootstrap, and uncertainty}
\description{Dependence-aware validation and explicit stochastic uncertainty products.
Cross-validation refits the declared model inside each training fold; the bootstrap
returns a predictive distribution; uncertainty summaries carry Monte Carlo standard
errors.}
\details{
Spatial cross-validation (\code{gs_cv()}) refits the declared model inside each
training fold: variogram family, kappa, anisotropy, neighborhood and method
options come from the specification, and variogram parameters are re-estimated
without the held-out data (a user-supplied \code{fit = FALSE} variogram is held
at its declared values). Duplicated coordinates share a fold, folds are paired
across compared models under a common seed, the seed declared in \code{spcv_*()}
is honoured, and \code{metadata$estimand} states the protocol;
\code{predictions} carry \code{row_id}, coordinates, per-row PIT/CRPS/
interval score (Gaussian plug-in from stored SE; \code{NA} without SE) and
train-test nearest-neighbour distance for every held-out row. Metrics are
\code{NA}, with counts reported, when any held-out prediction is missing;
probabilistic metrics (coverage by level, CRPS, interval score, PIT
summaries) are also \code{NA} when any row lacks a usable SE.
\code{metadata$calibration} stores coverage/interval score by declared
level with binomial MCSE and \code{metadata$nn_distances} the distance
distributions. The validation estimand is declared
(\code{metadata$estimand_type}: interpolation, held-out blocks, or
extrapolation to a new area) via \code{estimand =} in \code{spcv_*()}/
\code{gs_cv()}; NNDM/kNNDM folds matching train-test distances to a
declared prediction support are declared with
\code{nndm = list(mode = "knndm", prediction_xy = ...)} in the
\code{spcv_*()} spec. Declaring extrapolation without distance matching
warns and is recorded. Declarations that would have no effect under
\code{nndm} (block size, buffer/radius, k-means scale, reps for mode
"nndm", k above the number of locations) are errors, not silent no-ops.
Matching quality conditions the estimand status: relaxed folds or a
relative Wasserstein-1 discrepancy above 0.25 warn and the status stops
claiming distance matching. Wasserstein-1 weighting is declared
(unique locations in fold diagnostics, held-out rows in CV metadata).
Calibration MCSE is a row-level binomial/row SE ignoring fold, location,
repetition and duplicate correlation.

\code{gs_bootstrap()} returns a predictive distribution: each replicate refits
the variogram under the declared scheme and draws one conditional simulation
given the observed response, combining parameter and conditional spatial
uncertainty. Block/IDW products are explicitly labelled sensitivity
distributions (\code{metadata$predictive = FALSE}), not predictive intervals.
Refit failures are counted, warned about and recorded in the metadata.

\code{gs_uncertainty()} interval and coverage summaries report Monte Carlo
standard errors and per-location replicate counts; locations with fewer than
two finite replicates receive \code{NA} endpoints, never point intervals.
\code{type = "calibration"} (with \code{truth =} and optional
\code{levels =}) returns coverage/interval score by level with MCSE plus
ensemble CRPS and PIT summaries; sensitivity (non-predictive) bootstrap
products are labelled as such on calibration and coverage products, never
as predictive. Missing replicates are counted and warned; ensembles with
fewer than 40 finite replicates carry a small-ensemble warning/status
because quantile coverage and PIT are materially biased there.
Conditional simulation is delegated to \pkg{gstat}; the restricted unconditional
simulator is dense, two-dimensional and isotropic.

Decision products (Phase 3B) consume simulation/bootstrap replicates, a
posterior surface, or a Bayesian fit with \code{newdata}:
\code{type = "exceedance"} (declared \code{threshold}/\code{direction}),
\code{"ccdf"} (joint block/field-mean complementary CDF and expected area
fraction from per-replicate weighted means; \code{weights} declared or
equal-weight default labelled), \code{"expected_loss"}
(\code{threshold}/\code{direction}/\code{unit_cost}), \code{"management_zones"}
(declared \code{n_zones}; assignment stability from replicate resampling;
spatial coherence not enforced), and \code{"posterior_hdi"}
(\code{threshold}/\code{delta}/\code{rope}; posterior draws/marginals only).
Posterior probabilities and ensemble frequencies are labelled distinctly
(\code{probability_type}, \code{source}) and never merged; sensitivity
(non-predictive) bootstrap products are refused for decision use unless
\code{allow_sensitivity_decision = TRUE}. Missing replicates are counted and
joint statistics are NA for incomplete replicates.

\code{type = "conformal"} is labelled conformal only: the exchangeability
hypothesis (\code{exchangeability}) and marginal estimand (\code{estimand})
must be named, with \code{prediction} and either a GeoStatCV object
(CV-residual, approximate) or an explicitly independent \code{calibration}
set (split conformal, finite-sample marginal guarantee under the declared
exchangeability). Locally-weighted and normalised variants declare
\code{bandwidth}/coordinates and SEs. Coverage is marginal, never conditional
on location; spatial dependence/non-stationarity caveats travel in the
metadata. Unknown or inapplicable \code{...} arguments are errors.
}
\keyword{spatial}
