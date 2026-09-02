# agriGeoStatFlow: Validation, Comparison and Neighborhoods

### Scope of this focused vignette

This focused vignette treats validation as a model-development stage
rather than a final score. It distinguishes leave-one-out diagnostics
from independent holdout validation, explains neighborhood choices,
prevents training/test leakage, and uses common metrics to compare
models without reducing scientific judgment to a leaderboard.

## 1. Why this tutorial exists

Geostatistical analysis becomes difficult less because the equations are
inaccessible than because many decisions must be made in the correct
order. A field may have coordinates but no reliable coordinate reference
system. A soil attribute may be strongly skewed, yet transformation may
not be needed for the scientific target. A sample variogram may show an
apparent long range because a broad trend was not examined first. A
kriging surface may look smooth and convincing while cross-validation
reveals bias or poorly calibrated prediction uncertainty. A local search
neighborhood may seem like a purely computational choice even though it
changes which observations contribute to every prediction.

`agriGeoStatFlow` is organized so that these decisions are visible. Its
central rule is:

**Declare spatial support and coordinate meaning first. Explore before
modeling. Model spatial structure before predicting. Validate before
interpreting a map. Report uncertainty and limitations with the
prediction.**

Version 0.3.0 extends the dependable two-dimensional foundation with the
upstream design stage and multivariate prediction. The current release
covers spatial-data normalization, CRS checks, ESDA, empirical and
fitted variograms, reversible preprocessing, deterministic
interpolation, ordinary/simple/universal/block kriging, independent
validation, spatial sampling design, inclusion-probability surfaces,
compact partitions, cross-variograms, positive-semidefinite linear
models of coregionalization, cokriging, indicator kriging and
probability kriging. A native bi-Gaussian disjunctive-kriging route is
included only behind an explicit numerical-validation gate. Later
versions add 3D soil workflows, space-time models, simulation, Bayesian
methods, geo-machine learning, automation and optional Python engines.

This staged design is pedagogically important. The package does not
encourage a user to begin with the most sophisticated engine. It
encourages the user to identify what the data and scientific question
require and to add complexity only when that complexity solves an
observed problem.

The teaching datasets shipped with 0.3.0 are frozen synthetic fixtures.
They were created with master seed `260901` and are useful for software
instruction, not for agronomic inference. Any numerical pattern seen in
those files is a teaching pattern, not field evidence.

The package delegates its classical numerical geostatistics to `gstat`,
whose multivariable modeling, prediction and simulation architecture is
documented by Pebesma (2004). The purpose of `agriGeoStatFlow` is not to
replace that engine. It provides an agronomy-oriented workflow, explicit
contracts, common diagnostics, stable spatial classes and a progressive
teaching layer around established engines.

## 2. Learning objectives

After completing this tutorial, the reader should be able to:

1.  distinguish spatial coordinates from an arbitrary pair of numeric
    columns;
2.  explain why distance-based geostatistics normally requires a
    projected CRS;
3.  normalize point data without losing the original coordinate columns;
4.  identify duplicate sampling locations, missing responses and
    unsupported geometry before modeling;
5.  inspect marginal distributions without treating normality as an
    automatic requirement for kriging;
6.  use QQ plots, Voronoi local summaries, directional trend views and
    semivariance clouds as complementary ESDA tools;
7.  understand the empirical semivariogram as a summary of squared
    differences over spatial separation;
8.  choose lag width, cutoff and directional subsets with reference to
    sampling density and study scale;
9.  distinguish nugget, partial sill and range in the package’s
    canonical variogram specification;
10. recognize geometric anisotropy and separate its scientific
    interpretation from neighborhood shape;
11. fit a variogram with `gstat` while retaining both the canonical
    package object and the raw backend object;
12. fit ordinary kriging through
    [`gs_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
    -\>
    [`gs_fit()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
    rather than treating interpolation as a plotting command;
13. use IDW as a deterministic baseline without pretending it supplies
    kriging uncertainty;
14. construct a prediction grid with the same CRS as the observations;
15. interpret mean error, RMSE, mean prediction SE and RMS standardized
    error as complementary validation quantities;
16. compare candidate analyses without selecting a model solely from one
    number;
17. distinguish a visually attractive map from a scientifically
    supported spatial prediction;
18. understand which capabilities are intentionally deferred to versions
    0.3.0 through 1.0.0;
19. locate the function needed for a particular stage of the workflow;
    and
20. reproduce a complete 0.2.0 analysis from data ingestion through
    preprocessing, classical interpolation, independent validation and
    prediction.

## 3. The package in one map

### 3.1 Full roadmap

The package is organized as a progressive analysis grammar rather than a
collection of unrelated interpolation functions.

| Block | Stage | First version | Representative functions |
|---:|----|---:|----|
| 1 | Data, geometry, CRS and units | 0.1.0 | [`gs_data()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md), [`gs_validate_data()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md), [`gs_crs_check()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md), [`geom_2d()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| 2 | Spatial sampling design | 0.3.0 | [`gs_sample()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md), [`gs_balance()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md), [`gs_next_campaign()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| 3 | Exploratory spatial-data analysis | 0.1.0 | [`gs_hist()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md), [`gs_qq()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md), [`gs_voronoi()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md), [`gs_trend()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md), [`gs_vario_cloud()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| 4 | Pre-processing | 0.2.0 | transformations, declustering and detrending |
| 5 | Variography and spatial structure | 0.1.0 | [`gs_variogram()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md), [`vgm_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md), [`gs_fit_variogram()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md), [`aniso()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| 6 | Deterministic interpolation | 0.1.0/0.2.0 | IDW, global/local polynomial and RBF |
| 7 | Classical geostatistics | 0.1.0/0.2.0 | ordinary, simple, universal and block kriging |
| 8 | 3D and soil-profile geostatistics | 0.4.0 | depth, anisotropy and voxel products |
| 9 | Spatiotemporal geostatistics | 0.5.0 | x-y-t covariance and prediction |
| 10 | Simulation and uncertainty | 0.6.0 | conditional simulation and bootstrap |
| 11 | Bayesian geostatistics | 0.7.0 | SPDE and GP/HSGP engines |
| 12 | Geo-machine learning | 0.8.0 | quantile forests, residual kriging and AOA |
| 13 | Validation and comparison | 0.1.0 | [`gs_cv()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md), [`gs_compare()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md), [`gs_diagnostics()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| 14 | Automated model search | 0.9.0 | auditable candidate portfolios |
| 15 | R/Python interoperability | 0.9.0 | explicit optional bridge |
| 16 | Publication and provenance | 1.0.0 | tables, plots, reports and bundles |

The current release therefore covers the first coherent scientific loop,
not the entire future package.

### 3.2 Inspect capabilities programmatically

``` r

library(agriGeoStatFlow)

gs_capabilities()
gs_blocks()
gs_blocks("variogram|validation")
gs_blocks(version = "0.2.0")
```

[`gs_capabilities()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
checks availability with
[`requireNamespace()`](https://rdrr.io/r/base/ns-load.html) and does not
attach optional packages. This matters on teaching computers and Windows
installations where the core package should remain usable even if
interactive or raster-interoperability extras are absent.

## 4. Teaching datasets in version 0.3.0

The frozen CSV files live under `inst/extdata` after installation.

``` r

soil <- read.csv(system.file(
  "extdata", "agri_soil_grid.csv",
  package = "agriGeoStatFlow"
))

yield_pts <- read.csv(system.file(
  "extdata", "agri_yield_field.csv",
  package = "agriGeoStatFlow"
))

salinity <- read.csv(system.file(
  "extdata", "agri_salinity_points.csv",
  package = "agriGeoStatFlow"
))

pests <- read.csv(system.file(
  "extdata", "agri_pest_points.csv",
  package = "agriGeoStatFlow"
))
```

| File | Teaching role | What it must not be treated as |
|----|----|----|
| `agri_soil_grid.csv` | pH, P, K, organic matter and clay mapping | observed soil survey |
| `agri_yield_field.csv` | trend and anisotropy exploration | combine-harvester evidence |
| `agri_salinity_points.csv` | local salinity pattern | irrigation-management recommendation |
| `agri_pest_points.csv` | local-density exploration | field population estimate |

The coordinates are artificial projected metre coordinates. Assigning a
CRS in the examples tests CRS-aware software behavior. It does not place
the synthetic points at a real farm.

## Part V. Validate before interpreting the map

## 21. Leave-one-out cross-validation

``` r

cv_ok <- gs_cv(fit_ok)
cv_ok@metrics
head(cv_ok@predictions)
```

Version 0.2.0 reports the four canonical metrics used by the package
contract:

- **ME**, the mean prediction error, where values near zero indicate low
  average bias on the analyzed scale;
- **RMSE**, the root mean squared prediction error, measuring typical
  prediction error magnitude with greater sensitivity to large errors;
- **mean SE**, the average model-reported prediction standard error when
  available;
- **RMS standardized error**, which compares errors with reported
  prediction SE and is expected near one under good calibration of that
  uncertainty model.

The direct `gstat` LOOCV path is retained as the numerical reference.
`agriGeoStatFlow` standardizes the output names and statistics, but does
not change the engine’s cross-validated predictions.

## 22. Cross-validation for IDW

``` r

cv_idw <- gs_cv(fit_idw)
cv_idw@metrics
```

Because IDW has no model-based prediction SE in this implementation,
`mean_se` and `rms_std` are explicitly missing. They are not invented
from residual spread.

## 23. Compare models under one contract

``` r

cmp <- gs_compare(
  ordinary_kriging = cv_ok,
  idw = cv_idw
)

cmp@table
```

A ranking can be requested:

``` r

gs_compare(
  ordinary_kriging = cv_ok,
  idw = cv_idw,
  criterion = "rmse",
  rank = TRUE
)
```

**Interpretation.** A comparison table makes diagnostics commensurable.
It does not imply that all methods provide the same uncertainty objects
or scientific interpretation.

**Do not infer.** Do not declare a model scientifically superior because
its RMSE is smaller by a trivial amount. Examine bias, uncertainty
calibration, spatial residual patterns, model assumptions and the
intended decision scale.

## 24. Diagnostics as evidence, not automatic selection

``` r

diag <- gs_diagnostics(fit_ok)
diag@checks
```

The diagnostic layer deliberately avoids hard-coded universal pass/fail
thresholds for quantities such as mean error. A bias of 0.1 can be
negligible for one response scale and unacceptable for another.

## Part VI. Neighborhood choices

## 25. Local prediction is a modeling decision

``` r

local_nb <- nb(
  radius = 250,
  min_n = 6L,
  max_n = 20
)
```

The current `gstat` adapter translates radius, minimum neighbors and
maximum neighbors. The public specification already records ellipse and
sector metadata, but version 0.2.0 warns when those richer settings are
requested because their full cross-engine semantics are reserved for a
later classical-validation release.

This is preferable to silently pretending a requested sectorized search
was honored.

## Part VII. Three agronomic examples of the same grammar

## Part III. Variography

## 12. From pairwise differences to lag bins

The empirical variogram averages pairwise semivariance contributions
over distance classes. A bin that is too narrow may contain few pairs
and be unstable. A bin that is too wide may smooth over relevant change
in dependence. Therefore lag design is a scientific and sampling-support
decision, not a formatting preference.

``` r

emp <- gs_variogram(
  soil_sf,
  "pH",
  n_lags = 12
)

emp@data
emp@settings
```

When `cutoff` is not supplied, version 0.2.0 starts from half the
maximum pair distance. When `lag` is absent, bin width is derived from
cutoff divided by the requested number of lags. These are transparent
starting rules, not universal optimum choices.

Explicit control:

``` r

emp_explicit <- gs_variogram(
  soil_sf,
  "P_mg_dm3",
  lag = 35,
  cutoff = 420,
  estimator = "matheron"
)
```

Robust estimation is available through the `gstat` Cressie option:

``` r

emp_robust <- gs_variogram(
  soil_sf,
  "P_mg_dm3",
  lag = 35,
  cutoff = 420,
  estimator = "cressie"
)
```

**Interpretation.** Compare the number of pairs per bin as well as the
semivariance values. A beautifully shaped curve based on very weak
support is not automatically preferable to a noisier curve with more
meaningful pair counts.

## 13. Directional variograms and anisotropy

``` r

dir_vg <- gs_variogram(
  yield_sf,
  "yield_t_ha",
  n_lags = 10,
  direction = c(0, 45, 90, 135)
)
```

Directional differences can arise because correlation persists farther
along one orientation than another. Geometric anisotropy expresses this
through a major direction and a range ratio.

``` r

a <- aniso(
  rotation = 45,
  range_ratio = 0.55
)

v_spec_aniso <- vgm_spec(
  models = "Sph",
  anisotropy = a
)
```

**Interpretation.** A ratio below one means the minor-direction range is
shorter than the major-direction range in the canonical 2D
parameterization.

**Do not infer.** Anisotropy is not established merely by drawing an
ellipse that fits the map visually. It should be supported by
directional structure, sampling geometry and scientific context.

## 14. Canonical variogram specifications

``` r

v_spec <- vgm_spec(
  models = "Sph"
)
```

A more explicit specification:

``` r

v_manual <- vgm_spec(
  models = "Exp",
  nugget = 0.04,
  psill = 0.25,
  range = 180
)
```

Nested structures can be declared from the beginning:

``` r

v_nested <- vgm_spec(
  models = c("Sph", "Exp"),
  nugget = 0.03,
  psill = c(0.12, 0.10),
  range = c(90, 320)
)
```

The package uses a canonical **nugget + partial sill + range**
vocabulary. Engine-specific objects are created only at the adapter
boundary. This avoids silently changing parameter meaning when
additional engines are introduced later.

## 15. Fit the variogram

``` r

vfit <- gs_fit_variogram(
  vgm_spec("Sph"),
  emp,
  weights = "cressie"
)

vfit@model
vfit@diagnostics
```

The raw backend fit remains available:

``` r

vfit@backend_fit
```

Three weighting labels are exposed in 0.2.0. They map to documented
weighted-least-squares options in `gstat`; the package records the
mapping in diagnostics so the fit is auditable.

If the backend reports a singular variogram fit, `agriGeoStatFlow`
issues a warning. It does not suppress the information simply because a
downstream prediction might still be computationally possible.

**Interpretation.** A fitted variogram is a model of spatial structure,
not a decorative smooth line over empirical points. Inspect the nugget,
structural variance, practical range, support of empirical bins and any
singular-fit warning together.

## Part IV. From specification to prediction

## Part IX. Two integrated workflows

## 30. Basic workflow: soil pH

``` r

library(agriGeoStatFlow)

# 1. Data
soil <- read.csv(system.file("extdata","agri_soil_grid.csv",package="agriGeoStatFlow"))
soil_sf <- gs_data(soil,"pH",coords=c("x","y"),crs=31985)

# 2. Support and CRS
gs_validate_data(soil_sf,"pH")
gs_crs_check(soil_sf)

# 3. ESDA
gs_hist(soil_sf,"pH",bins=12)
gs_qq(soil_sf,"pH")
gs_voronoi(soil_sf,"pH",stat="sd")
gs_vario_cloud(soil_sf,"pH",cutoff=350)

# 4. Variogram
emp <- gs_variogram(soil_sf,"pH",n_lags=12)
vf <- gs_fit_variogram(vgm_spec("Sph"),emp)

# 5. Model
spec <- gs_spec(
  soil_sf,
  "pH",
  variogram=vf,
  neighborhood=nb(radius=300,min_n=4L,max_n=24)
)
fit <- gs_fit(spec)

# 6. Validation
cv <- gs_cv(fit)
cv@metrics
gs_diagnostics(fit)@checks

# 7. Product
grid <- gs_prediction_grid(soil_sf,resolution=20)
pred <- gs_predict(fit,grid)
se <- gs_predict(fit,grid,type="se")
```

A concise scientific report should state the sample support and CRS, lag
and cutoff policy, variogram family and parameters, local neighborhood,
LOOCV metrics, prediction grid resolution and the meaning of the SE
surface.

## 31. Comparative workflow: covariance model versus deterministic baseline

``` r

fit_ok <- gs_interpolate(
  soil_sf,"pH",
  method="ok",
  neighborhood=nb(max_n=24)
)

fit_idw <- gs_interpolate(
  soil_sf,"pH",
  method="idw",
  idp=2,
  neighborhood=nb(max_n=24)
)

cv_ok <- gs_cv(fit_ok)
cv_idw <- gs_cv(fit_idw)
comparison <- gs_compare(ok=cv_ok,idw=cv_idw)
comparison@table
```

Ask a question, not merely which row has the smallest RMSE: does
explicit covariance modeling improve prediction enough to justify its
assumptions, and is its reported uncertainty reasonably calibrated?

## Part X. Common mistakes and corresponding functions

## Part X. Common mistakes and corresponding functions

## 32. Using longitude and latitude as if they were metres

Use
[`gs_crs_check()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
and a scientifically appropriate transformation. Do not let a variogram
range in decimal degrees masquerade as a field-scale distance.

## 33. Fitting before inspecting duplicates

Use
[`gs_validate_data()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md).
Colocated measurements can be legitimate, but their support and
replication meaning must be resolved deliberately.

## 34. Treating a QQ plot as a transformation command

Use
[`gs_qq()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
for evidence. If a transformation is scientifically justified, declare
it with
[`transform_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
and preserve its reversible state through
[`gs_transform()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md);
do not transform merely because one plot looks imperfect.

## 35. Choosing lag width by appearance alone

Use
[`gs_variogram()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
and inspect pair counts. Stable-looking bins with poor spatial support
can be misleading.

## 36. Calling every directional difference anisotropy

Use
[`gs_vario_cloud()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md),
directional
[`gs_variogram()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
and
[`aniso()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
together. Sampling geometry can generate apparent directional
differences.

## 37. Ignoring a singular variogram warning

Use
[`gs_fit_variogram()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
and
[`gs_diagnostics()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md).
Do not suppress warnings because kriging still returns numbers.

## 38. Treating IDW like a stochastic uncertainty model

Use IDW, polynomial or RBF methods as deterministic baselines.
`gs_predict(..., type="se")` correctly refuses the IDW route because no
kriging variance is defined by that method.

## 39. Selecting the smallest RMSE without context

Use
[`gs_compare()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
as a compact evidence table, then return to residuals, bias, uncertainty
calibration and scientific scale.

## 40. Interpreting predictions outside sampled support without warning

A regular grid can cover the entire bounding box, including poorly
sampled corners. Map sampling locations and uncertainty together and
document extrapolative areas.

## Part XI. Compact function-selection guide

## Part XI. Compact function-selection guide

| Scientific need | Start with | Then |
|----|----|----|
| Convert a table to spatial points | [`gs_data()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | [`gs_validate_data()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| Check whether coordinates are suitable | [`gs_crs_check()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | project explicitly if needed |
| Declare 2D geometry | [`geom_2d()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | include in [`gs_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| Inspect a response distribution | [`gs_hist()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | [`gs_qq()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| Examine local spatial heterogeneity | [`gs_voronoi()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | compare with trend/cloud |
| Examine broad directional trend | [`gs_trend()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | later detrending/UK if justified |
| Inspect individual point pairs | [`gs_vario_cloud()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | [`gs_variogram()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| Estimate binned spatial structure | [`gs_variogram()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | [`gs_fit_variogram()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| Declare covariance family | [`vgm_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | add [`aniso()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) if justified |
| Declare local prediction support | [`nb()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | fit through [`gs_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| Fit ordinary kriging | [`gs_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) + [`gs_fit()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | [`gs_cv()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| Fit a quick teaching model | [`gs_interpolate()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | inspect its stored variogram |
| Build map support | [`gs_prediction_grid()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | [`gs_predict()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| Obtain prediction SE | `gs_predict(type="se")` | interpret under model assumptions |
| Validate a fit | [`gs_cv()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | [`gs_diagnostics()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| Compare alternatives | [`gs_compare()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | inspect full evidence, not one metric |
| Inspect installed capabilities | [`gs_capabilities()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | install only needed optional backends |
| Navigate the roadmap | [`gs_blocks()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | focused vignette |

## Part XII. Minimum reporting checklist for version 0.3.0

## Part XII. Minimum reporting checklist for version 0.3.0

Before a map or model leaves the analysis notebook, thesis, report or
manuscript, document:

scientific response and spatial support;

coordinate source and CRS;

projected distance units;

number of sampling sites;

missing-data handling;

duplicate-location policy;

marginal and spatial exploratory checks;

broad trend assessment;

empirical variogram estimator;

lag width and cutoff;

directional subsets if used;

variogram family;

nugget, partial sill and range;

anisotropy specification if used;

neighborhood radius and neighbor counts;

interpolation method;

backend and package version;

cross-validation scheme;

ME and RMSE;

mean prediction SE and RMS standardized error when defined;

prediction-grid resolution;

observed sites shown with spatial products where possible;

explicit distinction between prediction and uncertainty;

limitations of extrapolation and model assumptions;

teaching/synthetic status if package fixtures are used;

seed when a stochastic procedure is later introduced;

reproducibility information for the software environment.

## Part XIII. Suggested next vignettes

## Appendix C. Reading package objects without losing the engine

The object system is designed to make the workflow inspectable.
Specifications, fitted variograms, fitted interpolation models,
prediction products, cross-validation results and diagnostics are S7
objects. The spatial payloads themselves remain `sf` or `stars` objects.
This distinction prevents the package from creating a new geospatial
storage format simply to support its workflow.

``` r

class(model_spec)
model_spec@response
model_spec@neighborhood

class(vfit)
vfit@model
vfit@backend_fit

class(fit_ok)
fit_ok@engine
fit_ok@engine_fit
fit_ok@provenance
```

The raw engine object is intentionally not converted into a simplified
list. A user who needs an engine-specific feature can inspect it
directly, and numerical validation can compare package output against
direct `gstat` calls without reconstructing the fit from printed
summaries.

This also defines a useful reporting boundary. The package-level
specification is the authoritative record of the intended analysis. The
engine object is the authoritative record of the numerical backend fit.
The `GeoStatSurface` carries the standard spatial product, while
`GeoStatCV` carries validation evidence. Keeping those responsibilities
separate makes it easier to detect whether a discrepancy originates in
specification translation, numerical fitting, prediction, or
post-processing.

## Appendix D. Spatial support, scale and the meaning of a map cell

A point sample and a grid cell do not automatically represent the same
support. In version 0.2.0 point kriging remains the ordinary default,
while `method = "block"` makes changed support explicit through block
dimensions. The regular `stars` grid is a set of target locations for
prediction, not a declaration that each value is a block average over
the full raster cell. Block kriging is now available, but support
dimensions must be declared and reported.

This distinction matters in agronomy. A soil core, a composite sample, a
yield-monitor footprint and a 20 m map cell can represent different
spatial supports. Their numerical coordinates may all be points, but
their scientific meaning differs. A high-resolution output raster cannot
recover variation at a scale that was not supported by the sampling
design and model.

The grid resolution should therefore be chosen for communication and
downstream decision support with reference to sampling density and
management scale. Making cells smaller makes the image more detailed; it
does not create new field information. The variogram range should
likewise not be used as a mechanical prescription for grid resolution
without considering the sample support and intended management unit.

## Appendix E. Reproducibility in 0.2.0

The classical interpolation components introduced in version 0.2.0
remain primarily deterministic, so a random seed is not central to
ordinary kriging, IDW or the empirical variogram. Version 0.3.0
additionally introduces stochastic sampling designs, for which the seed
is part of the reproducibility contract.

At minimum, archive the following with a reproducible analysis:

``` r

fit_ok@provenance
utils::sessionInfo()
sf::sf_extSoftVersion()
```

The external geospatial libraries used by `sf` can matter for CRS
transformations and file interoperability, while the numerical engine
version matters for regression testing. A scientifically frozen analysis
should therefore record R, package versions and relevant external
geospatial versions rather than only the R script.

For the teaching datasets distributed with this package, also record
that the files are synthetic and frozen under master seed `260901`.
Reproducibility is not merely the ability to regenerate a number. It
includes preserving the origin and inferential status of the data so
that a teaching fixture is never later mistaken for observed evidence.

## Focused-vignette perspective

### Connection to the 0.5.0 space-time workflow

Version 0.5.0 adds time without replacing the scientific checks
developed in this vignette. A repeated agricultural observation still
has a spatial support, coordinate reference system, response definition
and sampling history. The additional temporal coordinate creates another
axis of dependence, not permission to ignore the earlier spatial
assumptions.

When this topic is carried into x-y-time analysis, first identify
whether the observations revisit fixed sites, arise from moving
platforms, or form irregular campaigns. Declare the time column with
[`st_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
and state its unit explicitly. A day, hour and week are not
interchangeable because the space-time anisotropy parameter is expressed
as spatial units per temporal unit. The wrapper therefore refuses an
unspecified time unit even though a backend may provide a default.

For the concepts in `v06-validation-comparison-neighborhoods`, the
practical extension is to ask which parts belong to the mean structure
and which parts remain as residual dependence. A broad seasonal trend
can be represented in the mean while a space-time covariance still
describes local persistence around that trend. Likewise, an apparent
spatial pattern can change over time. Separate those scientific roles
before increasing covariance complexity.

Use the frozen `agri_irrigation_monitoring` dataset to rehearse this
transfer. It contains repeated synthetic observations of soil moisture,
electrical conductivity and soil temperature at fixed locations. Because
it is a teaching fixture, any numerical pattern from it is illustrative
only. A field study should additionally document sensor calibration,
temporal aggregation, missing visits and whether sampling times are
synchronized across locations.

Finally, the diagnostic standard remains conservative: examine pair
support across spatial and temporal lags, retain the declared temporal
unit in the fitted model, compare only plausible covariance families,
and communicate prediction uncertainty. A more elaborate space-time
covariance is not preferable merely because it has a lower fitting
criterion. Its structure must be estimable, interpretable and useful for
the agronomic question.

Space-time models add a validation distinction that is worth stating
explicitly. Withholding random records can leave the same site at
adjacent dates in the training set, producing an optimistic estimate for
a problem that actually requires prediction to new dates. Conversely,
withholding whole locations evaluates spatial transfer rather than
temporal interpolation. The appropriate scheme must match the intended
prediction task. Version 0.5.0 prepares the space-time fitting and
prediction objects, while richer leave-time-out and
leave-location-time-out validation schemes remain part of the subsequent
validation expansion.

### Connection to version 0.6.0: From LOOCV to dependence-aware validation

Version 0.6.0 extends the validation vocabulary without declaring one
resampling geometry universally correct. Blocks evaluate transfer to
separated regions, k-means folds create coordinate clusters, buffers
remove nearby training support, and LTLO targets new space-time
combinations. The resulting errors answer different prediction
questions. Model comparison should therefore record the scheme alongside
RMSE and calibration statistics. Two models evaluated under different
spatial separation rules are not directly comparable simply because both
objects contain a column named `rmse`.

### Version 0.7.0 integration note

The Bayesian layer introduced in version 0.7.0 does not remove the
assumptions developed in this vignette. Data support, CRS, spatial
structure, sampling design, preprocessing, validation, and
interpretation remain upstream scientific decisions. Bayesian models add
explicit priors and posterior uncertainty, but should be checked against
the same spatial support and dependence structure described here.

### Connection to the 0.8.0 Geo-Machine-Learning layer

The Geo-ML layer does not replace the concepts developed in this
vignette. It inherits them. A machine-learning map still has a sampling
support, a coordinate reference system, a prediction target, and a
validation design. In version 0.8.0, these links are explicit because
[`gs_ml()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md)
requires a spatial resampling specification and stores the corresponding
out-of-fold predictions. This means that the concepts in this vignette
should be checked before interpreting an ML performance table.

For agronomic mapping, this connection is particularly important when
terrain, vegetation indices, electrical conductivity, texture, or
moisture are spatially structured. A random forest can learn nonlinear
associations among these covariates, but ordinary random
cross-validation can still give an optimistic impression if nearby
observations appear in both training and assessment sets. The existing
`spcv_*()` specifications therefore remain the validation backbone for
the new ML route.

A second connection concerns residual structure. After fitting an ML
mean function,
[`gs_residual_kriging()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md)
can model spatial dependence in cross-fitted residuals. This is not an
automatic improvement step. The residual variogram should be examined
and the hybrid model should be assessed under a spatial validation
target that matches the intended use. If residual spatial dependence is
weak, a residual-kriging layer may add complexity without meaningful
predictive gain.

Finally,
[`gs_aoa()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md)
adds a predictor-space question that complements the spatial concepts in
this vignette. It asks whether new locations occupy predictor
combinations represented by the training data and spatial validation
folds. This is different from geographic distance and different from a
prediction interval. Reporting the AOA alongside a map helps distinguish
interpolation within learned environmental conditions from transfer to
poorly represented conditions.

## Connection to 0.9.0 automation and provenance

This vignette supplies the most important prerequisite for
[`gs_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md):
a validation design that resembles the intended prediction task. Version
0.9.0 reuses a common `SpatialCVSpec` and seed across feasible
candidates. It does not allow each model to choose a convenient fold
configuration. Fold-specific refitting remains mandatory so test
observations do not inform the candidate covariance model.

[`gs_rank_models()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
summarizes stored validation metrics but does not overwrite them.
Weighted ranking and Pareto screening are therefore post-processing of
evidence already produced under the declared validation design. Exact
ties have a deterministic candidate-id rule, which avoids run-to-run
ordering changes that could be mistaken for substantive differences.

For automated reports, preserve the full comparison table, not only
rank 1. Similar RMSE values, differences in bias, failed candidates and
neighborhood sensitivity often carry more scientific information than
the identity of a nominal winner.

## 1.0.0 communication bridge

Version 1.0.0 does not change the numerical meaning of the functions
developed in this focused vignette. It adds a communication layer around
their stored objects. After completing the workflow shown above, use
[`gs_table()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_table.md)
to extract authoritative tabular components,
[`gs_plot()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_plot.md)
to produce a class-aware figure, and
[`gs_report()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_report.md)
to create a methods/validation/limitations skeleton. These operations do
not refit the model. Display rounding is therefore separated from stored
precision.

For an auditable archive,
[`gs_reproducibility_bundle()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_reproducibility_bundle.md)
can save provenance, selected derived predictions, session information
and SHA-256 checksums. Raw or normalized field observations are excluded
by default and are included only when `include_data = TRUE` is stated
explicitly. This is useful when the analysis contains confidential farm
coordinates or other data that cannot accompany a public manuscript.
[`gs_tour()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_tour.md)
also links this topic to the package teaching grammar without running
computationally heavy optional backends by default.

The 1.0.0 release rule is consequently simple: **the fitted object is
authoritative; tables, figures, reports and bundles describe or preserve
that object rather than silently creating a different analysis.**

### Release 1.0 reporting note

When this workflow is used in a publication, retain the full-precision
object as the computational authority and create tables or figures only
afterward. Record the validation target, engine/version, support and
uncertainty semantics explicitly. A reproducibility bundle can preserve
derived products and provenance without including confidential raw
coordinates unless the analyst deliberately requests
`include_data = TRUE`.

Pebesma, Edzer J. 2004. “Multivariable Geostatistics in s: The Gstat
Package.” *Computers & Geosciences* 30 (7): 683–91.
<https://doi.org/10.1016/j.cageo.2004.03.012>.
