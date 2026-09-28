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
