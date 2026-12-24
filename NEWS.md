# agriGeoStatFlow 1.3.0 - 2026-12-24

First public 1.3.0 release, consolidating Phases 1-4 (validation faithful to
the declared model, labelled uncertainty, calibration and anti-leakage
products, Bayesian/decision/conformal layers, and complete documentation).
No public API changes in Phase 4: 100 functions, 39 S7 classes, 139 exports.
README with self-contained executed examples, dense infographics and the
exported-function cheatsheet are included. No CRAN submission and no
tag/release are implied by this version entry.

## Breaking behaviour changes

- None in this phase. Documentation only: help pages, pkgdown reference
  index, citation files, reference notes and vignette executed/guarded
  examples. Numerical results are unchanged.

## Declared limitations (read before interpreting)

- Help examples: 122 of 139 exports have examples that execute
  unconditionally on small synthetic data; 9 more execute when their
  optional Suggests package is installed and otherwise print a declared
  SKIP; 6 (Bayesian engine fits and experimental disjunctive
  kriging) contain real calls that run only under
  `AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES=true` with the engine installed and
  otherwise print a declared SKIP; 2 are reference-only and are not
  executed in examples even under the opt-in (`gs_py_install()`, which
  installs a Python environment, and `gs_prior_predictive()`, whose brms
  adapter currently errors in the tested environment). No placeholder
  calls remain.
- Vignettes: 24 of 640 chunks execute at build (17 synthetic workflows plus
  7 pre-existing); the remaining reference chunks are declared skips, not
  computed results.
- Known limitation declared on the `gs_section()` page: NS sections error
  in this version; EW sections work.
- Calibration labels from earlier phases stand: predictive bootstrap about
  0.90 for nominal 0.95 (known-truth simulation); conformal marginal only
  under named exchangeability; INLA surfaces exclude observation noise;
  prior meaning is engine-specific (see the prior-translation table).

## Documentation

- One help page per export (139) plus topic/package pages, with usage
  signatures checked against `formals()` by script, See Also by module,
  per-export references to the verified bibliography, and argument/return
  descriptions reviewed per (verb, argument) against the source.
- `_pkgdown.yml` reference index covers 139/139 exports by module (site not
  built or published in this phase).
- `inst/CITATION` updated to 1.3.0; `CITATION.cff` at the package root
  (excluded from the source tarball); dated positioning notes in
  `inst/REFERENCE_NOTES.md`.
- Vignettes: executed synthetic workflow in each of the 17 vignettes;
  remaining reference chunks carry declared-skip justification (see the
  Phase 4 audit inventory outside the package).

# agriGeoStatFlow 1.3.0.9004 (development, Phase 3B: Bayesian layer, decision products, labelled conformal)

No public API changes: 100 functions, 39 S7 classes, 139 exports;
NAMESPACE and README unchanged. New behaviour enters only through
existing verbs, spec/`...` declarations, new values
(`type`/`component`), new columns and metadata. The minor version
moves to 1.3.0 because this is a new inferential/decision layer,
not a correction; the `.9001` suffix marks it as development.
Nothing is published; publication, tag/release, CRAN, CI, README,
cheatsheet and infographics remain separate gates.

## Breaking behaviour changes

- **Smoke fixes (9003/9004):** intercept-only brms GP no longer receives a class-`b` prior (no such parameters; brms rejected it), found by the real-engine smoke.
- **Smoke fix (9003):** spBayes posterior prediction no longer requires the response column in `newdata` (design matrix built from the response-deleted terms); found by the real-engine smoke on the PC.
- **Post-validation fixes (9002):** INLA marginals are now returned
  (`return.marginals.predictor = TRUE`), so the inla-spde posterior
  surface/HDI/decision path works; FAILED Bayesian diagnostics warn
  downstream in posterior prediction and decision products;
  `delta`/`rope` are refused for `exceedance` (use `posterior_hdi`);
  conformal block/local labels are checked against the CV scheme;
  sdmTMB without joint range+sigma errors by name; `rope_proportion`
  is added beside `rope_pct` (both proportions in [0, 1]);
  brms `draws` beyond stored draws errors by name.
- **Post-validation fix (9002):** `gs_table()` components
  `"decision"`/`"conformal"`/`"posterior_hdi"` now error when the
  stored uncertainty type does not match, instead of returning the
  stored table under a wrong label.

- **A declared prior an engine cannot honour is now an error.**
  `gs_bayes()` builds a per-engine prior translation table
  (`provenance$prior_translation`, also
  `gs_table(fit, "prior_translation")`): each component is
  `translated`, `approximate_translation` (declared scale reused
  in a different parametrisation, exact meaning stated),
  `engine_default`, or `ignored`. Explicitly declared components
  in the `ignored` state — e.g. any prior for `sptimer`, `range`
  for `spbayes`, `nugget` for `sdmTMB`, a lone `range`/`sigma`
  for the joint sdmTMB PC prior, a non-default range probability
  for brms/spBayes, a nugget prior for non-Gaussian families —
  abort with `agrigeostat_error_prior_ignored` before the engine
  is required, unless
  `prior_spec(..., options = list(allow_ignored_priors = TRUE))`
  is declared (then a named warning, recorded). Reference-preset
  components an engine ignores warn by name.
- **`reference = TRUE` warns on every fit.** It is a data-scaled
  empirical preset (range = span/3, sigma = sd(y),
  nugget = sd(y)/2, fixed = 2.5 * sd(y)); the data inform the
  prior and posterior statements are not prior-independent.
- **Bayesian input declarations are validated before engines.**
  Unknown `gs_bayes()` `...` arguments per engine, `mesh`/`time`
  declarations the engine cannot use, NA/non-finite responses
  (including INLA), binomial responses outside {0, 1}, invalid
  Poisson responses, unknown `prior_spec` options/range elements,
  and invalid sampler counts are errors. `gs_pp_check()`,
  `gs_prior_predictive()`, `gs_bayes_diagnostics()` and
  `gs_posterior_predict()` likewise refuse unknown `...`.
- **Posterior prediction columns changed.** Surfaces now carry
  `posterior_median`, `hdi_lower/hdi_upper/hdi_level`,
  `eti_lower/eti_upper`, MCSE/ESS columns, `interval_type =
  "posterior_hdi"`, a posterior `source`, and quantile columns
  named without spaces (`q2.5`, `q50`, `q97.5`). INLA quantiles
  at any declared `probs` are computed from the stored marginals
  (previously probs other than 0.025/0.5/0.975 returned silent
  NA columns with spaces in their names).
- **`gs_loo()` refuses comparisons across different data** and
  warns on Pareto-k > 0.7. `gs_uncertainty()` refuses unknown or
  inapplicable `...` per type (previously only a fixed list was
  checked).

## Declared limitations (read before interpreting)

- Prior meaning is engine-specific by construction: the same
  `prior_spec()` is a PC prior on practical range in INLA/sdmTMB,
  a lognormal on the GP length scale in brms (not the practical
  range), and inverse-gamma variance priors in spBayes. The
  translation table states each meaning; cross-engine posterior
  comparisons must read it. Fixed-effect priors are not scaled by
  covariate units in any engine.
- INLA posterior surfaces are latent/response-mean posteriors
  (`includes_observation_noise = FALSE`): intervals exclude
  observation noise and under-cover observed values with
  nugget/measurement error. Draws-based surfaces are posterior
  predictive. The estimand is stored and reported.
- HDI endpoint MCSE is a quantile-MCSE approximation at the
  empirical endpoint probabilities; ESS/MCSE from concatenated
  draws use a Geyer initial-positive-sequence estimator. INLA
  marginal summaries are deterministic (MCSE `NA`, labelled).
- Decision products inherit the replicate source: posterior
  probabilities (`posterior_probability`) and ensemble
  frequencies (`ensemble_frequency`) are different estimands and
  are never merged or averaged. Management zones cluster feature
  values, not geography (spatial coherence not enforced);
  assignment stability is a replicate-resampling frequency, not a
  posterior probability of membership. Joint products (ccdf,
  area fraction, field expected loss) are NA for replicates with
  any missing location, counted, never partial sums.
- Conformal coverage is marginal over the declared estimand
  under the named exchangeability hypothesis — never conditional
  on location. Spatial dependence and non-stationarity violate
  plain exchangeability; under a new area/regime shift realised
  coverage can collapse (measured in the known-truth
  simulations). CV-residual and locally-weighted variants are
  labelled approximate with no finite-sample guarantee. Conformal
  intervals are not posterior intervals.
- sdmTMB/spTimer posterior prediction and non-brms prior
  predictive remain declared gates (no validated
  draw-to-prediction adapter); they error with the reason instead
  of substituting another estimand. Optional engines remain in
  Suggests; the core gains no heavy Import.

## Bayesian layer

- `gs_posterior_predict(..., level, threshold, delta, rope)`
  returns HDI + equal-tailed intervals, P(value > threshold),
  probability of direction (pd) and ROPE mass against the
  declared threshold/delta (ROPE is never centred by default),
  with MCSE/ESS where draws exist. Draws/marginals are stored in
  the surface provenance for decision products. Prediction far
  outside the fitted domain warns with NN-distance counts.
- Diagnostics are mandatory where the engine samples and are
  computed at fit time (`provenance$diagnostics`, warned on
  failure): Stan engines report R-hat, ESS bulk/tail, divergent
  transitions, max treedepth and BFMI (NA R-hat/ESS counts as not
  converged); spBayes/spTimer report post-burn-in ESS with
  `single_chain_no_rhat` (burn-in excluded; unavailable draws are
  a named NA, never a pass); INLA reports DIC/WAIC/CPO failures
  as deterministic-approximation diagnostics.
- `gs_pp_check()` coverage is labelled in-sample posterior
  predictive coverage (not validation) with MCSE;
  `gs_loo()` is labelled pointwise PSIS-LOO (not spatial/block),
  checks identical response/observations/coordinates, reports
  Pareto-k counts and elpd differences with SEs.
- `prior_spec(options = list(sigma_prob = ))` declares
  P(sigma > sigma) for PC-prior engines. Missing optional engines
  error instructively (including the R-INLA repository for INLA,
  which is not on CRAN); no substitute engine is used silently.
  spBayes starting values no longer double as the prior scale.

## Decision products (`gs_uncertainty()` new types)

- `type = "exceedance"` (threshold/direction): per-location
  P(value > threshold) with MCSE and NA counts.
- `type = "ccdf"` (threshold/thresholds/weights): joint
  block/field-mean complementary CDF from per-replicate weighted
  means, plus expected area fraction with its interval; equal
  weights are a declared default, user area weights are
  normalised and recorded; a data-derived threshold grid is
  labelled as such.
- `type = "expected_loss"` (threshold/direction/unit_cost/
  weights): per-location expected deficit/excess loss, P(loss >
  0), loss q95, and the joint weighted field-mean loss summary.
- `type = "management_zones"` (n_zones/threshold/seed/n_boot/
  weights): zones ordered by mean value over standardised
  (mean, exceedance-or-SD) features, with per-location assignment
  stability from replicate resampling and a zone summary.
- `type = "posterior_hdi"` (threshold/delta/rope/probs):
  posterior HDI/pd/ROPE table; ensemble replicates are refused
  here so a frequency interval is never relabelled posterior.
- Inputs: simulation/bootstrap replicates, a posterior surface,
  or a Bayesian fit with `newdata`. Sensitivity (non-predictive)
  bootstrap products are refused for decision use unless
  `allow_sensitivity_decision = TRUE` is declared. Missing
  replicates and small ensembles (< 40) are counted/warned.

## Labelled conformal (`gs_uncertainty(type = "conformal")`)

- Requires the exchangeability hypothesis
  (`iid_exchangeable_declared`, `block_exchangeable_declared`, or
  `locally_exchangeable_declared`) and the marginal estimand
  (`marginal_new_location_same_design` or `marginal_new_block`)
  to be named; conditional coverage cannot be declared.
- Split conformal from an explicitly independent calibration set
  (finite-sample quantile correction; unbounded intervals when
  the level exceeds the calibration range, warned and counted),
  CV-residual conformal from a GeoStatCV object (approximate),
  and locally-weighted conformal with declared bandwidth and
  coordinates (approximate). Normalised (locally-adaptive)
  scores require SEs on both sides. Guarantee, caveats and
  calibration counts travel in the product metadata.

## Communication integration

- `gs_table()` gains `prior_translation`/`bayes_diagnostics`
  components for Bayesian fits, `posterior` for posterior
  surfaces, and `decision`/`conformal`/`posterior_hdi` for
  uncertainty products (wrong component for the stored type
  errors). Interpretation rows for the new products carry source,
  probability/interval type, MCSE and counts, and refuse
  relabelling thresholds/levels.
- `gs_plot()` draws exceedance, ccdf, expected loss, zones/
  stability, posterior HDI and conformal intervals with source
  and guarantee in the subtitle; `gs_report()` records prior
  translation, diagnostics status, decision/conformal metadata
  and the corresponding limitations. `gs_capabilities()` lists
  the new native modules.

# agriGeoStatFlow 1.2.0.9003 (development, Phase 3A final validation)

Test-only fix: the C6e estimand test now restores the CRS after
shifting geometry (sf arithmetic drops it), which failed under
R CMD check. No package code, API, NAMESPACE or README change.

# agriGeoStatFlow 1.2.0.9002 (development, Phase 3A post blind-verification corrections)

No public API changes: 100 functions, 39 S7 classes, 139 exports;
NAMESPACE and README unchanged. This build corrects the material
contestations proven by the blind verification of 1.2.0.9001
(M1-M5, C1-C6, compare/auto direction). Statements in the
1.2.0.9001 section below that conflict with this section are only
true from this build on. Phase 3B is not in this build; nothing
is published.

## Corrections

- **Envelope alignment (M1).** Calculated variogram envelopes are
  aligned by lag bin, never by row position. An empirical bin
  populated in fewer than 10 replicates stays as an `NA` row at
  its own `dist` with status
  `insufficient_replicates_bin_empty_or_sparse` and a warning,
  instead of vanishing and shifting the remaining quantiles onto
  neighbouring lags. Rows gain `bin`, `n_empty_bin`,
  `n_replicate_failures`, `mcse_status` and `status`;
  `envelope_meta$n_failed` counts replicates that errored (per-bin
  empty counts are separate), with `n_bins_insufficient` recorded.
  A constant bin reports MCSE 0 labelled `constant_bin_mcse_zero`.
- **Preprocess contract (M2).** `preprocess(train, test)` outputs
  are validated on every call with named errors: data.frame,
  exact row counts (a 1-row output is no longer recycled across a
  fold), row order (injected `.agri_row_id` column and rownames
  checked when retained; a shuffled test frame is refused),
  finite numeric/factor predictors, unchanged training response
  (response transformation inside preprocess is refused: no
  declared inverse exists), and no response column introduced
  into the test output.
- **Leakage guard strengthened, status honest (M3).**
  Response-derived predictors are refused at
  Pearson/Spearman/transformed-response correlation > 0.999 --
  covering monotone copies (`log(z)`, `rank(z)`) and lightly
  noised copies that the old Pearson > 0.9999 rule passed -- and
  warned/recorded above 0.99. Coordinate predictors are refused
  by name, exact value, correlation/monotone transform of a
  coordinate (`x/1000`, `x + 5000`, `rank(x)`, noised `x`), or
  exact linear combination of coordinates (rotations, linear
  R2 > 0.9999), unless `allow_coordinate_predictors = TRUE`.
  The guard status is
  `no_copy_detected_by_declared_checks`, never an absolute
  "passed": a sufficiently noised or non-monotone derivation
  cannot be detected from the training frame alone, and that
  limitation is recorded in the guard, here, and in the Rd.
- **Transductive preprocess declared + probed (M4).**
  `preprocess` receives the test predictors, so transductive use
  of the test distribution cannot be prevented. It is now
  declared in the guard/Rd/NEWS, and a batch-dependence probe
  (transform a probe batch vs its first row alone) is recorded
  in `leakage_guard$preprocess_batch_probe` with a warning when
  batch dependence is detected. The CV estimand is inductive
  only if the function uses training-fold statistics exclusively.
- **AOA in model space (M5).** With a declared `preprocess`,
  `gs_aoa()`/`gs_predict()` compute DI/AOA in the preprocessed
  predictor space (provenance `preprocess_applied`, `space`),
  not the raw space. Preprocess + `stars` newdata is an explicit
  error in `gs_aoa()` and a warned, recorded non-computation on
  the auto route -- never a raw-space substitute.
- **`mcse_crps`/`crps_complete` fixed (C1).** A tibble column
  masking bug made `mcse_crps` always `NA` in CV metrics and
  `crps_complete` copy the headline; both are now computed from
  the per-row scores.
- **NNDM status conditioned on matching quality (C2).** Relaxed
  folds are counted and identified (`relaxed_fold_ids`,
  `assigned_nn` stored). When folds were relaxed or the relative
  Wasserstein-1 discrepancy exceeds the declared 0.25 threshold
  (of the target mean), validation warns and `estimand_status`
  becomes `distance_matching_poor` /
  `distance_matching_relaxed_folds_present` /
  `distance_matching_poor_and_relaxed_folds` instead of claiming
  `distance_matched_nndm`; realised vs target means are in
  `estimand_matching_quality`.
- **Ignored declarations are errors (C3).** With `nndm` declared:
  block `size`, `buffer`, k-means `scale`, `reps > 1` for
  mode `"nndm"`, `spcv_buffer(radius = , nndm = )`, and k declared
  twice with different values are named errors at declaration.
  k above the number of unique locations errors instead of being
  silently capped; `n_candidates` is honoured as declared. The
  carrier method name itself has no effect under `nndm` and that
  is declared in the diagnostics (`carrier_method_effect`).
- **kNNDM `min_train` filters candidates (C4).** Candidates are
  filtered by feasibility (every fold leaves >= `min_train`
  training locations) before ranking by matching score, with
  additional balanced draws (recorded) when the declared pool
  has no feasible candidate but a balanced partition is
  feasible. Previously the best-scoring candidate was picked
  first and the call errored even with feasible candidates in
  the pool. Diagnostics record `n_candidates_feasible` and
  `reps_distinct` (repetitions beyond the feasible pool warn).
- **Wasserstein-1 weighting declared (C5).** Fold
  construction/diagnostics weight unique locations per
  repetition; CV metadata weights held-out rows (duplicates and
  reps counted per row). Both are stored and labelled:
  `nn_wasserstein1` + `nn_wasserstein1_weighting`, and
  `nn_wasserstein1_unique_location`; `nn_distances` rows carry a
  `weighting` column.
- **Counting/labelling (C6).** `se <= 0` is unusable in the
  calibration table exactly as in CRPS/PIT (counts agree).
  Missing ensemble replicates are counted
  (`n_missing_replicates`, `n_rows_missing_replicates`, table
  status) and warned in `gs_uncertainty()`; ensembles with
  < 40 finite replicates carry a small-ensemble status/warning
  (quantile coverage/PIT are materially biased there). The
  sensitivity (non-predictive) label now travels on
  `type = "coverage"` products as well as calibration.
  `gs_validate(estimand = )` warns and labels declared
  extrapolation without distance matching, and declared
  interpolation whose geometry is extrapolation-like; LOO cannot
  be relabelled `held_out_blocks`. Calibration MCSE basis is
  declared with row/location/rep counts: row MCSE ignores fold,
  location, repetition and duplicate correlation and is
  optimistic when reps/duplicates repeat locations.
- **Compare/auto/rank direction (point 4).**
  `coverage_50/80/90` (target = nominal) and
  `interval_score_95` (lower is better) now have declared
  direction/target in ranking, criterion-row recomputation and
  paired difference-vs-best (previously coverage ranking crowned
  the most under-covered model and interval-score differences
  were `NA`). `gs_rank_models()` scores every criterion on the
  same direction/target scale as `gs_compare()` (`me` as
  `abs(me)`, coverage as distance to nominal, higher-is-better
  negated; score columns recorded), so `gs_auto()` no longer
  inverts winners for negative `me` or low coverage.
  `gs_auto(criterion = )` is validated before any candidate is
  fitted, and auto metrics gain `mae`, `mcse_crps`,
  `coverage_50/80/90`, `pit_mean/sd/ks` (PIT criteria rank by
  distance to the uniform values). Ranking by a criterion with
  no declared direction in `gs_compare(rank = TRUE)` is an
  error, not an ascending sort. Criterion uncertainty treats
  absent/`NA`/`se <= 0` uniformly as
  `missing_or_unusable_se_counted` with `NA` uncertainty --
  no fabricated coverage from degenerate SEs.

## Declared limitations (unchanged or newly explicit)

- Leakage/transduction: see M3/M4 above. The guard is a declared
  set of checks, not a proof; preprocess row order is
  unverifiable if the function drops both the injected row-id
  column and rownames.
- NNDM/kNNDM matching quality is bounded by the sample geometry;
  poor/relaxed matching is now warned and labelled, not fixed by
  construction. kNNDM remains a candidate search, not CAST's
  exact search. AOA with data-fitted preprocess uses the full
  training data for the transform, so its CV DI threshold is
  approximate.
- Calibration MCSE, plug-in scores, pointwise envelopes and
  selection-bias declarations from 1.2.0.9001 stand.

# agriGeoStatFlow 1.2.0.9001 (development, Phase 3A: validation and calibration)

No public API changes: 100 functions, 39 S7 classes, 139 exports.
New behaviour enters only through existing verbs, spec/`...`
declarations, new values (`type`/`component`/`estimator`), new
columns and metadata. Phase 3B (Bayesian layer, decision products,
conformal) is not in this build.

## Breaking behaviour changes

- **Geo-ML leakage guards are errors, not warnings.** A predictor
  that is a copy/affine transform of the response (|r| > 0.9999), a
  duplicated predictor column, and coordinate predictors (by name or
  by value) are refused in `gs_ml()`. Coordinates are accepted only
  with the explicit declaration
  `ml_ranger(..., allow_coordinate_predictors = TRUE)`, recorded
  with a warning that validation then estimates interpolation
  geometry only.
- **AOA is the declared default on ML/residual-kriging
  prediction.** `gs_predict()` computes CAST DI/AOA columns when
  CAST is available; when it is not, it warns and records
  `not_computed_CAST_unavailable` on the product instead of silently
  omitting AOA. `aoa = "required"` errors without CAST;
  `aoa = "skip_declared"` requires `aoa_skip_reason =`. Unknown
  ML-prediction `...` arguments (previously ignored) are errors.
- **In-sample residual kriging requires explicit opt-in.**
  `gs_residual_kriging(crossfit = FALSE)` now errors unless
  `allow_insample_residuals = TRUE` is declared via `...`
  (previously it only warned).
- **Unknown `...` arguments error** in `gs_ml()`, `gs_ml_tune()` and
  `gs_uncertainty()` (previously silently ignored). Preprocessing
  is declared as `ml_ranger(..., preprocess = function(train, test))`
  and refit inside every fold; it cannot be smuggled as a
  pre-transformed input.
- **`gs_compare()` ranking respects the criterion direction/target**
  (`me` optimal at 0, `rms_std` at 1, `coverage_95` at 0.95,
  higher-is-better criteria descending) instead of always sorting
  ascending.

## Declared limitations (read before interpreting)

- Calibration MCSE for coverage is the binomial SE over held-out
  rows/locations; it ignores fold and spatial correlation and is
  labelled as such. PIT KS is descriptive (no iid p-value).
  Gaussian CRPS/interval score/PIT are plug-in scores conditional
  on the fitted covariance (parameter uncertainty excluded unless
  the replicates come from the predictive bootstrap); ensemble CRPS
  is the plug-in form (finite-replicate bias declared, not
  corrected).
- NNDM/kNNDM matching is only as good as the declared prediction
  support; the realised vs target distance distributions and their
  Wasserstein-1 discrepancy are stored. kNNDM here optimises the
  matching over candidate clusterings/blocks/random assignments
  (count and seed recorded), it is not CAST's exact search.
- Criterion-uncertainty intervals fix the best candidate at the
  observed best and do not remove selection bias; with fewer than
  three folds, missing predictions, or a criterion that cannot be
  recomputed from stored rows, uncertainty is NA with a named
  status.
- Variogram envelopes are pointwise, not simultaneous. The
  bootstrap-of-locations envelope ignores spatial dependence
  (widths optimistic) and measures estimator variability only; the
  parametric envelope assumes the fitted Gaussian covariance.
  Envelopes are isotropic-2D only and are not recomputed inside CV
  folds. The median estimator uses the Gaussian consistency factor
  and is less efficient than Matheron under Gaussianity.
- AOA controls predictor-space extrapolation only; it does not
  validate geographic extrapolation, and its threshold inherits the
  declared spatial CV geometry.

## Probabilistic calibration

- CV/withheld predictions carry per-row `pit`, `crps`,
  `interval_score_95` and `nn_dist`; metrics add `coverage_50/80/90`,
  `crps`, `mcse_crps`, `interval_score_95`, `pit_mean/sd/ks` under
  the same headline-NA rule (any missing prediction, or any row
  without usable SE, makes probabilistic metrics NA; without SE they
  are never invented from point predictions).
  `metadata$calibration` stores coverage/interval score/width by
  declared level (`gs_cv(..., levels = )`) with MCSE and counts,
  labelled by source. `gs_table(component = "calibration")`,
  calibration plots with MCSE bars and `gs_plot(type = "pit")`
  read the stored objects.
- `gs_uncertainty(type = "calibration", truth = , levels = )` over
  simulation/bootstrap replicates returns coverage/interval score
  by level with MCSE plus ensemble CRPS/PIT summaries;
  `type = "coverage"` gains the same CRPS/PIT columns.
  Sensitivity (non-predictive) bootstrap calibration is labelled
  `*_sensitivity_not_predictive`, never predictive.

## Declared estimand and NNDM/kNNDM

- Every CV/ML validation stores `estimand_type`
  (interpolation / held_out_blocks / extrapolation_new_area),
  `estimand_status`, the estimand text and train-test NN distance
  distribution (`metadata$nn_distances`,
  `gs_table(component = "nn_distances")`). Declare
  `estimand =` in `spcv_*()`/`gs_cv()`; declaring extrapolation
  without distance matching warns and is recorded.
- `spcv_blocks/kmeans/buffer(..., nndm = list(mode = "knndm" |
  "nndm", k = , prediction_xy = , min_train = , seed via spec))`
  constructs folds whose train-test NN distance distribution
  matches the prediction-to-sample distribution of the declared
  support (duplicated coordinates share folds; diagnostics with
  Wasserstein-1 discrepancy stored). Works for classical CV,
  Geo-ML and residual kriging through the same spec.

## Geo-ML anti-leakage and AOA

- Leakage guard record in fit provenance (response-copy check,
  coordinate/duplicate predictors, duplicated locations kept
  together in folds, preprocessing refit inside folds, tuning
  selection declared non-external). `gs_ml_tune()` carries paired
  fold-bootstrap criterion uncertainty and states the nested-CV
  requirement. Cross-fitted residuals verify the stored spatial
  resampling and finite OOF coverage of every row.
- `gs_aoa()` provenance records threshold source (user vs CAST CV
  threshold) and outside-AOA counts; surface interpretation gains
  an `aoa_fraction_inside` row.

## Robust variogram and calculated envelope

- `gs_variogram(estimator = "cressie_hawkins" | "median")` (robust;
  `"cressie"` kept as alias) and
  `gs_spec(..., variogram_estimator = )` behind the spec; robust +
  declustering is an explicit error, not a silent substitution.
  Locations/response are stored in empirical settings.
- `gs_fit_variogram(..., envelope = TRUE | list(nsim, level, seed,
  method = "parametric" | "bootstrap_locations"))` (or
  `gs_spec(..., variogram_envelope = )`) calculates the pointwise
  envelope for exactly the declared estimator and stores it in
  `diagnostics$envelope` (dist/lower/median/upper, endpoint MCSE,
  replicate/failure counts) with `diagnostics$envelope_meta`;
  `gs_plot()` labels the ribbon by method/level/estimator/nsim and
  `gs_table(component = "envelope")` returns it. This closes the
  Phase 2 limitation that envelopes were only drawn when supplied.

## Criterion uncertainty in compare/auto

- `gs_compare()` (declared `criterion`, `level`, `n_boot`, `seed`),
  `gs_auto()` and `gs_ml_tune()` store fold-cluster bootstrap
  criterion SE/interval, paired difference vs the observed best
  with interval, fold counts and a named status; interpretation
  readings and comparison plots use the stored intervals only when
  they refer to the interpreted criterion. This closes the Phase 2
  limitation that rankings carried no criterion uncertainty.
  `gs_auto()` metrics gain `crps`/`coverage_95`/
  `interval_score_95` and per-candidate CV predictions in metadata.

# agriGeoStatFlow 1.1.0.9003 (development, Phase 2 re-verification residual)

No public API changes: 100 functions, 39 S7 classes, 139 exports.
This build closes the single residual contestation of the blind
re-verification of 1.1.0.9002 (stored interval width); the
corresponding 1.1.0.9002 statement below is only true from this
build on.

- **A stored `interval_width`/`width` column carries the width
  domain however it is selected.** Negative stored widths are now
  errors in `gs_plot()` via `type = "interval_width"`, the exact
  column name, and `variable =` alike (previously a stored column
  was classified as a generic value and plotted), matching the
  computed-width (`lower > upper`) path and the documented
  contract. In surface interpretation the stored width gets its
  own descriptive row: invalid values carry the counted status
  `invalid_interval_width_values_counted` and are excluded from
  its quantiles, never treated as missing.
- **Invalid SE is counted in the descriptive surface row for
  every SE alias** (`se`, `sd`, `posterior_sd`, `standard_error`,
  `stderr`): the row carries `invalid_se_values_counted`, states
  the count in its reading, and excludes invalid values from its
  quantiles, with or without a declared threshold (not only in
  the Gaussian plug-in row).

# agriGeoStatFlow 1.1.0.9002 (development, Phase 2 post-verification fixes)

No public API changes: 100 functions, 39 S7 classes, 139 exports.
This build fixes the material contestations of the blind
verification of 1.1.0.9001; the corresponding 1.1.0.9001 statements
below are only true from this build on.

## Breaking behaviour changes

- **A stored interval/coverage level is never relabelled.**
  `gs_plot()`/`gs_table(component = "interpretation")` with a
  `level` differing from a stored interval or coverage summary is
  now an error (omit `level`, or recompute from replicates, which
  may still be re-summarized at any requested level). The declared
  `rule` states the level the rows actually carry, or "not
  applicable" where rows have none; `level` is rejected for
  classes that store no interval level.
- **Unsupported `type` errors by stored class everywhere.** A
  coverage summary can no longer be drawn as interval/SD/mean/
  probability; `type = "mean"/"median"/"sd"` draw that summary
  (never a substituted interval); `type = "map"` without stored
  coordinates errors; variogram `type = "empirical"/"fitted"` and
  uncertainty `type = "se"` (use `"sd"`) are removed. Declared
  options that do not apply to the requested view
  (`threshold`/`direction`/`level`/`variable`/`envelope`) error
  instead of being silently ignored.
- **Domain-invalid values are not missing values.** Stored
  probabilities outside [0, 1], negative SE/SD, negative interval
  width (`lower > upper`), negative pair counts/semivariances and
  invalid criterion values are errors in plots and distinct
  counted statuses in interpretation tables, never censored to
  the missing-value grey. `Inf`/`-Inf` are counted as missing and
  never enter spatial quantiles.
- **Comparison `delta` column is the user-declared delta.** The
  distance to the best candidate is named as such in the reading.
  `me`/`bias` are optimal at 0 and `rms_std` at 1 (scored as
  `abs(log(rms_std))`), never "lower is better"; unknown criteria
  require `criterion_direction = "lower"/"higher"` via `...`.
  A declared `threshold` is used in the reading.
- **`digits`/`max_rows` must be whole numbers**; fractional or
  non-finite values error instead of truncating silently.
  Declared-rule options (`threshold`/`delta`/`level`/`criterion`)
  error for non-interpretation table components.

## Honest NA accounting and minors

- NA wording matches the panel: "shown as x / grey" only where an
  x/grey marker is drawn (maps, comparison, missing-`np` lags);
  CV/calibration/simulation/variogram NA are counted and declared
  not plotted/excluded. Missing `np` lags keep an x marker at the
  stored gamma; envelope NA rows and placeable CV rows without a
  usable SE are counted separately.
- Endpoint MCSE survives a missing other endpoint; a user
  `threshold` is honoured for coverage interpretation; bootstrap
  failed-refit counts appear in markdown/html/csv/flextable
  interpretation output, not only in attributes.
- `gs_report()` no longer denies a defined interpretation that
  failed for a declared-rule reason (e.g. ambiguous criterion): it
  states the failure and how to declare the rule.
- A fitted variogram curve that cannot be drawn (family outside
  Nug/Sph/Exp/Gau/Lin, e.g. `Cir`, without a backend fit) warns
  and is declared in the subtitle instead of being omitted
  silently. Interval readings distinguish touching from crossing
  the threshold, and `delta = 0` point equivalence is recognised.
- `type = NULL` on surfaces whose stored type is not a plot type
  (`posterior_predictive`, `aoa`) resolves an unambiguous stored
  column again; `variable = "x"/"y"` errors (coordinates are not
  variables). Subtitle/caption wrapping follows the declared
  figure width.

# agriGeoStatFlow 1.1.0.9001 (development, Phase 2: tables/figures/report)

No public API changes: 100 functions, 39 S7 classes, 139 exports.
New behaviour enters only through `gs_plot()`/`gs_table()`/
`gs_report()` and new values of `type`/`component`/`...`.

## Breaking behaviour changes

- **The plotted variable is never chosen by column order.**
  `gs_plot()` on a surface requires an explicit `type`
  (`"prediction"`, `"se"`, `"probability"`, `"lower"`, `"upper"`,
  `"interval_width"`, an exact column name) or `variable =` whenever
  the stored columns are ambiguous; ambiguous threshold-probability
  columns require `threshold =` (and `direction =` if needed).
  Unsupported `type`/`component` values and unknown `...` arguments
  are errors everywhere (previously some were silently ignored).
- **`gs_table(digits = 0)` is now an error**; `digits` is displayed
  significant digits (>= 1) in every presentation format, flextable
  included (previously flextable read it as decimal places).

## Communication draws uncertainty, labelled by source and level

- Maps: prediction, SE (scale from 0, labelled conditional on the
  fitted covariance), threshold probability (fixed [0, 1] scale),
  interval bounds/width; CRS, units, support and source in
  subtitle/caption; missing cells shown as x/grey and counted.
  Colourblind-safe cividis (viridis on request) with shape/linetype
  redundancy; difference scales diverge around 0.
- Variograms: empirical points sized by pair count and shaped by
  direction, fitted curve, stored/passed envelope ribbon when
  available (its absence is stated), fit status/SSErr/total sill.
- CV: observed-vs-predicted with stored-SE interval bars and common
  equal limits, residuals with SE bars, standardized residuals with
  level bands, and `type = "calibration"` (nominal vs empirical
  coverage). Uncertainty/bootstrap/simulation: interval ribbon,
  SD, threshold probability and coverage, with MCSE, replicate and
  failed-refit counts; sensitivity bootstraps stay labelled as not
  predictive.
- `gs_table(component = "interpretation")`: declared-rule table
  (estimate, interval/probability, user-declared `threshold`/
  `delta`, MCSE, n/n_missing, source, status, descriptive
  non-causal reading) for uncertainty, bootstrap, simulation, CV,
  compare/auto, variogram (fit), surface and fit objects.
  Quantities the object does not store stay NA.
- No silent truncation: presentation formats show all rows unless
  `max_rows` is declared, and then declare shown/omitted counts
  (footnote/comment/`truncation` attribute). New `format = "csv"`.
  Markdown escapes pipes, newlines and angle brackets; tiny/huge
  numbers use scientific notation.
- `gs_report()` is filled from the stored object (metadata,
  uncertainty source/level, missing counts, primary and
  interpretation tables truncated only at the declared
  `max_rows = 50` with counts, limitations, provenance, detectable
  `<!-- TODO -->` markers) and never invents a figure.
- Vignettes v11/v15 gained executed sections on small synthetic
  objects verifying this contract at build time; the remaining
  chunks stay `eval = FALSE` with the reason stated in the text.

# agriGeoStatFlow 1.0.2.9002 (development, Phase 1 post-verification fixes)

No public API changes: 100 functions, 39 S7 classes, 139 exports. This
development build fixes the two material contestations of the blind
verification of 1.0.2.9001; the corresponding 1.0.2.9001 statements below
are only true from this build on.

## Breaking behaviour changes

- **Nested univariate variograms work as declared.** `vgm_spec()` with
  several `models` (e.g. `vgm_spec(c("Sph", "Exp"))`) now builds one
  composite `variogramModel` by chaining `gstat::vgm(add.to = )`, so
  automatic, parameter-declared and `fit = FALSE` nested structures are
  fitted/held and predict as declared, including in cross-validation.
  Previously every nested specification failed with a cryptic backend
  error (`model should be of class variogramModel`). When no `range` is
  declared, nested component starting ranges are spread geometrically so
  the components are identifiable; declared values are used exactly.
  A fit converging to an invalid model (negative psill/range, which
  previously surfaced only as a cryptic prediction-time backend error) is
  rejected and retried from alternative starting values, with the retries
  recorded in the fit diagnostics. `models = "Nug"` is now an explicit package error (declare the nugget
  with the `nugget` argument), and a nested spec supplied as a
  spatiotemporal covariance component is refused explicitly instead of
  silently using only its first component.
- **Duplicated locations are averaged for prediction.** With two or more
  duplicated locations the kriging system is singular and previously
  every prediction was `NA` (counted, but contrary to the warning text).
  Replicates at each location are now averaged (mean response and UK
  covariates; mean indicator for indicator kriging) for the prediction
  engine of ok/sk/uk/block/idw, cokriging, indicator and probability
  kriging, conditional simulation and the ellipse/sector custom path, so
  prediction at a duplicated location targets the location mean and
  predictions elsewhere are finite. Replicate counts and the aggregation
  are recorded in `provenance$duplicates` (cokriging: also in the
  cross-variogram settings). The stored data, the empirical variogram
  (zero-distance pairs still inform the nugget) and CV folds keep every
  row; duplicated coordinates still share a fold. Declared `meas_error`
  keeps its filtered prediction using each replicate separately.
  Disjunctive kriging refuses duplicated locations explicitly (aggregate
  replicates first); space-time and 3D duplicates were already refused.
- **Smaller honesty fixes.** CV `predictions` carry `row_id` and
  coordinates `x`/`y` for every held-out row; bootstrap replicates that
  return non-finite predictions without an error are now listed in
  `metadata$failures` (the ">20% failed" error never shows an empty
  "First failures:" list); `gs_lmc()` warns and records
  `diagnostics$range_instability` when the fitted common range sits at
  the upper end of the profiled empirical distances or direct sills are
  far above the empirical variogram.

# agriGeoStatFlow 1.0.2.9001 (development, Phase 1: blocking corrections)

No public API changes: 100 functions, 39 S7 classes, 139 exports. The
changes below alter numerical results and error behaviour where the
1.0.1 behaviour was silently wrong; they are listed first, as breaking
behaviour changes.

## Breaking behaviour changes

- **Cross-validation evaluates the declared model.** `gs_cv()` (spatial
  schemes and leave-one-location-out) and the `gs_auto()` ranking now
  refit the declared specification inside each training fold: variogram
  family, kappa, anisotropy, neighborhood and method options come from
  the spec, and variogram parameters (including automatic family and
  anisotropy selection) are re-estimated without the held-out data.
  Previously every spatial fold silently refitted an automatic
  variogram, so different declared models produced identical CV scores.
  Duplicated coordinates share a fold, folds are paired across compared
  models under a common seed, the seed declared in `spcv_*()` is
  honoured, and `metadata$estimand` states the refit protocol.
- **CV/validation metrics no longer hide missing predictions.** When any
  held-out prediction is missing, headline metrics (`me`, `rmse`,
  `mae`, `rms_std`, `coverage_95`) are `NA` with `n`, `n_used` and
  `n_missing_prediction` reported; complete-case values remain in
  `*_complete` columns for diagnosis only. Unknown metric names are an
  error. `gs_rank_models()` scores `rms_std` as `abs(log(rms_std))`
  (target 1), so overconfident models no longer win on calibration.
- **`gs_bootstrap()` is now a predictive distribution.** Each replicate
  refits the variogram under the declared scheme and draws one
  conditional simulation given the observed response, combining
  parameter and conditional spatial uncertainty. Previously it returned
  the distribution of the refitted predictor, whose nominal 95%
  intervals covered 0.17-0.89 in known-truth simulation. Block/IDW
  products are explicitly labelled sensitivity distributions
  (`metadata$predictive = FALSE`) and warn when summarized as intervals.
  Refit failures are counted, warned about and recorded; >20% failure
  is an error. `gs_uncertainty()` reports Monte Carlo SEs
  (`mcse_mean/lower/upper`, `mcse_coverage`), per-location replicate
  counts, and NA endpoints (never point intervals) below two
  replicates; `type = "se"` on simulation/bootstrap objects is an
  error instead of a silent interval.
- **Universal kriging uses a residual variogram.** The empirical
  variogram is computed on trend residuals with one GLS trend
  re-estimation, never on the raw response. Supplying `covariates`
  with a non-UK method is now an error instead of a silent no-op.
- **LMC and probability kriging estimate their range.** The common
  range is fitted by profiling (PSD sill fits at candidate common
  ranges, scores in diagnostics) instead of being held at a geometry-derived value.
  Nested multi-structure LMCs are an explicit error instead of silently
  using the first family; nested univariate variograms in `vgm_spec()`
  are fitted as declared, and Matern/Stein `kappa` is estimated when
  not supplied (held fixed, and recorded, when supplied).
- **Degenerate inputs fail explicitly.** Constant/non-finite responses,
  too few observations, invalid lags/directions/tolerances/kappa,
  `min_n` above the sample size, missing CRS on either side of a
  prediction, and unknown `...` arguments are errors with package
  condition classes. Duplicated locations, singular variogram fits,
  missing predictions and far extrapolation warn with counts/status.
  Anisotropy `rotation` is documented and normalized as the azimuth of
  the major axis, clockwise from north (the gstat convention); it is
  held fixed, never estimated, and that is recorded.
- **Back-transformations enforce their domain.** Box-Cox/arcsine/log
  inverses outside their domain return `NA` with a counted warning,
  never 0, `Inf` or a wrapped value. NST `tails = "linear"` truly
  extrapolates linearly for every approximation; `tails = "none"`
  returns `NA` outside the observed range. Tails are never silently
  truncated to the observed extremes.
- **Orphan specs are wired or refused.** `meas_error` passed to
  `gs_spec()` produces filtered (latent-signal) prediction;
  `decluster` weights enter empirical-variogram estimation;
  ellipse/sector neighborhoods are honoured for point prediction on
  `sf` data; `chunk_size` really chunks `sf` prediction rows.
  Unsupported combinations (e.g. chunked `stars` grids, ellipse on a
  grid, measurement error for IDW/block) are explicit errors.
- **Tarball hygiene.** `inst/spec/`, `.github/`, `_pkgdown.yml` and
  internal process documents no longer leak into the built tarball
  (they remain in the source tree).
- Geo-ML tuning evaluates all candidates on identical paired folds;
  seeds in CV/bootstrap/simulation no longer leak into the user RNG.

# agriGeoStatFlow 1.0.1

## Patch release (audited-tutorial findings)

Fixes six behaviors reported by the audited tutorial study against 1.0.0. No
public API changes: 100 functions, 39 S7 classes, 139 exports.

- `gs_transform()` with `backtransform = "bias_corrected"` now applies the
  log-scale mean correction `exp(sigma2 / 2)` when the residual variance is
  supplied in the spec state (`spec@state <- list(sigma2 = <value>)`), and
  otherwise refuses with a scientific message instead of silently returning
  the naive back-transformation. Non-log-scale methods are refused explicitly.
- `gs_cv()` now refuses co-kriging, indicator, probability, disjunctive and
  other non-LOOCV methods with a scientific message directing to `gs_validate()`
  with a `gs_subset()` partition, instead of failing with an S7 property error.
  Ordinary, simple, universal, block and IDW cross-validation are unchanged.
- `gs_bayes(engine = "inla-spde", family = binomial())` now fits: `Ntrials` is
  sized from the observed and prediction rows instead of `nrow()` over the
  list returned by `INLA::inla.stack.data()`.
- `gs_bayes(engine = "brms")` now builds priors with `+` so the `brmsprior`
  class survives (previously `c()` silently stripped it), and forwards an
  optional `backend` argument (e.g. `backend = "cmdstanr"`) to `brms::brm()`.
- `gs_bayes(engine = "sdmTMB")` now normalizes a character `family` to the
  corresponding family object before calling `sdmTMB::sdmTMB()`.
- `gs_bayes_diagnostics()` now passes `posterior::rhat()` et al. as functions
  to `posterior::summarise_draws()` instead of relying on name resolution in
  the caller environment (which failed inside the package namespace).
- `gs_depth_standardise(method = "equal_area_spline")` now unwraps the
  per-profile sublists returned by current `mpspline2` releases before reading
  the 1 cm estimates.

# agriGeoStatFlow 1.0.0

## Consolidated Scientific Release

- Freezes the planned public scientific API at **100 functions**.
- Adds `gs_table()`, `gs_plot()`, and `gs_report()` as communication layers that do not refit models or alter authoritative numeric objects.
- Adds `gs_reproducibility_bundle()` with explicit raw-data opt-in, provenance JSON, session metadata, file-level SHA-256 hashes, and atomic finalization.
- Adds `gs_tour()` for six lightweight guided workflows using frozen synthetic teaching data and no heavy optional engine by default.
- Consolidates architecture, engine-contract, interoperability, sampling-inference, 3D-convention, benchmark, reproducibility, API-freeze, and Windows-validation documents.
- Adds a final integrated numerical-gate script spanning foundational equivalence, leakage safeguards, stochastic/Bayesian/ML contracts, communication no-change tests, and reproducibility-bundle integrity.
- Keeps Python optional and all previously gated experimental methods explicitly gated.

# agriGeoStatFlow 0.9.0

## Automation + Engine Registry + Python Interoperability

### Added

* `AutoSearchSpec` and `auto_search()` for explicit, bounded candidate spaces over transformations, variogram families, anisotropy, methods and engines.
* `GeoStatAuto` and `gs_auto()` for auditable candidate enumeration, pruning, fitting, common-resampling validation, failure ledgers and ranked portfolios.
* `gs_rank_models()` for deterministic weighted ranking and optional Pareto-front screening without discarding individual diagnostics.
* `geostat_engines()` for a unified registry of R and optional Python geostatistical engines and their capabilities.
* `gs_py_status()` and `gs_py_install()` for opt-in Python discovery/environment management through `reticulate`; Python is never imported at package load.
* Internal numeric round-trip and PyKrige ordinary-kriging adapters for local bridge validation. Public Python statistical fitting remains gated until adapter-specific equivalence tests pass.
* `gs_provenance()` for stable, JSON-serializable provenance with package/R/engine metadata, data signatures and SHA-256 digests without embedding raw spatial observations.

### Scientific safeguards

* Automated search is not described as Empirical Bayesian Kriging. It is a transparent candidate-search and validation workflow.
* Candidate pruning is retained in the output with an explicit reason. Candidate fitting failures do not abort the portfolio unless every candidate is unavailable.
* A common validation design and seed are reused across comparable candidates.
* Data-fitted transformations (`nst` and automatically fitted Box-Cox) are pruned during validated automated search in 0.9.0 until fold-local transformation fitting is fully available. This prevents transformation leakage.
* IDW duplicates created by irrelevant variogram/anisotropy combinations are pruned rather than counted as distinct evidence.
* Python remains optional: no `.onLoad()` import, no silent engine substitution, and no failure of R-native workflows on systems without Python.
* Engine availability is reported as data rather than raised as an error.
* Model ranking uses documented lower-is-better criteria, normalized weighted scores, and a deterministic candidate-id tie break.
* Provenance hashes metadata and a data signature; raw field observations are not copied into the provenance record.

### Validation

* Candidate enumeration, pruning, failure-ledger retention, ranking and tie breaking have deterministic tests.
* Search metrics are recomputed from stored candidate CV objects.
* Python bridge gates require coordinate/value round-trip error below `1e-10`; statistical adapter gates are separate and backend specific.
* Package loading without `reticulate` or Python remains a mandatory release gate.
* SHA-256 provenance is required to reproduce exactly for unchanged metadata.

# agriGeoStatFlow 0.8.0

* `gs_cv()` recognizes Geo-ML fits: `scheme = "stored"` returns the spatial validation performed by `gs_ml()`, new spatial schemes refit `ranger`, and residual kriging uses nested spatial refits without treating residual kriging variance as total hybrid uncertainty.

## Geo-Machine Learning + Residual Kriging

### Added

* `MLSpec` and `ml_ranger()` for reproducible quantile-random-forest specifications using the R-native `ranger` backend.
* `gs_ml()` for spatially validated regression mapping with fold-specific refitting and retained out-of-fold predictions.
* `gs_ml_tune()` for hyperparameter comparison under an explicit spatial resampling design. Tuning scores are labelled as tuning evidence, not external performance.
* `gs_residual_kriging()` for kriging of cross-fitted ML residuals. In-sample residual kriging requires explicit opt-in and emits a warning.
* `gs_aoa()` for Dissimilarity Index and Area of Applicability products through `CAST`, using the same spatial folds retained during model fitting.
* `GeoStatExplain` and `gs_explain()` for permutation importance, partial-dependence summaries, and first-order accumulated-local-effect summaries with an explicit spatial-confounding caution.
* `agri_ml_mapping`, a frozen synthetic fixture for yield and soil-carbon mapping with terrain, vegetation, salinity, moisture, and texture covariates.

### Scientific safeguards

* Hyperparameter tuning requires `SpatialCVSpec`; random CV is not silently substituted.
* The response cannot appear among predictors and missing response or predictor values are not silently imputed or removed.
* QRF conditional quantiles are reported as distributional ML products. They are not renamed as kriging standard errors.
* Residual kriging uses out-of-fold residuals by default so the residual spatial model is not trained on in-sample ML errors.
* Residual-kriging `se` represents uncertainty from the residual kriging component only. Version 0.8.0 does not claim that it includes uncertainty in the fitted ML mean function.
* Residual-kriging quantiles are blocked because adding a kriged residual to marginal QRF quantiles does not propagate the joint uncertainty correctly.
* AOA is tied to the predictor set, variable-importance weights, and the actual spatial validation folds used for model training.
* Permutation importance, PDP, and ALE are treated as model-explanation summaries, not causal effects and not corrections for spatial confounding.

### Validation

* Ranger fits and QRF predictions have direct-backend equality gates under a frozen seed and installed version.
* Spatial-fold metrics are recomputed from stored out-of-fold predictions.
* Cross-fitted residual identity and residual-kriging additivity are tested explicitly.
* CAST DI/AOA outputs are compared against direct `CAST::aoa()` calls with identical training data, weights, and folds.
* Prediction columns, quantile monotonicity, seed reproducibility, and explanation metadata are contract tested.

# agriGeoStatFlow 0.7.0

## Completed 0.7.0 release gates

* Added engine-aware Bayesian priors, mesh proposals, fitting, predictive workflows, diagnostics, and compatible PSIS-LOO.
* Corrected inherited provenance to record the installed package version dynamically.
* The spTimer adapter now builds `time.data` with `spT.time()`, orders rows by time then site, and validates a complete site-by-time panel before calling `spT.Gibbs()`.
* Backend-specific diagnostics remain semantically distinct; INLA quantities are not reported as MCMC R-hat/ESS.
* Common sdmTMB posterior spatial prediction remains gated pending local draw-adapter validation.


## Bayesian Model-Based Geostatistics

### Added

* `PriorSpec` and `prior_spec()` for engine-neutral spatial range, process-scale, nugget, fixed-effect and family prior intent.
* `MeshSpec` and `mesh_auto()` for reproducible SPDE mesh proposals with conservative, balanced and fast strategies.
* `gs_bayes()` with R-first adapters for INLA-SPDE, brms GP/HSGP, spBayes, spTimer, and sdmTMB plus tmbstan.
* `gs_prior_predictive()` for prior-only predictive simulation on the validated brms route.
* `gs_posterior_predict()` for common posterior summaries when the installed backend exposes a validated prediction adapter.
* `gs_pp_check()` and `gs_bayes_diagnostics()` for posterior predictive and convergence diagnostics without suppressing engine warnings.
* `gs_loo()` for PSIS-LOO comparison of compatible brms models. INLA WAIC/CPO are retained as INLA diagnostics and are not renamed as LOO.
* `agri_mbg_binary`, a frozen synthetic fixture for soil-borne disease, soil organic carbon, and canopy-temperature examples.

### Scientific safeguards

* Bayesian fitting in 0.7.0 is restricted to projected 2D point geometry under the common adapter contract. Classical 3D and x-y-time routes remain separate.
* Prior intent is preserved even when the engine parameterization differs. Cross-engine numerical equality is not asserted.
* Binary routes require explicit 0/1 outcomes; missing response, covariate, or coordinate values are not silently removed.
* `mesh_auto()` records the proposal and defers backend mesh construction until fitting.
* R-hat and ESS thresholds apply only to MCMC engines. They are not fabricated for deterministic INLA integration.
* The sdmTMB NUTS route preserves its raw `stanfit`, while common posterior spatial prediction is blocked until the installed-version adapter passes the local 0.7.0 numerical gate.
* Prior predictive simulation is not approximated for engines whose prior-only predictive workflow has not been independently validated under this release contract.

### Infrastructure

* Historical hard-coded package-version strings in descendant provenance were replaced with runtime version capture through `.gs_package_version()`. Frozen 0.1.0 through 0.6.0 artifacts were not modified.

# agriGeoStatFlow 0.6.0

## Spatial Resampling + Simulation + Uncertainty

### Added

* `SpatialCVSpec` with `spcv_blocks()`, `spcv_kmeans()`, `spcv_buffer()` and `spcv_ltlo()` for spatially structured validation plans.
* `gs_cv()` execution of spatial CV specifications with fold-specific refitting of the variogram and model so held-out observations do not inform the fitted spatial structure.
* `GeoStatSimulation` and `gs_simulate()` for conditional Gaussian simulation through `gstat` and a restricted dense unconditional Gaussian route for parametric workflows.
* `GeoStatBootstrap` and `gs_bootstrap()` for covariance-refit, full parametric and spatial-block refit-resampling workflows.
* `GeoStatUncertainty` and `gs_uncertainty()` for uncertainty summaries that retain the source of uncertainty instead of presenting kriging SE, simulation intervals and bootstrap intervals as interchangeable quantities.

### Scientific safeguards

* Spatial CV folds are generated on projected point geometry, and buffered validation removes neighboring training observations explicitly.
* Every spatial CV fold refits the variogram and model using training data only. A fitted spatial structure derived from all observations is never reused silently.
* Leave-location-and-time-out validation removes the spatial and temporal groups represented by each held-out support before refitting the space-time model.
* Simulation records `nsim`, seed, engine version, support type and conditional/unconditional status.
* A memory gate estimates the raw stochastic matrix size and refuses requests above the release threshold instead of silently reducing `nsim` or the number of bootstrap replicates.
* `scheme = "variogram"` is a covariance-refit parametric bootstrap: simulated fields are used to refit spatial covariance while the original response remains fixed for prediction. It does not condition simulations at the observed sites and then mistake exact reproduction for covariance uncertainty.
* `scheme = "parametric"` simulates the response and refits both response field and covariance. `scheme = "spatial_blocks"` is labelled a delete-block refit distribution rather than an iid bootstrap.
* `gs_uncertainty()` labels uncertainty as `kriging_standard_error`, `conditional_simulation`, `unconditional_simulation` or `bootstrap_<scheme>`.
* Version 0.6.0 does not claim conditional space-time simulation, multivariate conditional simulation, Bayesian posterior uncertainty or anisotropic unconditional simulation. These remain separate numerical gates.

### Validation

* Spatial-fold membership, buffer exclusion and seed reproducibility have deterministic tests.
* Conditional simulations are compared with direct `gstat::predict(..., nsim=)` calls under the same seed and backend version.
* Dense unconditional simulation moments and bootstrap interval behavior are evaluated against frozen Gaussian-field scenarios with Monte Carlo tolerances.
* Target-oriented LTLO behavior is checked against the grouping logic described by Meyer et al. (2018), while retaining a native package implementation.

# agriGeoStatFlow 0.5.0

## Spatiotemporal Geostatistics

### Added

* `STSpec`, `STCovSpec` and `GeoStatVariogramST` for explicit temporal support, covariance-family specification and empirical space-time variograms.
* `st_spec()` with mandatory temporal units and a declared time column.
* `st_cov()` for separable, product-sum, metric, sum-metric and simple-sum-metric covariance families.
* `gs_variogram_st()` for empirical space-time variograms through `gstat::variogramST()`.
* `gs_fit_st()` for fitting `StVariogramModel` objects through `gstat::fit.StVariogram()`.
* `gs_temporal_grid()` for regular `stars` prediction products with x, y and time dimensions.
* `gs_predict_st()` for point or grid prediction through `gstat::krigeST()`, including prediction standard errors when the backend provides prediction variance.
* `agri_irrigation_monitoring`, a frozen synthetic x-y-time teaching fixture for soil-moisture, electrical-conductivity and temperature monitoring.

### Scientific safeguards

* Temporal units are mandatory. Version 0.5.0 never allows the wrapper to infer a default time unit.
* Space-time fitting is restricted to projected two-dimensional spatial geometry plus time. x-y-z-time models remain outside the 0.5.0 numerical gate.
* Duplicate space-time keys are rejected before empirical variography or fitting.
* Spatial coordinates remain in projected map units and `st_ani` is interpreted as spatial units per declared time unit.
* The five covariance families are translated to the exact `gstat::vgmST()` contract and retain the temporal-unit attribute.
* Prediction-grid output preserves the time dimension as a first-class `stars` dimension.
* The release does not claim block space-time kriging or conditional space-time simulation because `gstat::krigeST()` does not provide those routes.

### Validation

* Numerical gates compare empirical variograms, covariance translation, fitted space-time models and predictions against direct `gstat` calls.
* Temporal-unit identity and space-time anisotropy scaling are tested independently.
* Source validation remains separate from local R execution; no runtime certification is claimed from an environment without R.

# agriGeoStatFlow 0.4.0

## 3D Soil Geostatistics + Voxel Products

### Added

* `geom_3d()` for explicit depth/elevation sign, units and vertical scaling.
* `dirs_3d()` for azimuth/dip directional variogram sets with horizontal and vertical angular tolerances.
* `aniso_3d()` for the five-parameter `gstat`/GSLIB 3D anisotropy convention, with nonzero roll gated behind an explicit opt-in.
* `depth_function()` and `gs_depth_standardise()` for layerwise and optional equal-area spline harmonization of horizon observations to standard depth supports.
* `gs_validate_3d()` for duplicated xyz, CRS and z-axis contract diagnostics.
* `gs_voxel_grid()`, `gs_slice()` and `gs_section()` for x-y-z prediction cubes and pedagogical horizontal/vertical views.
* `gs_write_ncdf()` for CF-aware NetCDF export through optional `ncdf4`.
* `agri_soil_profiles`, a frozen synthetic horizon-level fixture generated from master seed `260901`.

### Extended

* `GeometrySpec` now records z role, sign, units, scale and geometry mode while preserving the 2D constructor contract.
* `gs_variogram()` accepts 3D geometry and `Direction3DSpec`, translating azimuth/dip and tolerances to the `gstat` backend.
* `vgm_spec()` accepts `Anisotropy3DSpec`.
* `gs_spec()`, `gs_fit()` and `gs_predict()` now support full x-y-z ordinary/simple/universal/block geostatistical paths where the underlying `gstat` method permits them.
* `gs_predict()` returns `GeoStatVoxel` when a 3D fit is predicted over a voxel grid.

### Scientific safeguards

* Depth and elevation conventions are never inferred from a column name.
* Vertical units and the conversion factor to horizontal coordinate units are explicit and retained in provenance.
* Full 3D fitting refuses geographic longitude/latitude coordinates.
* The two anisotropy ratios follow the `gstat` convention of minor-range/major-range values in `(0,1]`.
* Nonzero third rotation angle is blocked unless `allow_roll = TRUE` because the inherited GSLIB convention requires special care.
* Horizon overlaps, non-monotone boundaries and duplicated xyz positions are rejected before modelling.
* Equal-area splines require the optional `mpspline2` backend and are never approximated silently when it is absent.
* NetCDF export preserves z sign and units as explicit metadata.

# agriGeoStatFlow 0.3.0

## Sampling Design + Multivariate + Advanced Kriging

### Added

* `sampling_spec()`, `gs_inclusion_probs()`, `gs_sample()` and `gs_balance()` for explicit spatial-design workflows and inferential-mode labelling.
* `gs_partition()` for compact spatial groups and `gs_next_campaign()` for uncertainty-targeted, spatially balanced infill designs.
* `gs_cross_variogram()`, `gs_lmc()` and `gs_interpolate_multi()` for cross-variography, positive-semidefinite LMC fitting and cokriging.
* `gs_indicator()` for ordered multi-threshold indicator kriging.
* `gs_probability()` for one-threshold probability kriging through a bivariate response-indicator LMC.
* `gs_check_bivariate()` for bivariate-Gaussian screening in normal-score space.
* `gs_disjunctive()` as an explicitly gated native bi-Gaussian Hermite-factor implementation pending independent local numerical certification.
* `agri_sampling_covariates`, a frozen 900-location synthetic candidate frame for sampling-design instruction.

### Extended

* `gs_predict()` now handles primary-variable cokriging products and threshold-probability products from IK, PK and experimental DK fits.
* The capability registry now reports optional `BalancedSampling`, `clhs` and `spsann` design engines and the multivariate/advanced-kriging routes.
* Documentation adds dedicated sampling-design and multivariate/advanced-kriging vignettes while preserving the 50–60% focused-vignette length contract.

### Scientific safeguards

* Balanced designs require prescribed inclusion probabilities in `[0,1]` that sum to the requested sample size.
* cLHS and annealing designs are labelled `calibration`; balanced probability designs are labelled `design_based`; regular/hexagonal layouts are labelled `geometric`.
* LMC fits are checked for materially negative eigenvalues after `gstat::fit.lmc()`.
* Multiple cumulative indicator probabilities are constrained to non-decreasing order by an explicit isotonic correction.
* Disjunctive kriging remains blocked by default until analytic, simulation, truncation-sensitivity and independent-reference tests pass locally.

# agriGeoStatFlow 0.2.0

## Pre-processing + deterministic interpolation + classical validation

### Added

* `transform_spec()`, `nst_options()` and `gs_transform()` for reversible log, Box-Cox, arcsine-square-root and normal-score transformations.
* `decluster()` and `gs_decluster()` for cell-based declustering weights without modifying the response.
* `gs_detrend()` for first-, second- and third-order broad spatial polynomial trends.
* `meas_error()` as the measurement-error specification required by later kriging extensions.
* `gs_idw()`, `gs_polynomial()` and `gs_rbf()` for explicit deterministic interpolation workflows.
* `gs_subset()` and `gs_validate()` for independent test-set validation; partition validation refits on training data only.
* `gs_engine_fit()` to expose the untouched backend fit for expert inspection.

### Extended

* `gs_spec()`, `gs_fit()`, `gs_interpolate()`, `gs_predict()` and `gs_cv()` now support ordinary, simple, universal and block kriging in the same specification grammar.
* Universal kriging requires named prediction covariates; simple kriging requires a declared known mean; block kriging requires explicit block dimensions.
* The numerical-validation contract now covers transformation round trips, deterministic methods, withheld validation, and direct comparisons with `gstat` where an engine-level reference exists.

### Scientific safeguards

* Log and Box-Cox transformations reject non-positive data instead of silently shifting observations.
* Arcsine-square-root transformation validates the closed interval [0,1].
* Explicit external validation sets are rejected when their coordinates overlap training sites; `gs_subset()` is the supported route for reproducible internal holdout validation.
* Block-kriging LOO diagnostics are explicitly labelled as point-support cross-validation of the underlying kriging model.

# agriGeoStatFlow 0.1.0

## Foundations + ESDA + Variography

* Established S7 specification, fit, diagnostics and product classes.
* Added spatial data normalization, CRS checks, 2D geometry, ESDA, empirical/fitted variograms, OK, IDW, LOO-CV, comparison and prediction grids.
