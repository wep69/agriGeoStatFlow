# agriGeoStatFlow: Transformations, Declustering and Detrending

### Scope of this focused vignette

This focused vignette addresses preprocessing decisions that can
materially change the spatial structure seen by a model. Transformations
are reversible and explicit, declustering changes representation through
weights rather than deletion, and detrending separates broad mean
structure from residual spatial dependence.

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

## Part II. Explore before modeling

## 7. Marginal distribution: useful, but not the whole spatial story

``` r

p_hist <- gs_hist(soil_sf, "pH", bins = 12)
p_hist
attr(p_hist, "gs_summary")
```

A histogram helps identify skew, heavy tails, unusual concentration of
observations and possible data-coding errors. It does not reveal whether
high and low values are spatially organized.

A normal QQ plot is another descriptive view:

``` r

gs_qq(soil_sf, "pH")
```

**Interpretation.** Deviations from a straight line may motivate further
inspection, especially for procedures relying on Gaussian assumptions or
transformations planned in later releases.

**Do not infer.** Ordinary kriging does not require the raw observations
to pass a normality test. Do not transform a scientifically meaningful
response merely to improve the appearance of a QQ plot.

## 8. Voronoi local summaries

``` r

vor <- gs_voronoi(
  soil_sf,
  "pH",
  stat = "mean",
  k = 6
)

attr(vor, "gs_plot")
```

The version 0.2.0 implementation summarizes local neighborhoods around
the sample sites for the Voronoi-style diagnostic and calculates the
selected local statistic over a nearest-site neighborhood. Available
summaries are mean, median, mode, standard deviation, IQR, entropy and a
standardized local cluster score.

Try local variability:

``` r

vor_sd <- gs_voronoi(soil_sf, "P_mg_dm3", stat = "sd")
attr(vor_sd, "gs_plot")
```

**Interpretation.** Local statistics help ask whether variability is
concentrated in parts of the sampled domain and whether a single global
summary is hiding local heterogeneity.

**Do not infer.** A visually distinct Voronoi region is not a
statistically confirmed management zone. The cells are a display of the
sample geometry and local summaries, not an inferential classification.

## 9. Broad directional trend

A variogram is intended to summarize spatial dependence after the mean
structure represented in the model has been considered. A strong broad
trend can therefore distort the interpretation of a raw variogram.

``` r

yield_sf <- gs_data(
  yield_pts,
  response = "yield_t_ha",
  coords = c("x", "y"),
  crs = 31985
)

trend <- gs_trend(
  yield_sf,
  "yield_t_ha",
  order = 2
)

trend@data
```

The `NS` projection uses the second coordinate and the `EW` projection
uses the first. The object retains fitted polynomial models for
inspection.

**Interpretation.** The purpose of this view is reconnaissance: ask
whether a broad deterministic mean pattern should be represented before
interpreting short-range stochastic dependence.

**Do not infer.** A polynomial trend fit is not evidence of a causal
north-south or east-west agronomic process. A slope may reflect soil,
topography, irrigation, management history or the synthetic construction
of a teaching dataset.

## 10. Semivariance cloud

The classical empirical semivariance contribution for observations at
locations `i` and `j` is

``` math
\gamma_{ij}=\frac{1}{2}\{z(s_i)-z(s_j)\}^2.
```

[`gs_vario_cloud()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
exposes these pairwise contributions before they are averaged into lag
bins:

``` r

cloud <- gs_vario_cloud(
  yield_sf,
  "yield_t_ha",
  cutoff = 250
)

head(cloud)
```

Directional filtering can be used for reconnaissance:

``` r

cloud_ew <- gs_vario_cloud(
  yield_sf,
  "yield_t_ha",
  direction = 0,
  cutoff = 250
)
```

A pairwise cloud often contains substantial scatter. That is normal:
each point represents two observations, not a smooth covariance
estimate.

**Interpretation.** Look for changes in the vertical spread as distance
increases, directional differences and isolated pairs with very large
squared differences.

**Do not infer.** A single extreme semivariance pair is not enough to
label either underlying observation an outlier. Trace the pair back to
the data and consider measurement, local discontinuity and scientific
context.

## 11. Assemble ESDA under one object

``` r

esda <- gs_esda(
  soil_sf,
  "pH",
  views = c("hist", "qq", "voronoi", "cloud", "trend")
)

names(esda@components)
```

Interactive linked views are optional:

``` r

esda_linked <- gs_esda(
  soil_sf,
  "pH",
  linked = TRUE
)
```

If `plotly` and `crosstalk` are not installed, the package returns the
static components and issues a warning rather than breaking the core
workflow.

## Part III. Variography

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

For the concepts in `v05-transformations-declustering-detrending`, the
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

### Connection to version 0.6.0: Preprocessing inside an uncertainty workflow

Transformations, declustering and detrending affect the scale on which
covariance is estimated, so they must be documented when simulation or
resampling is added. Version 0.6.0 does not silently reinterpret a
transformed response as if uncertainty were already on the original
scale. Likewise, detrending should be performed for a scientific reason
before fold construction and then represented consistently in the
refitted analysis. The current release keeps the stochastic gate
deliberately narrower than the full preprocessing API; unsupported
combinations fail instead of using an undocumented approximation.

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

Version 0.9.0 makes preprocessing leakage an explicit automation issue.
A fixed log transform can be applied consistently when the response is
positive, but NST learns an empirical mapping and automatically selected
Box-Cox learns a lambda. Estimating either from all observations before
spatial validation would allow held-out responses to influence
preprocessing.
[`gs_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
therefore prunes these data-fitted transformations during validated
search until fold-local fitting is implemented.

Declustering and detrending likewise remain explicit scientific
operations rather than hidden candidate-search steps. If a broad trend
is removed before automation, report that choice and archive the
detrended object or script. Do not allow a ranking algorithm to
alternate silently between different definitions of the response.

The provenance layer records transformation/model metadata available in
fitted objects, but a hash cannot explain why a transformation was
scientifically chosen. That rationale belongs in the analytical report
and should be linked to the exploratory evidence described here.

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
