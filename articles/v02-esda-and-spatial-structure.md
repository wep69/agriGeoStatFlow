# agriGeoStatFlow: Exploratory Spatial Data Analysis and Spatial Structure

### Scope of this focused vignette

This focused vignette develops exploratory spatial data analysis as an
evidence-building stage. Histograms, QQ plots, local spatial summaries,
broad trends and semivariance clouds are interpreted together so that
modeling choices are consequences of observed structure rather than
automatic defaults.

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

## Part VII. Three agronomic examples of the same grammar

## 26. Soil fertility mapping

``` r

soil <- read.csv(system.file("extdata","agri_soil_grid.csv",package="agriGeoStatFlow"))
soil_sf <- gs_data(soil,"P_mg_dm3",coords=c("x","y"),crs=31985)

gs_validate_data(soil_sf,"P_mg_dm3")
gs_hist(soil_sf,"P_mg_dm3",bins=14)
emp_P <- gs_variogram(soil_sf,"P_mg_dm3",n_lags=12)
vf_P <- gs_fit_variogram(vgm_spec("Exp"),emp_P)
fit_P <- gs_fit(gs_spec(soil_sf,"P_mg_dm3",variogram=vf_P,neighborhood=nb(max_n=24)))
cv_P <- gs_cv(fit_P)
grid_P <- gs_prediction_grid(soil_sf,resolution=20)
map_P <- gs_predict(fit_P,grid_P)
se_P <- gs_predict(fit_P,grid_P,type="se")
```

The scientific conclusion should emphasize spatial pattern, predictive
performance and uncertainty, not simply map color classes.

## 27. Yield-monitor reconnaissance

``` r

y <- read.csv(system.file("extdata","agri_yield_field.csv",package="agriGeoStatFlow"))
y_sf <- gs_data(y,"yield_t_ha",coords=c("x","y"),crs=31985)

gs_trend(y_sf,"yield_t_ha",order=2)
gs_vario_cloud(y_sf,"yield_t_ha",direction=0)
gs_vario_cloud(y_sf,"yield_t_ha",direction=90)
```

The first question here is whether a broad trend should be represented
before interpreting short-range dependence. Version 0.2.0 can address
that diagnostic explicitly:
[`gs_detrend()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
removes a declared broad polynomial trend for structural analysis, while
universal kriging can include named covariates through the standard
[`gs_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
grammar. The choice must be justified by the process and validation, not
by map smoothness.

## 28. Salinity monitoring baseline

``` r

s <- read.csv(system.file("extdata","agri_salinity_points.csv",package="agriGeoStatFlow"))
s_sf <- gs_data(s,"EC_dS_m",coords=c("x","y"),crs=31985)

gs_voronoi(s_sf,"EC_dS_m",stat="iqr")
fit_ec_ok <- gs_interpolate(s_sf,"EC_dS_m",method="ok")
fit_ec_idw <- gs_interpolate(s_sf,"EC_dS_m",method="idw")
gs_compare(ok=fit_ec_ok,idw=fit_ec_idw)
```

A threshold map for salinity risk is a probability-prediction problem
rather than a relabelled point-estimate map. Version 0.3.0 provides
indicator and probability kriging for explicitly declared thresholds;
the reported column name preserves the cumulative direction `P(Z <= c)`.

## Part VIII. The 0.2.0 classical extension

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

For the concepts in `v02-esda-and-spatial-structure`, the practical
extension is to ask which parts belong to the mean structure and which
parts remain as residual dependence. A broad seasonal trend can be
represented in the mean while a space-time covariance still describes
local persistence around that trend. Likewise, an apparent spatial
pattern can change over time. Separate those scientific roles before
increasing covariance complexity.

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

### Connection to version 0.6.0: ESDA before spatial resampling

ESDA remains useful before selecting a spatial validation geometry.
Sampling clusters, directional trends and local outliers can make a
nominally regular k-fold split scientifically inappropriate. In version
0.6.0 the analyst can use the same maps and distance diagnostics to
choose a block size, a buffer radius or a coordinate-cluster design. The
choice should reflect the prediction target. A field map intended for
unsampled management zones usually needs stronger spatial separation
than interpolation among densely monitored neighboring points.
Resampling is therefore not an automatic afterthought. It is another
design decision informed by the observed spatial structure.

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

ESDA remains upstream of automated search. A candidate portfolio can
compare model families, but it cannot diagnose why a broad trend,
clustered design or isolated influential region appears in the data
unless those features are examined explicitly. In 0.9.0,
[`gs_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
should therefore be viewed as a controlled follow-up to the exploratory
questions in this vignette. Directional summaries can support an
anisotropy candidate, but an automatically proposed rotation does not
establish a physical process.

The automated ledger is especially useful for teaching because it
preserves failed and pruned candidates. Students can compare ESDA
expectations with what happens during fitting instead of seeing only a
winning model. If the anisotropic candidates fail or do not improve
spatial validation, the directional plots provide the context needed to
interpret that result.

[`gs_provenance()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
also records the analytical context without embedding the full
exploratory dataset. This makes it possible to archive a portfolio and
its software/data fingerprint while retaining plots and descriptive
summaries as separate, human-interpretable evidence.

A practical release audit should therefore save at least one ESDA
summary together with the automated portfolio. This creates a
human-readable check that the candidate set was motivated by visible
spatial features rather than assembled only because the software offered
those combinations.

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

Pebesma, Edzer J. 2004. “Multivariable Geostatistics in s: The Gstat
Package.” *Computers & Geosciences* 30 (7): 683–91.
<https://doi.org/10.1016/j.cageo.2004.03.012>.
