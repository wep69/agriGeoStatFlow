# agriGeoStatFlow 1.0.0

**Auditable Automation + Engine Registry + Optional Python
Interoperability**

Version 1.0.0 adds an orchestration layer above the geostatistical,
Bayesian and Geo-ML workflows frozen in earlier releases. Automation
remains transparent: a declared search space becomes a candidate ledger,
invalid combinations are pruned with reasons, feasible candidates are
fitted under a common validation design, failures are retained, and
ranking can be inspected or recomputed. The result is not labelled
Empirical Bayesian Kriging and does not hide model uncertainty behind a
single automatic winner.

``` r

d <- gs_data("agri_soil_grid", response = "P_mg_dm3",
             coords = c("x", "y"), crs = 31985)

search <- auto_search(
  transforms = c("none", "log"),
  models = c("Sph", "Exp", "Mat"),
  anisotropy = c(FALSE, TRUE),
  methods = "ok",
  max_candidates = 20
)

auto <- gs_auto(
  d, P_mg_dm3,
  search = search,
  criterion = "rmse",
  resampling = spcv_blocks(k = 5, seed = 260901),
  seed = 260901
)

gs_rank_models(auto, criteria = c("rmse", "abs_me"))
gs_provenance(auto, "json")
```

## Installation

``` r

# install from GitHub (with vignettes, recommended)
remotes::install_github(
  "wep69/agriGeoStatFlow",
  dependencies = TRUE,
  build_vignettes = TRUE,
  upgrade = "ask",
  force = FALSE
)

# quick install without vignettes
pak::pak("wep69/agriGeoStatFlow")
```

The engine registry spans both languages without creating a mandatory
Python dependency:

``` r

geostat_engines(capability = "kriging")
geostat_engines(python = TRUE)
gs_py_status()

# Explicit opt-in only:
# gs_py_install("r-agrigeostatflow", packages = c("gstools", "pykrige"))
```

Python is never imported when
[`library(agriGeoStatFlow)`](https://github.com/wep69/agriGeoStatFlow)
is called. Version 1.0.0 exposes environment/status helpers and
bridge-validation infrastructure; R remains the default and complete
execution path for package-native workflows.

# agriGeoStatFlow 0.7.0

**Bayesian Model-Based Geostatistics**

Version 0.7.0 adds a Bayesian layer without changing the classical
grammar frozen in earlier releases. The package now records
engine-neutral prior intent with
[`prior_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md),
documents SPDE mesh proposals with
[`mesh_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md),
fits model-based spatial models with
[`gs_bayes()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md),
and exposes posterior prediction, prior predictive simulation, posterior
predictive checking, convergence diagnostics, and PSIS-LOO comparison
where the backend provides a compatible pointwise log likelihood.

The release is deliberately engine-aware. INLA-SPDE and brms GP/HSGP
provide the broadest common workflow. `spBayes` is enabled for Gaussian
point-referenced spatial regression. `spTimer` is reserved for its GP,
AR, and GPP space-time models and requires an explicit time column.
`sdmTMB` models can be rebuilt for Bayesian sampling and passed to
`tmbstan`; the common posterior spatial prediction adapter remains gated
until local draw-to-prediction validation passes.

``` r

mbg <- gs_data(
  "agri_mbg_binary",
  response = "soil_disease",
  coords = c("x", "y"),
  crs = 31985
)

pr <- prior_spec(
  range = list(value = 800, prob = 0.05),
  sigma = 1.5,
  fixed = 2.5,
  reference = TRUE
)

mesh <- mesh_auto(mbg, strategy = "balanced")

# A binary disease surface through INLA-SPDE.
if (requireNamespace("INLA", quietly = TRUE)) {
  fit_b <- gs_bayes(
    mbg, soil_disease,
    covariates = c("ndvi", "clay_g_kg"),
    engine = "inla-spde",
    family = binomial(),
    priors = pr,
    mesh = mesh
  )

  diag_b <- gs_bayes_diagnostics(fit_b)
}

# A continuous SOC model through brms HSGP.
if (requireNamespace("brms", quietly = TRUE)) {
  fit_soc <- gs_bayes(
    mbg, soc_g_kg,
    covariates = c("elevation_m", "ndvi", "clay_g_kg"),
    engine = "brms",
    priors = prior_spec(reference = TRUE),
    seed = 260901,
    approx = "hsgp", k = 20
  )

  pp <- gs_pp_check(fit_soc, "distribution")
}
```

The same function name does not imply identical algorithms. INLA uses
deterministic nested Laplace approximation, brms uses Stan sampling,
spBayes and spTimer use MCMC implementations specific to their model
families, and sdmTMB reaches NUTS through `tmbstan`. The package
therefore compares common scientific targets and diagnostics without
claiming bitwise cross-engine equivalence.

# agriGeoStatFlow 0.6.0

**Spatial Resampling + Simulation + Uncertainty**

Version 0.6.0 extends the agronomy-first geostatistical grammar with
dependence-aware validation and explicitly labelled stochastic
uncertainty. The release adds
[`spcv_blocks()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md),
[`spcv_kmeans()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md),
[`spcv_buffer()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md),
[`spcv_ltlo()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md),
[`gs_simulate()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md),
[`gs_bootstrap()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
and
[`gs_uncertainty()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md).
Spatial validation refits the variogram and prediction model inside each
training fold. Conditional simulation is delegated to `gstat`; the dense
unconditional route is intentionally limited to isotropic 2D OK/SK
parametric experiments. Kriging SE, simulation intervals and
bootstrap/refit intervals remain different uncertainty sources in the
object model.

``` r

fit <- gs_fit(gs_spec(soil, "pH", method = "ok"))
cv  <- gs_cv(fit, spcv_blocks(k = 5, buffer = 50), seed = 260901)
sim <- gs_simulate(fit, grid, nsim = 200, seed = 260901)
unc <- gs_uncertainty(sim, "interval", level = 0.90)
```

The release does not claim conditional space-time simulation,
multivariate conditional simulation, Bayesian posterior uncertainty, or
anisotropic/3D unconditional covariance simulation. Unsupported requests
fail explicitly.

# agriGeoStatFlow 0.5.0

`agriGeoStatFlow` provides a unified, agronomy-first grammar for
reproducible geostatistical workflows in R.

Version 0.5.0 extends the 2D, 3D, sampling and multivariate foundation
with **spatiotemporal geostatistics for repeated agricultural monitoring
in x-y-time**. The release adds explicit temporal support, empirical
space-time variograms, five covariance families, fitted `gstat`
space-time models, temporal prediction grids and prediction surfaces
with uncertainty. Earlier 2D and 3D workflows remain available without
renaming.

The workflow now covers a full soil-profile mapping path:

**profiles and horizons -\> depth support -\> z-axis contract -\> 3D
spatial structure -\> fit -\> voxel prediction -\> slice/section
diagnostics -\> NetCDF product**

The package intentionally separates two scientifically distinct routes.
[`depth_function()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
plus
[`gs_depth_standardise()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
supports a 2.5D depth-harmonization workflow.
[`geom_3d()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
supports full x-y-z geostatistics. Neither route is declared universally
preferable; validation and the scientific process should determine which
representation is defensible.

``` r

library(agriGeoStatFlow)

soil <- gs_data(
  "agri_soil_grid",
  response = "pH",
  coords = c("x", "y"),
  crs = 31985
)

# Univariate baseline.
fit_ok <- gs_interpolate(soil, pH, method = "ok")

# Multivariate spatial structure and cokriging.
xv <- gs_cross_variogram(soil, pH, "P_mg_dm3")
lmc <- gs_lmc(xv, models = "Sph")
fit_cok <- gs_interpolate_multi(
  soil,
  primary = pH,
  secondary = "P_mg_dm3",
  variogram = lmc
)

# Threshold-oriented products.
fit_ik <- gs_indicator(soil, pH, thresholds = c(5.5, 6.0))
fit_pk <- gs_probability(soil, pH, threshold = 5.5)
```

## Version 0.8.0: spatial machine learning

Version 0.8.0 adds a spatially validated machine-learning route without
replacing the geostatistical workflow. The default learner is quantile
random forest through `ranger`, and model tuning uses the same
`SpatialCVSpec` family introduced for spatial validation. The primary
workflow is:

``` r

d <- gs_data("agri_ml_mapping", response = "yield_t_ha",
             coords = c("x", "y"), crs = 31985)

fit_ml <- gs_ml(
  d,
  yield_t_ha,
  predictors = c("ndvi", "elevation_m", "EC_dS_m",
                 "clay_g_kg", "soil_moisture_pct"),
  learner = ml_ranger(num_trees = 1000L, quantiles = c(.05,.5,.95)),
  resampling = spcv_blocks(k = 5),
  seed = 260901
)

fit_rk <- gs_residual_kriging(fit_ml)

aoa <- gs_aoa(fit_ml, prediction_covariates)
```

The package keeps four different questions separate: predictive
performance under spatial resampling, conditional quantiles from the
QRF, residual spatial dependence after ML fitting, and transferability
in predictor space through DI/AOA. A smaller RMSE does not automatically
imply that predictions outside the AOA are supported. Likewise,
residual-kriging variance does not include uncertainty in the fitted
random-forest mean function.

## Three-dimensional soil profiles and voxel products

Version 0.4.0 treats the vertical coordinate as an explicit part of the
statistical support. Full 3D geostatistics requires a projected CRS
whose horizontal coordinate unit is metre. Soil depth may remain in
centimetres or another declared vertical unit because
[`geom_3d()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
stores the conversion to horizontal metres explicitly. No depth-unit
conversion is inferred silently.

``` r

profiles <- gs_data(
  "agri_soil_profiles",
  coords = c("x", "y"),
  crs = 31985
)

g3 <- geom_3d(
  depth_mid_cm,
  z_sign = "down",
  z_units = "cm"
)

gs_validate_3d(profiles, g3)

dirs <- dirs_3d(
  azimuth = c(0, 90),
  dip = c(0, 45)
)

emp3 <- gs_variogram(
  profiles, SOC_g_kg,
  geometry = g3,
  direction = dirs
)

a3 <- aniso_3d(
  azimuth = 0,
  dip = 0,
  ratio_h = 0.8,
  ratio_v = 0.08
)

fit3 <- gs_spec(
  profiles, SOC_g_kg,
  geometry = g3,
  variogram = vgm_spec(
    "Sph",
    nugget = 0.2,
    psill = 2,
    range = 350,
    anisotropy = a3,
    fit = FALSE
  ),
  method = "ok"
) |>
  gs_fit()

voxel_grid <- gs_voxel_grid(
  fit3,
  nx = 40, ny = 40,
  z = c(5, 15, 30, 60, 100, 150)
)

vox <- gs_predict(fit3, voxel_grid)
soil_30 <- gs_slice(vox, depth = 30)
section_ns <- gs_section(vox, orientation = "NS")
```

For horizon data, the alternative 2.5D route is explicit rather than
hidden inside the 3D model:

``` r

df <- depth_function(
  depths = c(0, 5, 15, 30, 60, 100, 150, 200),
  method = "equal_area_spline"
)

if (requireNamespace("mpspline2", quietly = TRUE)) {
  standard <- gs_depth_standardise(
    profiles,
    top_cm, bottom_cm, SOC_g_kg,
    depths = df@depths,
    id = profile_id,
    method = "equal_area_spline"
  )
}
```

The two routes answer different representation questions. Depth
harmonization does not turn a set of 2D layers into the same statistical
model as full x-y-z kriging. Their predictive behavior should therefore
be validated separately.

## Spatial sampling design

The package distinguishes design classes rather than returning anonymous
point sets.

``` r

cand <- gs_data(
  "agri_sampling_covariates",
  coords = c("x", "y"),
  crs = 31985
)

p <- gs_inclusion_probs(
  cand,
  ~ elevation_m + ndvi + twi,
  weights = c(1, 1, 2),
  n = 60
)

if (requireNamespace("BalancedSampling", quietly = TRUE)) {
  design <- gs_sample(
    cand,
    n = 60,
    method = "balanced",
    probs = p,
    seed = 260901
  )

  gs_balance(design)
}
```

`method = "balanced"` is labelled `design_based`; `method = "clhs"` and
`method = "annealing"` are labelled `calibration`; regular and hexagonal
layouts are labelled `geometric`. These labels make the inferential
intent visible and prevent a coverage-optimized design from being
silently presented as a probability sample.

## Multivariate covariance safeguards

[`gs_lmc()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
delegates numerical LMC fitting to
[`gstat::fit.lmc()`](https://r-spatial.github.io/gstat/reference/fit.lmc.html)
and then independently inspects the eigenvalues of the fitted
coregionalization matrices. Materially negative eigenvalues trigger a
numerical error rather than a cokriging fit.

``` r

xv <- gs_cross_variogram(
  soil,
  pH,
  c("P_mg_dm3", "OM_g_kg")
)

lmc <- gs_lmc(xv, models = "Sph")
lmc@diagnostics$min_eigenvalue
```

## Indicator and probability kriging

The direction of threshold probabilities is explicit. Predictions are
named as cumulative probabilities such as `prob_le_5.5`.

``` r

nd <- soil[1:10, ]

ik_prob <- gs_predict(
  fit_ik,
  nd,
  type = "probability"
)

pk_prob <- gs_predict(
  fit_pk,
  nd,
  type = "probability"
)
```

For multiple indicator thresholds, version 0.4.0 preserves the 0.3.0
behavior and applies row-wise isotonic ordering so cumulative
probabilities cannot decrease as the threshold increases.

## Disjunctive kriging release gate

[`gs_disjunctive()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
contains the native Hermite-factor implementation planned in the formal
roadmap, but its public route remains gated by default in 0.4.0 because
this build environment has no R installation with which to execute the
independent numerical certification battery.

``` r

# Validation use only, after reading the numerical-validation protocol:
# fit_dk <- gs_disjunctive(
#   soil, pH,
#   thresholds = c(5.5, 6.0),
#   allow_experimental = TRUE
# )
```

This is an explicit scientific gate, not a claim of runtime
certification.

## Frozen teaching datasets

Version 0.4.0 ships six synthetic fixtures generated for package
teaching and adapter testing:

- `agri_soil_grid`
- `agri_yield_field`
- `agri_salinity_points`
- `agri_pest_points`
- `agri_sampling_covariates`
- `agri_soil_profiles`

They are instructional data, not field evidence.

## Scientific release status

The source candidate includes static checks, unit tests,
numerical-equivalence scripts, a 0.4.0 reference audit, focused
vignettes held to 50–60% of the integrative vignette length, Windows
validation instructions, a freeze manifest and SHA-256 release hashes.
Since R/Rscript are unavailable in this build environment, numerical
execution and `R CMD check --as-cran` remain local release gates.

## Spatiotemporal monitoring in 0.5.0

A space-time analysis starts by declaring the time column and its unit.
The unit is required because a space-time anisotropy parameter only has
meaning relative to a known temporal scale.

``` r

mon <- gs_data(
  "agri_irrigation_monitoring",
  response = "soil_moisture_pct",
  coords = c("x", "y"),
  crs = 31985
)

st <- st_spec(date, units = "days", regular = TRUE)

emp_st <- gs_variogram_st(
  mon, soil_moisture_pct,
  st = st,
  temporal_lags = 0:8
)

cov_st <- st_cov(
  model = "separable",
  space = vgm_spec("Exp", psill = 1, range = 250),
  time = vgm_spec("Exp", psill = 1, range = 3),
  sill = 18
)

fit_st <- gs_fit_st(emp_st, covariance = cov_st)

grid_st <- gs_temporal_grid(
  mon,
  times = seq(as.POSIXct("2026-03-01", tz = "UTC"),
              as.POSIXct("2026-06-28", tz = "UTC"),
              by = "14 days")
)

pred_st <- gs_predict_st(fit_st, grid_st)
se_st <- gs_predict_st(fit_st, grid_st, type = "se")
```

Version 0.5.0 implements x-y-time geostatistics. It deliberately does
not present x-y-z-time modelling as validated functionality. Full
four-dimensional modelling requires additional numerical and
memory-scaling gates planned for later development.

### 0.7.0 release status

The source includes Bayesian adapters for INLA-SPDE, brms GP/HSGP,
Gaussian spBayes, spTimer GP/AR/GPP, and sdmTMB+tmbstan. Optional
engines are never required to load the package. Each fitted object
retains the raw backend object and an engine-specific adapter record in
provenance. Runtime numerical certification remains a local release gate
because the artifact-building environment does not contain R.

## 1.0.0 communication and reproducibility layer

The 1.0.0 release freezes the planned public API at 100 functions.
Numerical estimation remains in the engine-specific objects introduced
in earlier releases. The five final functions consume those
authoritative objects rather than refitting them:

``` r

cv <- gs_cv(fit)

gs_table(cv, component = "metrics", format = "markdown")
p <- gs_plot(cv, type = "observed_predicted")
gs_report(cv, "analysis.md")
gs_reproducibility_bundle(cv, "analysis_bundle")
gs_tour("soil_mapping")
```

Raw data are **not** included in a reproducibility bundle unless
`include_data = TRUE` is requested explicitly. Python remains optional
and is never initialized on package load.
