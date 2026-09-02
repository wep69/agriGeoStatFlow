# Spatiotemporal Geostatistics for Agricultural Monitoring

## 1. Purpose

This vignette introduces the version 0.5.0 x-y-time workflow in
`agriGeoStatFlow`. It is intended for agricultural monitoring problems
where repeated observations are collected over a spatial network,
including soil moisture, salinity, temperature, crop status, disease
intensity and pest surveillance.

The central rule is simple: **time is part of the sampling support and
must be declared with the same care as spatial coordinates.** A
space-time covariance model cannot be interpreted correctly if the time
unit is unknown.

The examples use the frozen synthetic dataset
`agri_irrigation_monitoring`. The values are simulated for instruction
and are not field evidence.

## 2. Learning objectives

After completing the vignette, the reader should be able to:

1.  distinguish repeated spatial monitoring from a collection of
    independent maps;
2.  declare a time axis and explicit temporal units with
    [`st_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md);
3.  construct an empirical space-time variogram with
    [`gs_variogram_st()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md);
4.  understand the assumptions represented by separable, product-sum,
    metric, sum-metric and simple-sum-metric covariance families;
5.  fit a space-time covariance model through the `gstat-st` adapter;
6.  construct an x-y-time prediction grid;
7.  predict both response and standard error while preserving the time
    dimension;
8.  identify duplicate space-time keys and incompatible support before
    fitting;
9.  interpret space-time anisotropy in units that can be reported
    scientifically;
10. recognize the functionality deliberately left outside version 0.5.0.

## 3. Load and inspect the monitoring data

``` r

library(agriGeoStatFlow)

mon <- gs_data(
  "agri_irrigation_monitoring",
  response = "soil_moisture_pct",
  coords = c("x", "y"),
  crs = 31985
)

mon
```

Each record represents one sensor location at one observation date. The
same spatial location therefore occurs repeatedly, but the complete
x-y-time key should remain unique. Replication at an identical site and
time must be handled explicitly before geostatistical fitting because
otherwise the process support is ambiguous.

## 4. Declare time before calculating dependence

``` r

st <- st_spec(
  date,
  units = "days",
  regular = TRUE
)

st
```

The `units` argument is mandatory in version 0.5.0. This is stricter
than allowing the backend to assume a default. The reason is scientific
rather than cosmetic: a space-time anisotropy of 100 means 100 spatial
coordinate units per one declared temporal unit. If the field
coordinates are metres and the time unit is days, the parameter has
units metres per day.

`regular = TRUE` records the intended scheduling pattern. It does not
fabricate missing visits or convert an irregular dataset into a regular
one.

## 5. Empirical space-time variography

``` r

emp_st <- gs_variogram_st(
  mon,
  soil_moisture_pct,
  st = st,
  temporal_lags = 0:8
)

emp_st
```

A space-time empirical variogram groups pairs by both spatial and
temporal separation. Interpretation requires attention to pair counts. A
cell of the variogram surface with very few pairs is weak evidence, even
if its semivariance is visually extreme.

Useful questions are: does dependence decay faster over days than over
distance, are temporal changes similar at short and long spatial lags,
and does the pattern suggest an interaction that a purely separable
representation would miss?

## 6. Covariance families

### 6.1 Separable

A separable model combines spatial and temporal components under a
restrictive but interpretable assumption. It is often a useful baseline.

``` r

cov_sep <- st_cov(
  model = "separable",
  space = vgm_spec("Exp", psill = 1, range = 250),
  time  = vgm_spec("Exp", psill = 1, range = 3),
  sill = 18
)
```

The marginal variogram components are normalized within the separable
construction and the overall sill is supplied separately.

### 6.2 Product-sum

``` r

cov_ps <- st_cov(
  model = "product_sum",
  space = vgm_spec("Exp", psill = 8, range = 250),
  time  = vgm_spec("Exp", psill = 6, range = 3),
  k = 0.05
)
```

The product-sum family introduces an interaction weight. It should not
be used only because it is more flexible. The interaction must be
numerically estimable and relevant to the observed dependence.

### 6.3 Metric and sum-metric

Metric families convert temporal lag to an equivalent spatial separation
through `st_ani`.

``` r

cov_metric <- st_cov(
  model = "metric",
  joint = vgm_spec("Exp", psill = 18, range = 500),
  st_ani = 120
)
```

With metre spatial coordinates and `units = "days"`, `st_ani = 120` is
interpreted as 120 metres per day. This is a scaling device for the
covariance metric, not a literal physical velocity unless the scientific
process justifies that interpretation.

``` r

cov_sum <- st_cov(
  model = "sum_metric",
  space = vgm_spec("Exp", psill = 6, range = 250),
  time  = vgm_spec("Exp", psill = 5, range = 3),
  joint = vgm_spec("Exp", psill = 8, range = 500),
  st_ani = 120
)
```

The simple-sum-metric model additionally carries a joint nugget.

## 7. Fit the space-time model

``` r

fit_st <- gs_fit_st(
  emp_st,
  covariance = cov_sep,
  fit_method = 6
)

fit_st
```

[`gs_fit_st()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
preserves the fitted `StVariogramModel` inside the `GeoStatFit`. The
package-level object records the declared time unit, model family,
engine version and fitting method. The backend object remains available
for engine-specific inspection.

A successful numerical fit is not by itself proof of a scientifically
adequate covariance. Check the empirical variogram, fitted structure,
parameter plausibility and predictive behavior. Flat directions or
parameters pinned near boundaries can indicate that the data do not
support the requested complexity.

## 8. Prediction grid through time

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

grid_st
```

The output has x, y and time dimensions. Spatial resolution and temporal
resolution should reflect the purpose of the map and the support of the
observations. Smaller grid cells and shorter time steps create denser
output, not additional information.

## 9. Prediction and standard error

``` r

pred <- gs_predict_st(
  fit_st,
  grid_st,
  type = "prediction"
)

se <- gs_predict_st(
  fit_st,
  grid_st,
  type = "se"
)
```

Prediction uncertainty should be shown when the product supports
management decisions. A predicted soil-moisture surface without its
uncertainty can make poorly sampled regions look as certain as areas
surrounded by observations in both space and time.

For local prediction, a `NeighborhoodSpec` or numerical `nmax` can limit
the number of neighbors. The meaning of closeness depends on the
space-time anisotropy used by the model or supplied for neighborhood
search.

## 10. Example 1: soil-moisture monitoring

Soil moisture is a natural space-time response because irrigation,
rainfall, drainage and evapotranspiration cause temporal change while
soil and topography contribute spatial persistence.

A defensible analysis should record sensor depth, calibration,
aggregation interval, irrigation events and missing readings. If sensors
represent different depths, the 0.5.0 x-y-time model is not a substitute
for a full depth-aware model. Either analyze a common depth support or
move to a later x-y-z-time framework after that framework has its own
validation gate.

## 11. Example 2: salinity surveillance

Electrical conductivity can show slower temporal dynamics than soil
moisture and may respond to irrigation-water quality, leaching and
evaporation. The same grammar can be applied to `EC_dS_m`, but the
covariance family and temporal range should be re-estimated rather than
copied from the soil-moisture model.

``` r

emp_ec <- gs_variogram_st(
  mon,
  EC_dS_m,
  st = st,
  temporal_lags = 0:8
)
```

Comparing responses is scientifically useful only after recognizing that
their variances, measurement error and time scales differ.

## 12. Example 3: soil-temperature dynamics

Soil temperature can have strong deterministic temporal structure
related to season and diurnal cycles. A covariance model should not be
forced to absorb a broad mean trend that can be represented explicitly.
Version 0.5.0 focuses on covariance integration rather than a complete
regression-plus-space-time model-selection system, so mean-structure
choices should be documented carefully.

## 13. Validation principles

Version 0.5.0 adds direct numerical gates rather than declaring success
from object construction alone. The wrapper empirical variogram is
compared with
[`gstat::variogramST()`](https://r-spatial.github.io/gstat/reference/variogramST.html)
on the same converted support. Covariance translation is compared with
[`gstat::vgmST()`](https://r-spatial.github.io/gstat/reference/vgmST.html).
Fitted models are compared with direct `fit.StVariogram()` calls under
the same starting values and fitting method. Predictions are compared
with direct `krigeST()` output.

The temporal-unit attribute is tested separately because a numerically
identical parameter vector can have a different interpretation when the
time unit changes.

A future release can add richer cross-validation schemes such as
leave-time-out and leave-location-time-out. Until then, do not interpret
ordinary spatial LOOCV as a complete validation of a space-time model.

## 14. Common mistakes

### 14.1 Leaving the time unit implicit

The package blocks this. Always report whether the temporal scale is
seconds, minutes, hours, days or weeks.

### 14.2 Treating repeated sites as duplicate spatial data

Repeated coordinates at different times are expected. Duplicate x-y-time
keys are not.

### 14.3 Selecting the most complex family automatically

The five covariance families are candidate scientific structures, not a
ranking from simple to best.

### 14.4 Confusing `st_ani` with a biological velocity

It is a metric scaling. A physical interpretation requires additional
process justification.

### 14.5 Predicting more finely than the data support

Dense x-y-time cubes may look informative while most apparent detail
comes from interpolation.

### 14.6 Mixing 3D depth with the 0.5.0 time route

Version 0.5.0 validates x-y-time. The full x-y-z-time problem is
explicitly outside this release gate.

## 15. Reporting checklist

Before publishing a space-time result, report the spatial CRS and units,
temporal column and temporal unit, observation schedule and missingness,
spatial and temporal sampling support, empirical variogram lag choices,
covariance family, initial and fitted parameterization, space-time
anisotropy when used, fitting backend and version, prediction support,
neighborhood rule if local, uncertainty product, and any limits on
interpolation or extrapolation.

## 16. Complete starter workflow

``` r

library(agriGeoStatFlow)

mon <- gs_data(
  "agri_irrigation_monitoring",
  response = "soil_moisture_pct",
  coords = c("x", "y"),
  crs = 31985
)

st <- st_spec(date, units = "days", regular = TRUE)

emp <- gs_variogram_st(
  mon,
  soil_moisture_pct,
  st = st,
  temporal_lags = 0:8
)

cov <- st_cov(
  "separable",
  space = vgm_spec("Exp", psill = 1, range = 250),
  time  = vgm_spec("Exp", psill = 1, range = 3),
  sill = 18
)

fit <- gs_fit_st(emp, covariance = cov)

times <- seq(
  min(as.POSIXct(mon$date, tz = "UTC")),
  max(as.POSIXct(mon$date, tz = "UTC")),
  by = "14 days"
)

grid <- gs_temporal_grid(mon, times)
pred <- gs_predict_st(fit, grid)
se   <- gs_predict_st(fit, grid, type = "se")
```

## 17. Final perspective

Space-time geostatistics is useful when dependence through time remains
scientifically important after the spatial process and mean structure
are considered. The goal is not to turn every monitoring dataset into a
three-dimensional visualization. The goal is to represent repeated
spatial information without pretending that observations separated by a
few days and a few metres are independent.

The recommended 0.5.0 sequence is:

**spatial support -\> temporal support -\> explicit units -\> empirical
space-time structure -\> plausible covariance family -\> numerical fit
-\> prediction -\> uncertainty -\> validation and reporting.**

When the data do not support that sequence, a simpler spatial or
temporal model is preferable to a poorly identified space-time
covariance.

## 18. Designing the temporal axis before analysis

A space-time model begins with how observations were collected. A sensor
network sampled every seven days differs from a network visited whenever
staff were available. Both can be represented computationally, but they
support different interpretations of temporal lag. In a regular design,
a lag of two visits may correspond consistently to fourteen days. In an
irregular design, visit number is not an adequate time coordinate. Use
the actual date or timestamp.

When several sensors are read at nearly, but not exactly, the same time,
decide whether the scientific support is the exact timestamp or a common
aggregation interval. For example, readings collected between 08:00 and
09:00 might be aggregated to a daily value when the research question
concerns weekly irrigation dynamics. That aggregation must be documented
before fitting. It should not be performed simply to make the space-time
object easier to construct.

Missing observations require the same discipline. A missing sensor
reading does not create a zero and does not justify carrying the
previous observation forward unless the measurement process supports
that operation. `agriGeoStatFlow` leaves those choices to the analyst
because they concern the data-generating process rather than the
covariance engine.

A useful pre-analysis table for monitoring data includes the number of
spatial sites, first and last observation date, nominal interval, actual
distribution of intervals, number of observations per site, number and
pattern of missing records, response measurement depth or support, and
any known changes in sensor calibration or field management.

## 19. Spatial and temporal lag design

The empirical space-time variogram can become sparse quickly because
pairs are distributed across two lag dimensions. Choosing many narrow
spatial bins and many temporal lags may create a visually detailed
surface in which individual cells are based on very few pairs. This
reduces the reliability of the empirical structure.

For a fixed-site monitoring network, begin by examining the spatial
distances among sites and the temporal spacing among visits separately.
Spatial lags should cover distances that are supported repeatedly across
the network. Temporal lags should emphasize the interval where
dependence is scientifically plausible. Extending the variogram far
beyond the expected temporal persistence can increase computation
without improving the fit.

``` r

# A deliberately compact temporal-lag set for teaching.
emp_short <- gs_variogram_st(
  mon,
  soil_moisture_pct,
  st = st,
  temporal_lags = 0:5
)
```

The zero temporal lag contains pairs observed at the same time but
different spatial locations. Nonzero temporal lags contribute
information about persistence through time. Their meaning depends on the
declared unit and on how `gstat` constructs the empirical lag classes
from the supplied support.

A practical diagnostic is to tabulate the number of pairs by temporal
lag and by broad spatial-lag interval before interpreting local peaks or
troughs in semivariance. If a scientific conclusion depends on a cell
supported by very few pairs, the analysis should state that limitation
explicitly.

## 20. Separable covariance as a baseline, not a default truth

The separable model is attractive because it divides the dependence
problem into interpretable spatial and temporal components. It can
provide a stable baseline when the monitoring design is not large enough
to support richer interactions. However, separability is a statistical
assumption. It implies a particular form for how the spatial correlation
pattern changes with temporal separation.

A useful workflow is to fit a defensible separable model first, inspect
its residual predictive behavior, and then consider a nonseparable
alternative only if the empirical structure or validation indicates a
meaningful deficiency. This provides an interpretable reference rather
than treating all covariance families as equal candidates in an
automatic search.

The marginal spatial variogram should be plausible at small temporal
separation. The temporal component should be plausible for locations
close enough that temporal persistence can be observed. If the fitted
ranges are pushed to unrealistic boundaries, reconsider the lag design,
starting values and whether the covariance family is supported.

## 21. Product-sum covariance and interaction

The product-sum family includes marginal spatial and temporal structures
plus an interaction controlled through `k`. The added interaction can
represent dependence that is not captured by a purely separable
construction. It also adds another parameter that must be supported by
the data.

For an agronomic example, consider soil electrical conductivity
following irrigation. Spatial patterns may reflect soil texture and
drainage, while temporal patterns reflect irrigation and evaporation. If
the temporal change differs systematically across spatial separation, a
nonseparable family may be scientifically plausible. Nevertheless, a
lower fitting objective alone is insufficient evidence that the
interaction is meaningful.

When reporting a product-sum model, state the marginal models, fitted
ranges, interaction parameter and the evidence used to prefer it over a
simpler candidate. Do not report only the family name.

## 22. Metric covariance and the meaning of `st_ani`

A metric model maps temporal separation into an equivalent spatial
separation. If `st_ani = 120` and the CRS is measured in metres while
time is measured in days, one day enters the joint metric as 120 metres.
This scaling allows a joint variogram to be evaluated in a combined
distance space.

The parameter should usually be described as a statistical anisotropy
scale. It can sometimes resemble a process speed, but the covariance
model alone does not establish a transport mechanism. Soil moisture, for
example, can change through rainfall or irrigation nearly everywhere in
a field at once; converting that temporal dependence into metres does
not mean water physically propagated horizontally at that rate.

This distinction becomes particularly important when communicating with
agronomists or irrigation managers. Present the unit clearly and avoid a
mechanistic interpretation unless the study design and process model
justify it.

## 23. Sum-metric and simple-sum-metric models

Sum-metric models combine separate spatial, temporal and joint metric
components. They can represent a wider class of dependence than a single
metric component. The simple-sum-metric variant handles the nugget
differently and exposes a joint nugget parameter.

These models are useful candidates when the empirical variogram suggests
distinct marginal structures together with an additional joint
component. They are also more demanding to fit. Starting values can
influence convergence, and several parameter combinations may provide
similar fitted surfaces.

For this reason, version 0.5.0 keeps starting covariance specifications
visible in the `STCovSpec` and preserves the fitted backend object. A
reproducible analysis should retain both. The fitted model should not be
reduced to a single information criterion or prediction map.

## 24. Mean structure versus covariance structure

A covariance model describes dependence around a mean model. If a
response has a strong temporal trend, management transition or seasonal
pattern, forcing the covariance to explain that mean structure can
distort fitted ranges and sills.

For example, soil temperature often changes systematically through a
season. A temporal covariance may still be present after the seasonal
mean is represented, but those are different statistical components.
Similarly, soil moisture can show a deterministic response to scheduled
irrigation plus residual local persistence.

The 0.5.0 wrapper focuses on the space-time covariance route and uses
the standard formula infrastructure of the backend. Advanced mean
structures and covariate-driven space-time regression will receive
broader treatment in later releases. Until then, document any
preprocessing or fixed temporal covariates used before comparing
covariance families.

## 25. Fixed sites, moving observations and support

The teaching fixture uses fixed sensors. Other agricultural data can
come from moving platforms such as proximal soil sensors, tractors,
drones or repeated scouting routes. A moving platform changes which
spatial locations are observed at each time. Space-time geostatistics
can still be relevant, but the pair-support pattern differs
substantially from a fixed network.

Before using the same workflow, ask whether the response at nearby
coordinates but different times represents the same support. A yield
monitor footprint, handheld soil probe and point sensor may have
different physical support even when their coordinates are similar. The
package cannot repair support incompatibility after fitting.

If several instruments have different measurement errors, that should
also be recorded. Version 0.5.0 does not automatically fit
instrument-specific space-time measurement-error models.

## 26. Temporal prediction: interpolation versus forecasting

Predicting at an unobserved time inside the observed monitoring period
is temporal interpolation. Predicting beyond the last observed time is
forecasting or extrapolation. These tasks should not be described as
equivalent merely because `newdata` can contain either timestamp.

Covariance-based prediction can be useful near the observed temporal
range, but uncertainty typically grows as the prediction target moves
away from observed dates. A fitted covariance does not provide
indefinite forecasting validity. Agronomic processes can change after
management interventions, storms, crop-stage transitions or sensor
recalibration.

For routine monitoring, label maps inside and outside the observation
period separately. When forecasting is a primary scientific objective,
compare the space-time geostatistical model with time-series or dynamic
models designed for forecasting rather than assuming that interpolation
machinery is sufficient.

## 27. Neighborhoods in space-time prediction

[`gstat::krigeST()`](https://r-spatial.github.io/gstat/reference/krigeST.html)
supports a maximum number of neighbors for local space-time prediction.
Neighbor selection uses a space-time metric, which means the scaling
between time and space matters. A site that is spatially close but
several weeks old may compete with a more distant observation from the
same day.

``` r

# Example of a local-neighborhood prediction request.
local_pred <- gs_predict_st(
  fit_st,
  grid_st,
  neighborhood = 40
)
```

A smaller neighborhood can reduce computational cost and emphasize local
dependence, but it can also increase sensitivity to the anisotropy
scaling. Report the neighborhood rule whenever it differs from global
prediction.

Version 0.5.0 does not present this as block space-time kriging. The
backend documentation explicitly distinguishes the supported
point-support prediction route from block kriging.

## 28. Computational scaling

Space-time kriging can become expensive because the number of
observations is the number of spatial-time records, not merely the
number of spatial sites. Twenty sensors observed at eighteen dates
already produce 360 records. Hundreds of sensors observed daily can
produce much larger covariance systems.

The package exposes `chunk_size` in the prediction signature as part of
the long-term contract, but the 0.5.0 numerical gate focuses on the
validated backend path. Analysts facing large monitoring systems should
benchmark memory and runtime before constructing dense prediction cubes.

A sensible strategy is to predict only at scientifically relevant dates,
use spatial resolution appropriate to management decisions, consider
validated local neighborhoods, and archive prediction products rather
than repeatedly rebuilding them for visualization.

## 29. Uncertainty is a product, not a decorative layer

The standard-error cube should be interpreted jointly with the
prediction cube. High uncertainty can arise from sparse spatial
coverage, temporal gaps, extrapolation, weak covariance identification
or a combination of these factors.

For irrigation management, an uncertain dry-area prediction may imply a
need for additional sensing before changing irrigation. For salinity
monitoring, a high predicted value with high uncertainty may motivate
targeted field verification. The package’s later
[`gs_next_campaign()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
logic can eventually be extended to use space-time uncertainty, but that
extension is not claimed as validated 0.5.0 functionality.

When maps are displayed as sequences or animations, keep the uncertainty
scale comparable across dates where possible. Otherwise, changing color
limits can make temporal change look larger or smaller than it is.

## 30. Comparing covariance families without a leaderboard

A useful comparison can include fitting objective, parameter
plausibility, predictive error under a space-time validation scheme,
computational stability and scientific interpretability. No single
measure should decide automatically.

The package roadmap includes richer spatial and temporal
cross-validation in later releases. For 0.5.0, the most important rule
is not to recycle ordinary spatial LOOCV as if it measured temporal
generalization. A random record-level split can also leak information
because another observation from the same site or adjacent date may
remain in training.

For research use, construct validation around the prediction question.
If the objective is predicting new dates at known sites, withhold dates.
If the objective is mapping unsampled locations during observed dates,
withhold locations. If both are new, withhold location-time blocks.
Record the scheme explicitly.

## 31. Diagnostic questions for agricultural monitoring

Before accepting a fitted space-time model, ask:

- Are spatial coordinates projected and expressed in known units?
- Is the temporal unit explicit and scientifically meaningful?
- Are duplicate x-y-time records resolved?
- Are observation intervals sufficiently represented across sites?
- Does the empirical variogram have adequate pair support across
  relevant lags?
- Are fitted ranges and sills finite and plausible?
- Does the covariance family reflect a process hypothesis rather than
  convenience?
- Is `st_ani` reported with its unit?
- Are prediction dates inside or outside the observed interval?
- Are uncertainty maps interpreted together with predictions?
- Would a simpler spatial or temporal model answer the question
  adequately?

These questions are more important than producing a smooth map sequence.

## 32. A reporting template for a manuscript

A methods section should identify the monitoring network, spatial CRS,
temporal period and observation frequency, response support,
preprocessing, empirical space-time variogram settings, covariance
families considered, parameter fitting method, neighborhood rule,
prediction grid, software/backend versions and validation strategy.

A results section should report the fitted dependence scales and their
uncertainty or stability where available, summarize predictive
performance under a design-relevant validation scheme, and describe how
prediction uncertainty varies through space and time. The text should
not reproduce every value from a figure or table.

A discussion should distinguish statistical dependence from biological
mechanism. For example, a fitted temporal range can describe persistence
without identifying the irrigation, weather or physiological process
responsible for it.

## 33. Reproducibility and frozen teaching data

The synthetic `agri_irrigation_monitoring` dataset is frozen under the
package teaching-data protocol. Reproducibility requires more than
rerunning a script. Archive the source package hash, R and package
versions, `gstat` version, external spatial-library versions,
temporal-unit declaration, seeds used in any stochastic preprocessing,
and the exact prediction dates.

``` r

utils::sessionInfo()
sf::sf_extSoftVersion()
```

For real sensor data, also preserve the raw data separately from
analysis-ready records so that temporal aggregation and quality-control
decisions can be audited.

## 34. Relationship to the 3D soil module

Version 0.4.0 introduced x-y-z soil geostatistics. Version 0.5.0
introduces x-y-time geostatistics. They solve different problems. A soil
profile observed once at several depths is not automatically a
space-time dataset, and a repeated surface sensor network is not
automatically a 3D soil dataset.

Combining both produces x-y-z-time data. That extension can be
scientifically important for soil monitoring, but it is computationally
and statistically more demanding. The current release blocks it rather
than composing two separately validated modules and claiming that the
resulting four-dimensional workflow is automatically validated.

## 35. Relationship to sampling design

Spatial sampling design from version 0.3.0 remains relevant. A
monitoring network can be well spread spatially yet poorly scheduled
temporally, or vice versa. Long-term campaigns should therefore consider
both dimensions when planning future observations.

The current
[`gs_sample()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
and
[`gs_next_campaign()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
contracts are primarily spatial. Do not reinterpret their inclusion
probabilities as space-time inclusion probabilities without a dedicated
design extension. A later release can connect fitted space-time
uncertainty to monitoring-schedule design under an explicit inferential
contract.

## 36. Closing workflow

The practical discipline of version 0.5.0 can be summarized in a
sequence:

1.  verify spatial support and projected CRS;
2.  inspect observation times and missingness;
3.  declare the time column and unit;
4.  inspect spatial and temporal lag support;
5.  estimate the empirical space-time variogram;
6.  propose one or more scientifically plausible covariance families;
7.  fit while retaining starting and fitted specifications;
8.  inspect parameter plausibility and numerical stability;
9.  create prediction targets at defensible spatial and temporal
    resolution;
10. map predictions together with uncertainty;
11. validate according to the actual future prediction task;
12. report limits on temporal extrapolation and covariance
    interpretation.

This sequence keeps the package’s central philosophy intact: the engine
performs the numerical calculation, while the workflow makes
assumptions, support, units, validation and provenance visible.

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

Space-time candidate automation is not enabled by the public 0.9.0
[`gs_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
gate. The five covariance families in this vignette have parameters such
as temporal range and `stAni` whose meanings depend on explicit time
units. A generic 2D search should not silently reinterpret them. Use
[`gs_variogram_st()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md),
[`st_cov()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md),
[`gs_fit_st()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
and leave-location-and-time-out validation explicitly.

The engine registry can identify Python tools with space-time capability
metadata, including GSTools, but a registry row is not cross-engine
validation. Time representation, metric scaling and covariance
definitions must be harmonized before benchmarking.

[`gs_provenance()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
is particularly useful for repeated monitoring because two analyses can
differ through dates, software versions or temporal units even when
their maps look similar. Store the provenance fingerprint alongside the
original sensor data and the declared `STSpec`; the hash alone is not a
substitute for either.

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
