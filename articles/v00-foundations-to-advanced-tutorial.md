# agriGeoStatFlow: From Spatial Support to Reproducible Geostatistical Workflows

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

Version 1.0.0 consolidates that foundation through spatial sampling
design, multivariate prediction, 3D soil workflows, x-y-time covariance,
dependence-aware cross-validation, Gaussian simulation, Bayesian
model-based geostatistics, Geo-Machine Learning, auditable automated
candidate search, engine discovery, optional Python interoperability,
publication-oriented output and reproducibility bundles. The release
freezes the planned public API at 100 functions. Different uncertainty
sources and computational engines remain semantically distinct.
Experimental disjunctive kriging and incompletely certified
cross-language adapters remain behind explicit numerical gates.

This staged design is pedagogically important. The package does not
encourage a user to begin with the most sophisticated engine. It
encourages the user to identify what the data and scientific question
require and to add complexity only when that complexity solves an
observed problem.

The nine teaching datasets shipped with 1.0.0 are frozen synthetic
fixtures. They were created with master seed `260901` and are useful for
software instruction, not for agronomic inference. Any numerical pattern
seen in those files is a teaching pattern, not field evidence.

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
18. distinguish probability sampling from calibration-oriented spatial
    design;
19. locate the function needed for a particular stage of the workflow;
    and
20. reproduce a complete 1.0.0 workflow from campaign design through
    spatial prediction, structured validation, uncertainty, model
    comparison, automation and provenance reporting;
21. distinguish automated candidate search from Empirical Bayesian
    Kriging;
22. inspect R and Python engine availability without attaching or
    silently substituting engines; and
23. archive an analysis fingerprint with
    [`gs_provenance()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
    without embedding raw observations.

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
| 16 | Communication, provenance and reproducibility | 0.9.0/1.0.0 | [`gs_provenance()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md), [`gs_table()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_table.md), [`gs_plot()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_plot.md), [`gs_report()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_report.md), bundles and tours |

Version 1.0.0 closes the modeling, interoperability, communication and
reproducibility loop. The 1.x series treats this public grammar as
stable: future work should preferentially improve numerical
certification, performance, documentation and engine coverage rather
than rename established concepts.

### 3.2 Inspect capabilities programmatically

``` r

library(agriGeoStatFlow)

gs_capabilities()
gs_blocks()
gs_blocks("variogram|validation")
gs_blocks(version = "0.3.0")
```

[`gs_capabilities()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
checks availability with
[`requireNamespace()`](https://rdrr.io/r/base/ns-load.html) and does not
attach optional packages. This matters on teaching computers and Windows
installations where the core package should remain usable even if
interactive or raster-interoperability extras are absent.

## 4. Frozen teaching datasets in version 1.0.0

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

## Part I. Start with spatial support

## 5. Coordinates are part of the scientific design

A geostatistical model uses spatial separation. Therefore, the meaning
and units of coordinates affect every empirical distance, lag bin, range
estimate, neighborhood and prediction. A column named `x` does not
guarantee that it is a projected east coordinate; a pair of longitude
and latitude values cannot simply be treated as metres.

Normalize the soil table:

``` r

soil_sf <- gs_data(
  soil,
  response = "pH",
  coords = c("x", "y"),
  crs = 31985
)

soil_sf
```

The original `x` and `y` columns are preserved as attributes while an
`sf` geometry is added. This is useful for auditing, export and engine
interoperability.

Explicitly validate the object:

``` r

validation <- gs_validate_data(
  soil_sf,
  response = "pH",
  strict = FALSE
)
validation@checks
```

A strict call converts any failed structural check into a structured
error:

``` r

gs_validate_data(soil_sf, "pH", strict = TRUE)
```

### 5.1 What is checked

For point `sf` data, the 0.2.0 validator asks whether the CRS exists,
geometry is POINT, coordinates are finite, sampling locations are unique
and the declared response is present and numeric. A duplicate coordinate
is not automatically an erroneous observation. It may represent repeated
measurement, compositing, instrument replication or true colocated
samples. The important point is that a variogram workflow must not
silently decide how those observations should be combined.

### 5.2 CRS safety

``` r

gs_crs_check(soil_sf)
```

If a geographic CRS is supplied, the default behavior is to stop:

``` r

soil_lonlat <- sf::st_transform(soil_sf, 4326)
gs_crs_check(soil_lonlat)
```

A user who knows the correct projected target CRS can request an
explicit transformation:

``` r

soil_projected <- gs_crs_check(
  soil_lonlat,
  target_crs = 31985,
  action = "transform"
)
```

**Interpretation.** This is not administrative metadata. It controls the
numeric distance scale used by the variogram and kriging neighborhood.

**Do not infer.** A successful CRS transformation does not prove that
the chosen projected CRS is scientifically appropriate for the study
area. That choice must come from geographic knowledge of the actual
data.

## 6. Declare the 2D geometry contract

``` r

g2 <- geom_2d(units = "m")
g2
```

The explicit `GeometrySpec` may seem redundant for ordinary 2D point
data, but it provides a stable contract for later extensions. Version
0.4.0 will need to distinguish depth-positive-down from
elevation-positive-up, so geometry cannot be an implicit side effect
hidden inside individual engines.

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

## 21. Leave-one-out cross-validation

``` r

cv_ok <- gs_cv(fit_ok)
cv_ok@metrics
head(cv_ok@predictions)
```

The validation contract reports four canonical metrics for classical
kriging fits:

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
maximum neighbors. The public specification also records ellipse and
sector metadata, and the adapter warns when richer settings cannot yet
be translated under the same semantics across every supported route.

This is preferable to silently pretending a requested sectorized search
was honored.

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

## Part VIII. Classical foundations and the 0.3.0 extension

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

Version 0.3.0 makes sampling an explicit part of the analysis grammar.
[`gs_inclusion_probs()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
converts ancillary covariates into bounded first-order inclusion
probabilities whose sum equals the requested sample size.
`gs_sample(method = "balanced")` delegates spatially balanced
probability sampling to the local pivotal method when `BalancedSampling`
is installed. `gs_sample(method = "clhs")` targets coverage of ancillary
covariate distributions and is labelled as a calibration design rather
than a probability sample. This distinction is carried in every
`GeoStatDesign` object because inferential consequences are not
interchangeable. Stevens and Olsen (2004), Grafström et al. (2012) and
Minasny and McBratney (2006) provide the methodological foundations for
these design families.

The release also makes multivariate spatial structure explicit.
[`gs_cross_variogram()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
estimates direct and cross-variograms from paired variables.
[`gs_lmc()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
delegates LMC fitting to
[`gstat::fit.lmc()`](https://r-spatial.github.io/gstat/reference/fit.lmc.html)
and then inspects the eigenvalues of the coregionalization matrices, so
an inadmissible covariance system cannot be accepted silently.
[`gs_interpolate_multi()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
uses the fitted LMC for cokriging while preserving the primary variable
in the common prediction contract.

Threshold-oriented prediction is separated from continuous-value
prediction.
[`gs_indicator()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
creates one indicator model per threshold and applies an order-relation
correction across predicted cumulative probabilities.
[`gs_probability()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
combines the original response and a threshold indicator under a
bivariate LMC.
[`gs_disjunctive()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
contains the Hermite-factor construction described by Ortiz et al.
(2005), but it is intentionally blocked by default in this source
candidate because an independent numerical certification cannot be
executed without R in the build environment. Users can enable it only
for the local validation protocol. This is a scientific release gate,
not a missing feature disguised as success.

The package will label probability designs separately from
calibration-oriented designs so that cLHS sites are not accidentally
reported as probability samples.

### 29.7 Version 0.4.0: soil geostatistics in three dimensions

The 3D release adds an explicit vertical-axis contract, depth
standardization, azimuth/dip directional variography, full 3D anisotropy
safeguards, voxel grids, slices, sections and NetCDF export. The primary
agronomic application is soil properties observed across profiles and
depths.

### 29.8 Version 0.5.0: space-time

The space-time family will build on the established `gstat` framework
described by Gräler et al. (2016) while retaining the same package
grammar. Time will be a declared dimension rather than an informal extra
coordinate.

### 29.9 Versions 0.6.0 to 0.8.0: uncertainty, Bayes and geo-ML

Conditional simulation, spatial resampling, bootstrap, Bayesian SPDE/GP
engines and spatial machine learning will be introduced only with
method-appropriate validation. Bayesian models will not be tested by
requiring pointwise identity with a frequentist kriging engine;
simulation calibration and predictive checks are more appropriate.

### 29.10 Version 0.9.0: automation and Python

Automation will return the full portfolio of attempted candidates,
failures and diagnostics. It will not be described as empirical Bayesian
kriging merely because it automates model search. Python engines will
remain explicit opt-ins and package loading must never depend on Python.

### 29.11 Version 1.0.0: consolidated scientific release

The final planned release freezes the API, consolidates publication
outputs, provenance, reproducibility bundles, all vignettes and
cross-version numerical gates.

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

For version 0.3.0, the recommended reading order is:

1.  `v01-data-geometry-crs-units.Rmd`;
2.  `v02-esda-and-spatial-structure.Rmd`;
3.  `v03-variography-basic-to-advanced.Rmd`;
4.  `v04-deterministic-and-classical-kriging.Rmd`;
5.  `v05-transformations-declustering-detrending.Rmd`;
6.  `v06-validation-comparison-neighborhoods.Rmd`;
7.  `v07-spatial-sampling-design.Rmd`;
8.  `v08-multivariate-advanced-kriging.Rmd`;
9.  `v98-api-example-catalog.Rmd`.

Later focused vignettes are added only when their corresponding source
modules are implemented.

## Appendix A. Complete 0.3.0 public-function registry

| \# | Function | Role |
|---:|----|----|
| 1 | [`gs_capabilities()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | engine/module availability |
| 2 | [`gs_blocks()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | pedagogical/API registry |
| 3 | [`gs_data()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | spatial normalization |
| 4 | [`gs_validate_data()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | structural validation |
| 5 | [`gs_crs_check()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | CRS safety |
| 6 | [`geom_2d()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | 2D geometry contract |
| 7 | [`gs_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | model specification |
| 8 | [`vgm_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | variogram model specification |
| 9 | [`nb()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | search neighborhood |
| 10 | [`aniso()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | 2D anisotropy |
| 11 | [`gs_esda()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | ESDA collection |
| 12 | [`gs_hist()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | distribution summary |
| 13 | [`gs_qq()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | QQ analysis |
| 14 | [`gs_voronoi()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | local-statistic tessellation |
| 15 | [`gs_trend()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | broad trend reconnaissance |
| 16 | [`gs_vario_cloud()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | pairwise semivariance cloud |
| 17 | [`gs_variogram()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | empirical variogram |
| 18 | [`gs_fit_variogram()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | variogram fitting |
| 19 | [`gs_fit()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | engine fit |
| 20 | [`gs_predict()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | prediction/SE |
| 21 | [`gs_interpolate()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | introductory one-call fit |
| 22 | [`gs_cv()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | LOOCV |
| 23 | [`gs_compare()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | common comparison table |
| 24 | [`gs_diagnostics()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | diagnostic evidence |
| 25 | [`gs_prediction_grid()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | regular `stars` support |
| 26 | [`transform_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | response-transformation specification |
| 27 | [`nst_options()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | normal-score options |
| 28 | [`gs_transform()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | forward/inverse response transformation |
| 29 | [`decluster()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | cell-declustering specification |
| 30 | [`gs_decluster()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | cell weights and diagnostics |
| 31 | [`gs_detrend()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | broad polynomial trend separation |
| 32 | [`meas_error()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | measurement-error specification |
| 33 | [`gs_idw()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | dedicated IDW prediction |
| 34 | [`gs_polynomial()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | global/local polynomial prediction |
| 35 | [`gs_rbf()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | radial-basis interpolation |
| 36 | [`gs_validate()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | withheld/external validation |
| 37 | [`gs_subset()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | train/test partitioning |
| 38 | [`gs_engine_fit()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | raw backend extraction |
| 39 | [`sampling_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | sampling-design declaration |
| 40 | [`gs_inclusion_probs()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | prescribed inclusion probabilities |
| 41 | [`gs_sample()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | spatial sampling design |
| 42 | [`gs_balance()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | design spread diagnostics |
| 43 | [`gs_partition()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | compact spatial partitions |
| 44 | [`gs_next_campaign()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | uncertainty-targeted infill design |
| 45 | [`gs_cross_variogram()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | direct/cross variography |
| 46 | [`gs_lmc()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | admissible linear model of coregionalization |
| 47 | [`gs_interpolate_multi()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | cokriging fit |
| 48 | [`gs_indicator()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | multi-threshold indicator kriging |
| 49 | [`gs_probability()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | single-threshold probability kriging |
| 50 | [`gs_disjunctive()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | gated bi-Gaussian DK validation route |
| 51 | [`gs_check_bivariate()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | bivariate-Gaussian screening |

## Appendix B. One starter script

``` r

library(agriGeoStatFlow)

soil <- read.csv(system.file(
  "extdata", "agri_soil_grid.csv",
  package = "agriGeoStatFlow"
))

soil_sf <- gs_data(
  soil,
  "pH",
  coords = c("x", "y"),
  crs = 31985
)

gs_validate_data(soil_sf, "pH")
gs_hist(soil_sf, "pH", bins = 12)
gs_qq(soil_sf, "pH")

emp <- gs_variogram(
  soil_sf,
  "pH",
  n_lags = 12
)

vf <- gs_fit_variogram(
  vgm_spec("Sph"),
  emp
)

fit <- gs_fit(
  gs_spec(
    soil_sf,
    "pH",
    variogram = vf,
    neighborhood = nb(max_n = 24)
  )
)

cv <- gs_cv(fit)
print(cv@metrics)

grid <- gs_prediction_grid(
  soil_sf,
  resolution = 20
)

pred <- gs_predict(fit, grid)
se <- gs_predict(fit, grid, type = "se")

print(pred@data)
print(se@data)
```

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

## Appendix E. Reproducibility in 0.6.0

Version 0.6.0 contains deterministic analyses, stochastic sampling
algorithms, simulation and resampling, so a random seed is not central
to ordinary kriging, IDW or the empirical variogram. Nevertheless, the
package records a seed field in the fit provenance so that the object
contract does not change when later stochastic methods are introduced.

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

## Final perspective

The most important contribution of a geostatistical workflow is not a
colored raster. It is a defensible chain of reasoning from sampled
support to spatial structure, model assumptions, validation, prediction
and uncertainty.

For a beginner, the recommended 0.6.0 sequence is:

**data -\> CRS/support validation -\> ESDA -\> empirical variogram -\>
fitted variogram -\> model specification -\> fit -\> LOOCV -\>
prediction -\> uncertainty -\> interpretation.**

For an experienced analyst, the same sequence remains useful because
each object is inspectable and the raw `gstat` fit is preserved. The
package adds structure without taking numerical ownership away from the
underlying engine.

As later releases introduce sampling design, 3D soil profiles,
space-time covariance, conditional simulation, Bayesian inference and
geo-machine learning, the same principle remains unchanged: add a method
because it answers a scientific need that is present in the data and
design, validate it using a method-appropriate contract, and communicate
what the result does and does not support.

## Part XI. Spatiotemporal geostatistics in version 0.5.0

### 41. Why time must enter the support explicitly

Agronomic monitoring often revisits the same field, sensor network or
management zone. Soil moisture, electrical conductivity, temperature,
disease incidence, pest abundance and crop status therefore contain two
forms of proximity: locations can be close in space and observations can
be close in time. Treating repeated maps as independent 2D problems
discards part of that structure. Treating time as only another
regression covariate can also be inadequate when residual dependence
persists after the mean trend is modelled.

Version 0.5.0 adds an explicit x-y-time workflow. The release does not
change the earlier rule that spatial support and CRS must be inspected
before fitting a model. It adds one more rule: **declare the temporal
support and its unit before calculating a space-time variogram.**

``` r

mon <- gs_data(
  "agri_irrigation_monitoring",
  response = "soil_moisture_pct",
  coords = c("x", "y"),
  crs = 31985
)

st <- st_spec(
  date,
  units = "days",
  regular = TRUE
)
```

The teaching dataset is synthetic and frozen. It represents repeated
measurements from fixed irrigation-monitoring sites. It should be used
to learn the workflow, not to support empirical claims about a real
field.

### 42. Empirical space-time variography

``` r

emp_st <- gs_variogram_st(
  mon,
  soil_moisture_pct,
  st = st,
  temporal_lags = 0:8
)

emp_st
```

The empirical object carries spatial lag, temporal lag, pair count and
semivariance information. Interpretation should ask whether dependence
decays primarily with spatial separation, temporal separation, or both.
A dense variogram surface is not automatically evidence that a complex
covariance family is estimable. Pair support across lag combinations
remains part of the diagnostic.

### 43. Covariance families as scientific hypotheses

The covariance families exposed by
[`st_cov()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
correspond to different assumptions about how space and time interact. A
separable model represents the joint structure through spatial and
temporal components combined under a separability assumption.
Product-sum allows an additional interaction. Metric models rescale
temporal lag into a spatial metric using `st_ani`. Sum-metric and
simple-sum-metric combine marginal and joint components.

``` r

cov_sep <- st_cov(
  model = "separable",
  space = vgm_spec("Exp", psill = 1, range = 250),
  time  = vgm_spec("Exp", psill = 1, range = 3),
  sill = 18
)

fit_st <- gs_fit_st(
  emp_st,
  covariance = cov_sep
)
```

Do not choose a family because its name sounds more flexible. Compare
candidates that correspond to plausible dependence processes, inspect
fitted structure and evaluate prediction. The temporal unit remains
attached to the model so that three days cannot later be mistaken for
three hours or three weeks.

### 44. Prediction through time

``` r

times <- seq(
  min(as.POSIXct(mon$date, tz = "UTC")),
  max(as.POSIXct(mon$date, tz = "UTC")),
  by = "14 days"
)

grid_st <- gs_temporal_grid(
  mon,
  times = times
)

pred_st <- gs_predict_st(
  fit_st,
  grid_st
)

se_st <- gs_predict_st(
  fit_st,
  grid_st,
  type = "se"
)
```

The output is a `stars` product whose `time` dimension is preserved. A
map from one date is therefore a slice through an explicit space-time
object rather than an unrelated raster. Prediction standard error should
accompany the predicted response when decisions depend on uncertain
field regions.

### 45. Limits of the 0.5.0 release

This release is intentionally narrower than the complete package
roadmap. It implements x-y-time point-referenced geostatistics through
the `gstat-st` backend. It does not claim block space-time kriging,
conditional space-time simulation, Bayesian space-time inference or full
x-y-z-time soil monitoring. Those capabilities require separate
numerical contracts. The package reports this boundary rather than
silently mapping an unsupported request to a different method.

A suitable 0.5.0 workflow is therefore:

**design and support -\> CRS -\> time unit -\> empirical space-time
variogram -\> defensible covariance family -\> fit -\> prediction -\>
uncertainty -\> comparison and reporting.**

The same scientific principle used throughout the package remains
unchanged. Complexity is justified when it represents dependence that
matters to the research question and is supported by the observed
design.

## Part XII. Spatial resampling, simulation and uncertainty in version 0.6.0

Version 0.6.0 adds a final question before a spatial map is interpreted:
**how would the conclusion change if prediction were evaluated at
genuinely separated locations, or if the fitted spatial process were
repeatedly simulated and refitted?** Random observation-level
cross-validation can be optimistic when nearby observations remain in
both training and test sets. The new `SpatialCVSpec` objects therefore
describe blocks, coordinate clusters, buffers, and
leave-location-and-time-out targets.
[`gs_cv()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
refits the variogram and model inside each training fold rather than
carrying a full-data variogram into the holdout calculation.

``` r

cv_space <- gs_cv(
  fit_ok,
  scheme = spcv_blocks(k = 5, buffer = 50),
  seed = 260901
)

sims <- gs_simulate(
  fit_ok,
  grid,
  nsim = 100,
  conditional = TRUE,
  seed = 260901
)

unc <- gs_uncertainty(sims, type = "interval", level = 0.90)
```

These outputs should not be merged into one generic confidence map.
Kriging standard error is conditional on the fitted covariance model.
Conditional simulations describe field realizations compatible with
observations and the fitted model. The restricted unconditional
simulator supports parametric experiments. Bootstrap products add
refitting variability under explicitly named schemes. Their assumptions
differ, so their labels remain part of the object contract and of any
defensible report.

## 31. Bayesian model-based geostatistics in version 0.7.0

Version 0.7.0 adds a Bayesian branch without replacing the design,
geometry, validation, and uncertainty logic established earlier. A
Bayesian workflow begins by declaring the likelihood, covariates, latent
spatial process and prior intent. It then chooses a computational
representation such as an SPDE mesh or an HSGP basis.
[`prior_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
stores common scientific intent,
[`mesh_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
creates an auditable mesh proposal, and
[`gs_bayes()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
delegates fitting to an explicit engine. The common interface never
labels INLA diagnostics as MCMC diagnostics and restricts PSIS-LOO to
fits with compatible pointwise log likelihoods.

The recommended sequence is:

**spatial support -\> likelihood and estimand -\> priors -\> mesh or
basis -\> fit -\> computational diagnostics -\> posterior predictive
checks -\> prediction -\> spatial validation -\> reporting.**

For an agronomic application, the analyst should report the prior range
in coordinate units, the source and scale of prior information, mesh or
basis sensitivity, convergence or approximation diagnostics, posterior
predictive behavior, and the difference between latent-process
uncertainty and posterior predictive uncertainty. The focused Bayesian
vignette develops this sequence using SOC, soil-borne disease, canopy
temperature, and repeated soil-moisture monitoring.

## Part XIV. Geo-Machine Learning and residual spatial structure

### 43. Why machine learning enters after design, validation, and geostatistics

Spatial machine learning is useful when the response depends nonlinearly
on several environmental covariates and the main scientific target is
prediction. It does not remove the need to understand the sampling
design, the spatial support, or dependence among observations. In
`agriGeoStatFlow`, the 0.8.0 route therefore reuses the spatial
resampling objects introduced earlier rather than starting from random
cross-validation.

``` r

ml_dat <- gs_data(
  "agri_ml_mapping",
  response = "yield_t_ha",
  coords = c("x", "y"),
  crs = 31985
)

fit_ml <- gs_ml(
  ml_dat,
  yield_t_ha,
  predictors = c(
    "ndvi", "elevation_m", "slope_deg",
    "EC_dS_m", "clay_g_kg", "soil_moisture_pct"
  ),
  learner = ml_ranger(
    num_trees = 1000L,
    quantiles = c(.05, .5, .95)
  ),
  resampling = spcv_blocks(k = 5),
  seed = 260901
)
```

The fitted object stores the final `ranger` model and the out-of-fold
predictions from the declared spatial resampling. Those predictions are
used for performance summaries and can also be used to construct
cross-fitted residuals.

### 44. Quantile random forests are not kriging standard errors

The QRF route estimates conditional quantiles of the response
distribution. For example, `.05`, `.50`, and `.95` describe the learned
conditional distribution under the fitted predictor relationships. They
do not have the same statistical meaning as a kriging standard error.
The package therefore reports them through `type = "quantile"` rather
than converting their spread into a column labelled `se`.

``` r

qrf <- gs_predict(
  fit_ml,
  ml_dat[1:10, ],
  type = "quantile",
  quantiles = c(.05, .50, .95)
)
```

### 45. Residual kriging as a diagnostic composition

A flexible ML mean function can still leave spatially structured
residuals.
[`gs_residual_kriging()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md)
uses out-of-fold residuals by default. This is important because
in-sample random-forest residuals can be artificially small and can hide
the residual spatial signal that matters for transfer to new locations.

``` r

fit_rk <- gs_residual_kriging(
  fit_ml,
  crossfit = TRUE
)
```

Prediction is the ML mean plus the kriged residual component. The
reported residual-kriging standard error belongs only to the residual
geostatistical component. Version 0.8.0 does not present it as total
uncertainty of the hybrid prediction.

### 46. Area of Applicability

Spatial mapping frequently predicts to environments that differ from the
training sample.
[`gs_aoa()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md)
uses the CAST Dissimilarity Index and Area of Applicability logic with
the predictor set, variable-importance weights, and spatial folds
retained by
[`gs_ml()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md).
A location outside the AOA is not automatically biologically impossible.
It means that the cross-validation error estimated for the trained model
should not be assumed to transfer there without additional evidence.

``` r

if (requireNamespace("CAST", quietly = TRUE)) {
  aoa <- gs_aoa(
    fit_ml,
    ml_dat
  )
}
```

### 47. Interpretation is not causality

[`gs_explain()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md)
can report permutation importance and numerical PDP or ALE summaries.
These tools help describe how the fitted model uses predictors. They do
not identify causal effects, remove confounding, or prove that a
variable is agronomically controlling the response. Spatially structured
predictors can share information, and variable importance can be
redistributed among correlated covariates.

``` r

importance <- gs_explain(
  fit_ml,
  method = "permutation"
)
```

The recommended sequence is therefore: define the prediction target,
audit design and covariate support, use spatial resampling, tune only
within that spatial framework, inspect residual spatial structure,
report conditional quantiles where relevant, delineate the AOA, and
present model explanations with their inferential limits.

## Part XV. Auditable automation, interoperability and provenance in version 0.9.0

### 48. Automation comes after validation

Version 0.9.0 does not replace variography, diagnostics, or spatial
validation with a single automatic command.
[`auto_search()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
declares a bounded model space and
[`gs_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
turns that specification into an auditable candidate ledger. Every
candidate retains its transformation, variogram family, anisotropy
state, method, engine, status and reason when it is pruned or fails.
Comparable candidates reuse the same validation specification and seed.
This makes the automated search interpretable as a reproducible modeling
experiment rather than an opaque optimizer.

``` r

search09 <- auto_search(
  transforms = c("none", "log"),
  models = c("Sph", "Exp", "Mat"),
  anisotropy = c(FALSE, TRUE),
  methods = "ok",
  max_candidates = 20
)

portfolio09 <- gs_auto(
  soil_sf, P_mg_dm3,
  search = search09,
  resampling = spcv_blocks(k = 5, buffer = 50),
  criterion = "rmse",
  seed = 260901
)
```

Transformations that estimate a mapping from all observed responses,
specifically NST and automatically estimated Box-Cox in this release,
are pruned during validated automated search until fold-local
transformation fitting is available. This is a leakage safeguard, not a
claim that those transformations are scientifically inferior.

### 49. Ranking remains inspectable

[`gs_rank_models()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
can combine lower-is-better validation criteria through normalized
weights and can mark a Pareto frontier. The ranking table remains a
summary of stored validation evidence. Exact score ties use candidate
identifier as a deterministic tie break. A methods section should report
the search definition, validation design, pruning/failure counts and
ranking criteria rather than reporting only a winning row.

### 50. Python is an optional bridge, not a hidden dependency

[`geostat_engines()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
describes R and Python engines and their declared capabilities.
[`gs_py_status()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
and
[`gs_py_install()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
are explicit opt-in helpers. Loading `agriGeoStatFlow` does not import
Python, create an environment or replace a native R backend. Version
0.9.0 distinguishes discovery, environment management, numeric
round-trip, adapter construction and numerical equivalence as separate
validation levels.

### 51. Provenance closes the analytical loop

[`gs_provenance()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
extracts package/R/engine metadata and a SHA-256 fingerprint of
normalized metadata plus a data signature. Raw field observations are
not embedded in the provenance object. A hash supports change detection
and release auditability, but it is not a substitute for the original
data, scripts, numerical tests or scientific validation.

The focused 0.9.0 vignette develops automation, Python interoperability,
engine registry semantics, leakage safeguards, ranking, cross-language
validation and provenance in detail.

## Part X. Consolidated 1.0.0 communication and reproducibility

## 52. Communication is part of the scientific workflow

A spatial analysis is not finished when a model object exists. A reader
needs to know which support was analyzed, which engine performed the
numerical fit, how predictive performance was assessed, what type of
uncertainty is shown, and where the analysis is reliable. Version 1.0.0
therefore adds communication functions only after the modeling and
validation layers are already established.

``` r

cv <- gs_cv(fit)

gs_table(cv, component = "metrics", format = "markdown")
gs_plot(cv, type = "observed_predicted")
gs_report(cv, "soil_mapping.md")
```

These functions consume stored results. They do not refit a variogram,
recompute a Bayesian posterior, rerun a forest, or change a candidate
ranking. The authoritative numeric object remains the source of truth;
presentation is a view over that object. This is particularly important
when a rounded value is printed in a paper. Rounding for display must
never replace the full-precision estimate stored in the analysis object.

## 53. Reproducibility bundles use explicit inclusion rules

``` r

gs_reproducibility_bundle(
  cv,
  path = "soil_mapping_bundle",
  include_data = FALSE,
  include_predictions = TRUE
)
```

The default deliberately excludes raw or normalized field observations.
A bundle contains provenance, selected derived products when present,
session metadata and file-level SHA-256 hashes. Raw data enter only
through `include_data = TRUE`. This matters when farm coordinates,
producer information, commercial field trials or other confidential
observations cannot be distributed with a manuscript. A cryptographic
digest detects whether a file has changed; it does not make a private
dataset public or replace data-governance obligations. The design
follows the general reproducibility principles emphasized by Sandve et
al. (2013) and Wilson et al. (2017): record how results were produced,
preserve software context, record randomness and keep derived products
connected to their computational source.

## 54. Guided tours preserve the analysis grammar

[`gs_tour()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_tour.md)
provides six paths: soil mapping, sampling, 3D soil, spatiotemporal
analysis, Bayesian geostatistics and Geo-Machine Learning. `run = FALSE`
returns only the ordered learning sequence. `run = TRUE` creates a
lightweight deterministic artifact from a frozen teaching dataset and
still avoids expensive optional fits. A teaching tour therefore
demonstrates workflow order without silently replacing the focused
vignettes or presenting simulated data as field evidence.

The 1.0.0 release closes with the same principle with which this
tutorial began: **declare support, make modeling decisions visible,
validate before interpretation, preserve uncertainty semantics, and
connect every published result to an auditable computational object.**

Box, George E. P., and David R. Cox. 1964. “An Analysis of
Transformations.” *Journal of the Royal Statistical Society: Series B
(Methodological)* 26 (2): 211–43.
<https://doi.org/10.1111/j.2517-6161.1964.tb00553.x>.

Grafström, Anton, Niklas L. P. Lundström, and Lina Schelin. 2012.
“Spatially Balanced Sampling Through the Pivotal Method.” *Biometrics*
68 (2): 514–20. <https://doi.org/10.1111/j.1541-0420.2011.01699.x>.

Gräler, Benedikt, Edzer Pebesma, and Gerard Heuvelink. 2016.
“Spatio-Temporal Interpolation Using Gstat.” *The R Journal* 8 (1):
204–18. <https://doi.org/10.32614/RJ-2016-014>.

Minasny, Budiman, and Alex B. McBratney. 2006. “A Conditioned Latin
Hypercube Method for Sampling in the Presence of Ancillary Information.”
*Computers & Geosciences* 32 (9): 1378–88.
<https://doi.org/10.1016/j.cageo.2005.12.009>.

Ortiz, Julián M., Bora Oz, and Clayton V. Deutsch. 2005. “A Step by Step
Guide to Bi-Gaussian Disjunctive Kriging.” In *Geostatistics Banff
2004*, vol. 2. Springer.
<https://doi.org/10.1007/978-1-4020-3610-1_114>.

Pebesma, Edzer J. 2004. “Multivariable Geostatistics in s: The Gstat
Package.” *Computers & Geosciences* 30 (7): 683–91.
<https://doi.org/10.1016/j.cageo.2004.03.012>.

Sandve, Geir Kjetil, Anton Nekrutenko, James Taylor, and Eivind Hovig.
2013. “Ten Simple Rules for Reproducible Computational Research.” *PLOS
Computational Biology* 9 (10): e1003285.
<https://doi.org/10.1371/journal.pcbi.1003285>.

Stevens, Don L., and Anthony R. Olsen. 2004. “Spatially Balanced
Sampling of Natural Resources.” *Journal of the American Statistical
Association* 99 (465): 262–78.
<https://doi.org/10.1198/016214504000000250>.

Wilson, Greg, Jennifer Bryan, Karen Cranston, Justin Kitzes, Lex
Nederbragt, and Tracy K. Teal. 2017. “Good Enough Practices in
Scientific Computing.” *PLOS Computational Biology* 13 (6): e1005510.
<https://doi.org/10.1371/journal.pcbi.1005510>.
