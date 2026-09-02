# agriGeoStatFlow: Deterministic Interpolation and Classical Kriging

### Scope of this focused vignette

This focused vignette compares deterministic baselines with classical
covariance-based prediction. It covers IDW, polynomial and radial-basis
interpolation together with ordinary, simple, universal and block
kriging, preserving the assumptions that distinguish those methods
rather than presenting them as interchangeable map generators.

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

## Part IV. From specification to prediction

## 16. Why `gs_spec()` comes before `gs_fit()`

A model specification is an explicit record of what is intended. It is
useful in teaching, reproducibility, model comparison and later engine
swapping.

``` r

model_spec <- gs_spec(
  soil_sf,
  response = "pH",
  geometry = geom_2d(units = "m"),
  variogram = vfit,
  neighborhood = nb(
    radius = 300,
    min_n = 4L,
    max_n = 24
  ),
  engine = "gstat"
)
```

Nothing is fitted during
[`gs_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md).

``` r

fit_ok <- gs_fit(model_spec)
fit_ok@method
fit_ok@engine
fit_ok@variogram_fit@model
```

The native backend object is preserved inside `fit_ok@engine_fit`. The
package never pretends its wrapper is a replacement for the engine API.

## 17. Ordinary kriging

Ordinary kriging assumes an unknown constant local/global mean under the
fitted model and obtains a linear unbiased predictor whose weights
depend on the spatial covariance structure and neighborhood.

A one-call route is available for introductory work:

``` r

fit_ok_auto <- gs_interpolate(
  soil_sf,
  "pH",
  method = "ok",
  variogram = "auto",
  neighborhood = nb(max_n = 24)
)
```

The 0.2.0 automatic variogram route remains intentionally modest: it
evaluates spherical, exponential and Gaussian candidate fits and retains
the successful candidate with the lowest backend weighted SSE. This is
not empirical Bayesian kriging and it is not a substitute for examining
the empirical variogram.

**Interpretation.** Use the automatic route as a reproducible starting
point, then inspect the selected variogram and validation results.

**Do not infer.** The smallest variogram fitting SSE does not establish
that the model has the best predictive performance or the most
appropriate scientific interpretation.

## 18. IDW as a baseline

``` r

fit_idw <- gs_interpolate(
  soil_sf,
  "pH",
  method = "idw",
  idp = 2,
  neighborhood = nb(max_n = 24)
)
```

IDW is deterministic. Nearby observations receive higher weights
according to distance, but no fitted variogram is required.

**Interpretation.** IDW is useful as a baseline because it asks whether
explicit modeling of spatial covariance materially improves prediction
relative to a simple distance-weighted method.

**Do not infer.** The IDW path does not provide kriging variance or a
model-based prediction standard error. A smooth IDW surface is not a
quantified uncertainty analysis.

## 19. Construct the prediction grid

``` r

grid <- gs_prediction_grid(
  soil_sf,
  resolution = 20
)

grid
```

Alternatively control the number of cells:

``` r

grid_100 <- gs_prediction_grid(
  soil_sf,
  nx = 100,
  ny = 100
)
```

The grid is a `stars` object. This choice is deliberate: the package
does not create a competing raster model.

## 20. Predict values and uncertainty

``` r

pred <- gs_predict(
  fit_ok,
  grid,
  type = "prediction"
)

pred@data
```

Kriging standard error:

``` r

se <- gs_predict(
  fit_ok,
  grid,
  type = "se"
)

se@data
```

Point predictions are also supported:

``` r

new_sites <- sf::st_as_sf(
  data.frame(
    x = c(200100, 200250),
    y = c(9200100, 9200250)
  ),
  coords = c("x", "y"),
  crs = 31985
)

gs_predict(fit_ok, new_sites)
```

**Interpretation.** Prediction and prediction standard error answer
different questions. The first is a spatial estimate on the response
scale; the second describes model-based uncertainty under the fitted
geostatistical assumptions and sampling configuration.

**Do not infer.** Kriging SE is not total uncertainty about all sources
of agronomic variation. It does not automatically include measurement
bias, model-selection uncertainty, unknown support changes or future
temporal variability.

## Part V. Validate before interpreting the map

## Part VIII. The 0.2.0 classical extension

## 29. Why preprocessing and validation are explicit

Version 0.2.0 turns several decisions that are often buried inside ad
hoc scripts into inspectable objects. A transformation carries the
parameters needed to reverse it; declustering returns weights instead of
replacing values; detrending returns the fitted broad trend and
residuals; a validation partition carries its train/test assignment and
seed; and the underlying `gstat` fit remains available through
[`gs_engine_fit()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md).
The purpose is not simply to increase function count. It is to make the
sequence of scientific decisions auditable.

### 29.1 Reversible transformations

[`transform_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
declares `none`, `log`, `boxcox`, `arcsine` or `nst`. Box-Cox follows
the transformation family introduced by Box and Cox (1964). The
implementation estimates a profile-likelihood lambda when the user does
not supply one and records the fitted lambda in the returned
specification. Log and Box-Cox reject non-positive values rather than
adding an undocumented constant. Arcsine-square-root requires
proportions in the closed interval from zero to one. Normal-score
transformation records the empirical mapping required for inversion.

``` r

tr <- transform_spec("boxcox")
soil_bc <- gs_transform(soil_sf, "pH", tr)
tr_fitted <- attr(soil_bc, "agrigeostat_transform")
soil_back <- gs_transform(soil_bc, "pH", tr_fitted, inverse = TRUE)
```

The round trip is a software contract. Whether the transformed analysis
answers the agronomic question is a separate scientific decision. If
interpretation is required on the original pH scale, the reporting
workflow must state how predictions are back-transformed and whether
nonlinear back-transformation affects the desired estimand.

### 29.2 Declustering and detrending

Preferential sampling can over-represent a local domain.
[`gs_decluster()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
assigns normalized cell weights while retaining all observations. It
does not delete dense observations or pretend they were drawn under a
probability design.
[`gs_detrend()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
fits an explicitly declared first-, second- or third-order polynomial in
projected coordinates and returns both the broad trend and residuals.

``` r

dc <- gs_decluster(soil_sf, "pH", decluster(cell = 120))
dt <- gs_detrend(soil_sf, "pH", order = 2)
```

The distinction matters. Declustering addresses representation of
spatial sampling density; detrending addresses broad deterministic mean
structure. Neither operation automatically makes a covariance model
valid.

### 29.3 Deterministic interpolation baselines

The release exposes dedicated deterministic workflows so that
covariance-based prediction is compared against meaningful baselines.
[`gs_idw()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
wraps the established `gstat` IDW calculation;
[`gs_polynomial()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
supports global or local polynomials of order one through three;
[`gs_rbf()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
supports thin-plate, completely regularized, tension, multiquadric and
inverse-multiquadric radial basis functions. Thin-plate spline fitting
can delegate to `fields::Tps()`; the `fields` project documents
thin-plate spline regression and its radial-basis construction.

``` r

grid <- gs_prediction_grid(soil_sf, resolution = 20)
idw_map <- gs_idw(soil_sf, "pH", grid, power = 2)
poly_map <- gs_polynomial(soil_sf, "pH", grid, order = 2)
rbf_map <- gs_rbf(soil_sf, "pH", grid, kernel = "tps")
```

These methods do not become stochastic uncertainty models simply because
they produce smooth maps. Their role in this release is prediction and
comparison, not kriging standard errors.

### 29.4 Simple, ordinary, universal and block kriging

The central specification grammar now distinguishes the assumptions that
define the classical kriging families. Ordinary kriging estimates under
an unknown constant local mean; simple kriging requires the user to
supply the known mean; universal kriging requires named covariates
defining the mean structure; block kriging requires explicit block
dimensions. `gstat` remains the numerical backend, preserving direct
access to the fitted engine object.

``` r

fit_ok <- gs_spec(soil_sf, "pH", method = "ok") |> gs_fit()
fit_sk <- gs_spec(soil_sf, "pH", method = "sk", mean = mean(soil_sf$pH)) |> gs_fit()
fit_uk <- gs_spec(soil_sf, "pH", method = "uk", covariates = "clay_g_kg") |> gs_fit()
fit_blk <- gs_spec(soil_sf, "pH", method = "block", block = c(20, 20)) |> gs_fit()
```

The simple-kriging example is pedagogical: using the sample mean as
though it were a genuinely known population mean is not generally
justified. The API forces the mean to be supplied precisely so that this
assumption remains visible.

### 29.5 Independent validation without leakage

[`gs_subset()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
creates random or spatial train/test partitions. When a
`GeoStatPartition` is supplied to
[`gs_validate()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md),
the package rebuilds the fit from the training observations before
predicting the test sites. This is more important than reusing a
variogram estimated on all observations and merely withholding values
during the final prediction step.

``` r

parts <- gs_subset(soil_sf, p = 0.75, scheme = "spatial", seed = 260901)
val <- gs_validate(fit_ok, parts)
val@metrics
```

An explicitly supplied external test set is also allowed, but coordinate
overlap with the stored training observations is rejected. This
safeguard makes the validation target clear.

### 29.6 Version 0.3.0: sampling design and multivariate geostatistics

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

For the concepts in `v04-deterministic-and-classical-kriging`, the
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

### Connection to version 0.6.0: Prediction models under separated validation

A kriging surface can be numerically accurate under leave-one-out
validation while performing less well when the nearest observations are
withheld together. Version 0.6.0 makes that distinction visible through
blocked, clustered and buffered schemes. Ordinary, simple and universal
kriging are refitted inside each spatial fold. IDW can also be evaluated
under the same separated-support logic, but it still does not acquire a
kriging variance. Simulation is restricted to methods whose stochastic
model is explicitly represented by the fitted covariance; deterministic
interpolation is not given artificial simulation uncertainty.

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

The automation layer compares classical models only when their required
scientific inputs are available. Simple kriging candidates require a
supplied known mean, universal kriging requires declared covariates, and
block kriging requires block dimensions. IDW candidates are not
multiplied artificially across variogram families because the variogram
is not part of IDW. Redundant Cartesian-product combinations are
recorded as pruned.

This behavior helps preserve the distinctions developed in this
vignette. A model portfolio should not imply that OK, SK, UK, block
kriging and IDW differ only by a tuning label. They answer related but
different modeling questions and have different information
requirements.

When a final model is retained,
[`gs_provenance()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
can archive its engine, method, package version and data signature. If
an optional PyKrige benchmark is run later, that benchmark should be
reported separately with its Python environment and model-parameter
harmonization rather than silently replacing the R-native fit.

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

Box, George E. P., and David R. Cox. 1964. “An Analysis of
Transformations.” *Journal of the Royal Statistical Society: Series B
(Methodological)* 26 (2): 211–43.
<https://doi.org/10.1111/j.2517-6161.1964.tb00553.x>.

Pebesma, Edzer J. 2004. “Multivariable Geostatistics in s: The Gstat
Package.” *Computers & Geosciences* 30 (7): 683–91.
<https://doi.org/10.1016/j.cageo.2004.03.012>.
