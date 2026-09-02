# Spatial Resampling, Simulation, and Uncertainty in Agronomic Geostatistics

## 1. Why version 0.6.0 adds a separate uncertainty layer

A predicted surface and an uncertainty surface answer related but
different questions. Ordinary kriging can provide a prediction standard
error conditional on the fitted covariance model. Conditional simulation
can generate alternative fields that honor observations while expressing
spatial variability compatible with that model. Parametric resampling
can ask how a fitted analysis changes when the latent field or
covariance structure is repeatedly generated and refitted. Spatial
cross-validation asks a different question again: how well does the
analysis transfer when observations close to the prediction target are
deliberately unavailable?

Version 0.6.0 keeps these questions separate. It does not create a
single generic object called “confidence” and fill it from whichever
method is available. Each product records its source, assumptions,
stochastic seed, engine, support, and number of replicates. This
separation is especially important in agronomy because a map can support
very different decisions. A fertilizer prescription near sampled
locations, a new field campaign in an unsampled zone, and an estimate of
area exceeding a salinity threshold do not have the same validation
target.

The central rule for this vignette is:

**Match the resampling or uncertainty method to the prediction question,
then preserve the origin of uncertainty in every reported product.**

## 2. Learning objectives

After completing this vignette, the reader should be able to:

1.  explain why random observation-level cross-validation can be
    optimistic under spatial dependence;
2.  distinguish blocked, coordinate-cluster, buffered, and
    leave-location-and-time-out validation;
3.  verify that a held-out observation does not contribute to the
    variogram used to predict it;
4.  distinguish kriging standard error from simulation and bootstrap
    intervals;
5.  generate reproducible conditional Gaussian simulations;
6.  understand the restricted purpose of the dense unconditional
    simulator;
7.  distinguish covariance-refit and full parametric bootstrap schemes;
8.  explain why the spatial-block refit distribution is not an iid
    bootstrap;
9.  construct uncertainty intervals without mixing stochastic sources;
10. evaluate empirical coverage only when a known or independently
    observed truth is available;
11. recognize memory and numerical limits before requesting large
    stochastic products; and
12. report simulation and resampling choices in an agronomic manuscript
    or technical report.

## 3. Teaching data and a baseline spatial model

We begin with the frozen synthetic soil dataset. The values are
educational fixtures generated under the project seed and are not field
observations.

``` r

library(agriGeoStatFlow)

soil <- gs_data(
  "agri_soil_grid",
  response = "pH",
  coords = c("x", "y"),
  crs = 31985
)

fit <- gs_fit(
  gs_spec(
    soil,
    pH,
    method = "ok",
    neighborhood = nb(max_n = 24)
  )
)
```

Before adding stochastic methods, the ordinary workflow still applies.
Inspect the support, CRS, empirical variogram, fitted structure,
residual diagnostics, and ordinary validation. Simulation does not
repair an implausible covariance model. Bootstrap does not make a poorly
designed sample representative. Spatial cross-validation does not
resolve a response definition that changes among sampling campaigns.

``` r

base_cv <- gs_cv(fit)
base_cv@metrics
```

Leave-one-out cross-validation remains useful because it describes local
interpolation behavior when almost all neighboring observations remain
available. It should not automatically be interpreted as performance at
a distant unsampled location.

## 4. Prediction target determines the validation geometry

Spatial validation should imitate the scientific prediction task. This
principle is emphasized for structured ecological data by Roberts et al.
(2017) and for spatial resampling implementations by Brenning (2012). If
the intended use is interpolation among densely sampled soil cores,
leave-one-out error may be relevant. If the intended use is transferring
a soil model to another part of the field where no nearby samples exist,
a separated test design is more informative. If the intended use is
prediction at new sensor locations and future dates, both location and
time may need to be withheld.

The package therefore treats a resampling specification as part of the
analysis design rather than a cosmetic option passed to a metric
function.

``` r

spcv_blocks(k = 5)
spcv_kmeans(k = 5)
spcv_buffer(radius = 100)
spcv_ltlo(
  space_group = "sensor_id",
  time_group = "campaign"
)
```

These constructors do not fit a model. They declare how training and
testing support should be separated.
[`gs_cv()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
is responsible for executing the specification and refitting the model
within each training fold.

## 5. Blocked spatial cross-validation

Blocked validation divides the study domain into spatial units and
assigns entire units to test folds. Nearby observations therefore tend
to leave the training set together. This creates a harder prediction
problem than random point-level folds and often better approximates
transfer into an unsampled area.

``` r

cv_block <- gs_cv(
  fit,
  scheme = spcv_blocks(
    k = 5,
    buffer = 50
  ),
  seed = 260901
)

cv_block@metrics
head(cv_block@predictions)
```

The output stores `n_train` and `n_test` for each prediction. These
fields are not decorative. They allow the analyst to confirm that
training support really changed among folds. When a positive buffer is
supplied, training observations too close to the test block are removed
after the initial block assignment.

A block size should be justified by the prediction target, spatial
correlation scale, sampling density, or management geometry. Choosing
extremely large blocks can leave too little training information.
Choosing tiny blocks can reproduce the same optimistic behavior as
ordinary folds. There is no universally correct block size.

## 6. Coordinate-cluster cross-validation

[`spcv_kmeans()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
partitions coordinates into clusters. This can be useful when a study
domain has an irregular outline or strongly uneven sampling density,
where axis-aligned blocks would create very unequal folds.

``` r

cv_cluster <- gs_cv(
  fit,
  scheme = spcv_kmeans(
    k = 5,
    reps = 3,
    scale = TRUE
  ),
  seed = 260901
)
```

The coordinates can be scaled before clustering so that the numerical
magnitude of one axis does not dominate. This does not mean that k-means
clusters correspond to ecological or management zones. They are a
resampling geometry. If known management blocks, soil-landscape units,
irrigation sectors, or experimental strata define the intended transfer
problem, those scientific structures may be more appropriate than a
purely geometric clustering.

Repeated cluster construction can reveal whether performance depends
strongly on one arbitrary partition. A large spread among repeated
resampling results is information about validation instability, not a
reason to choose the repetition with the most favorable RMSE.

## 7. Buffered leave-location-out validation

A buffer directly states how close a training observation may be to a
test location. This is useful when the prediction target can be
expressed as a minimum separation distance.

``` r

cv_buffered <- gs_cv(
  fit,
  scheme = spcv_buffer(
    radius = 120,
    leave_one = TRUE
  )
)
```

For each test point, all training points within the declared radius are
removed. The package refuses a fold if the buffer eliminates the entire
training set. It does not silently reduce the radius.

Buffered validation is particularly interpretable for agronomic
monitoring networks. For example, if a new soil sampling location will
typically be at least 100 m from an existing core, a 100 m validation
buffer mimics that support more directly than random five-fold
cross-validation. The radius should still be interpreted in the
projected CRS units. A buffer specified on longitude and latitude
coordinates is rejected by the spatial validation layer.

## 8. Leave-location-and-time-out validation

Space-time models create another leakage path. A test observation can be
hidden while measurements from the same sensor at neighboring dates
remain in training, or observations from the same date at neighboring
sensors remain available. Whether that is acceptable depends on the
prediction target.

The 0.6.0 LTLO route explicitly requires spatial and temporal grouping
variables.

``` r

mon <- gs_data(
  "agri_irrigation_monitoring",
  response = "soil_moisture_pct",
  coords = c("x", "y"),
  crs = 31985
)

mon$campaign <- format(as.Date(mon$date), "%Y-%m")

ltlo <- spcv_ltlo(
  space_group = "sensor_id",
  time_group = "campaign",
  buffer_space = 0,
  buffer_time = 0
)
```

For each held-out location-time combination, training observations from
that location and from that time group are excluded before the
space-time covariance is refitted. The target-oriented LLO, LTO, and
LLTO logic is discussed explicitly by Meyer et al. (2018). This follows
the target-oriented logic described in the space-time validation
literature. It is intentionally stricter than leaving out one row from a
repeated-measures dataset.

## 9. Fold-specific refitting is a scientific safeguard

A common shortcut is to estimate a variogram from the complete dataset,
freeze it, and then perform cross-validation only at the
kriging-prediction stage. That shortcut lets the held-out observations
influence the covariance parameters used to predict themselves. The
resulting information leakage can be subtle because the response value
is not directly present in the final kriging equation, yet it helped
determine the fitted nugget, sill, or range.

In version 0.6.0, spatial CV reconstructs the model from each training
subset. For ordinary spatial fits this includes empirical variography
and covariance fitting. For LTLO it includes the empirical space-time
variogram and space-time covariance fit.

This design is computationally more expensive than reusing one full-data
model. The cost is intentional. Validation should estimate performance
of the complete modeling procedure, not only of the last numerical
prediction step after earlier steps have already seen the test data.

## 10. Conditional Gaussian simulation

Kriging provides a local conditional expectation under its model. A
conditional simulation instead generates one possible spatial field that
is compatible with the observations and covariance structure. Repeated
simulations preserve spatial variability that a smooth kriging mean
surface does not display.

``` r

grid <- gs_prediction_grid(
  soil,
  resolution = 25
)

sim <- gs_simulate(
  fit,
  grid,
  nsim = 100,
  conditional = TRUE,
  seed = 260901
)
```

The underlying `gstat` engine performs the conditional simulation.
Simulation is part of the multivariable geostatistical architecture
described by Pebesma (2004). The package records the seed, number of
simulations, engine version, support type, fitted method, and the fact
that the simulations are conditional.

A set of simulations can support questions such as the possible spatial
extent of low pH, salinity-risk zones, or nutrient deficiency. The
individual realizations should not be interpreted as alternative fitted
means. They are stochastic field realizations conditional on the model
and data.

## 11. Reproducibility of stochastic products

A stochastic analysis must record more than a code chunk containing
[`set.seed()`](https://rdrr.io/r/base/Random.html). The object itself
carries seed and engine provenance so that later reports can distinguish
a frozen simulation experiment from a newly generated one.

``` r

sim@seed
sim@nsim
sim@engine
sim@provenance
```

The same seed is expected to reproduce the same simulation matrix only
under the same relevant software and numerical environment. A release
archive should therefore retain the package version, `gstat` version, R
version, and platform information. For long-lived research products,
record external geospatial-library versions as well when CRS conversion
or file export is part of the workflow.

The purpose of a seed is reproducibility, not statistical quality.
Re-running a simulation with many favorable seeds and selecting one
realization would be a form of outcome selection. Summaries should use
the full declared simulation ensemble.

## 12. Why unconditional simulation is restricted

Version 0.6.0 also contains a restricted unconditional Gaussian
simulator used primarily for parametric validation and bootstrap
experiments. It constructs the covariance matrix on the requested 2D
support and draws multivariate Gaussian fields through a Cholesky
factorization.

``` r

uncond <- gs_simulate(
  fit,
  soil,
  nsim = 200,
  conditional = FALSE,
  seed = 260901
)
```

This route is deliberately narrower than conditional `gstat` simulation.
It is limited to 2D ordinary or simple kriging fits with isotropic
covariance under the 0.6.0 gate. It should not be used to bypass
anisotropy, 3D vertical structure, space-time covariance, or
multivariate cross-covariance.

The restriction protects interpretation. Simulating an isotropic
marginal field from an anisotropic or multivariate model would produce
numbers, but the resulting uncertainty would not represent the fitted
scientific model.

## 13. The memory gate

Stochastic products can become much larger than one prediction surface.
A grid with one million cells and 1,000 simulations contains one billion
numeric values before geometry, metadata, or object overhead are
considered. At eight bytes per double, that raw matrix alone requires
approximately eight gigabytes.

Version 0.6.0 estimates raw stochastic matrix size before allocation.
Requests above the release threshold are refused with
`agrigeostat_error_memory`. The function does not silently reduce
`nsim`, coarsen the grid, or discard simulations, because any of those
changes would alter the scientific analysis.

For very large problems, the appropriate strategy is an explicitly
designed chunked or streaming workflow, potentially with a simulation
engine specialized for large fields. That belongs to later performance
work. A source release should prefer a clear limit over a hidden
approximation.

## 14. Covariance-refit bootstrap

The first bootstrap scheme isolates uncertainty associated with
refitting spatial covariance while holding the observed response fixed
for the final prediction.

``` r

boot_v <- gs_bootstrap(
  fit,
  newdata = grid,
  n = 200,
  scheme = "variogram",
  level = 0.90,
  seed = 260901
)
```

The procedure is parametric. It simulates Gaussian fields on the
observed support from the fitted covariance model, estimates a new
variogram for each simulated field, then applies the newly fitted
covariance structure to the original observed response and predicts the
requested support.

This design avoids a misleading alternative in exact kriging. If one
conditionally simulates at the observed sampling points and then fits a
variogram to those simulated values, the simulations can reproduce the
observed values at those points almost exactly. That would make the
apparent covariance-refit variability unrealistically small. The 0.6.0
algorithm therefore uses unconditional covariance simulation for this
scheme.

## 15. Full parametric bootstrap

The full parametric scheme changes both the simulated response field and
the fitted covariance structure.

``` r

boot_p <- gs_bootstrap(
  fit,
  newdata = grid,
  n = 200,
  scheme = "parametric",
  level = 0.90,
  seed = 260901
)
```

Each replicate simulates a response field on the observed support, fits
a variogram to that simulated response, constructs a new kriging fit,
and predicts the requested support. The resulting distribution reflects
a broader parametric repetition of the fitted data-generating process
than the covariance-refit scheme.

Neither scheme should be called nonparametric. Both depend on the fitted
Gaussian spatial model. If the response distribution, trend
specification, stationarity assumption, or covariance family is badly
misspecified, repeated simulation from that same model will reproduce
the misspecification rather than reveal it.

## 16. Spatial-block refit distribution

The third scheme repeatedly omits spatial blocks, refits the model, and
predicts the common target support.

``` r

boot_b <- gs_bootstrap(
  fit,
  newdata = grid,
  n = 50,
  scheme = "spatial_blocks",
  seed = 260901,
  cv = spcv_blocks(k = 5, reps = 10)
)
```

This is useful as a stability distribution showing how much the
prediction surface changes when regions of the sample are unavailable.
It is not an iid bootstrap, and the object metadata says so. Classical
bootstrap terminology usually assumes resampling units with replacement
under a defined sampling scheme. Spatial blocks are dependent support
units, and direct block duplication creates additional complications for
variogram fitting at repeated coordinates.

The current release therefore presents this route as a delete-block
refit distribution. Analysts should report it using that interpretation
rather than claiming nominal bootstrap coverage without a
design-specific justification.

## 17. Interval summaries

Simulation and bootstrap matrices can be summarized through
[`gs_uncertainty()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md).

``` r

u_sim <- gs_uncertainty(
  sim,
  type = "interval",
  level = 0.90
)

u_boot <- gs_uncertainty(
  boot_v,
  type = "interval",
  level = 0.90
)
```

Both objects contain lower and upper pointwise quantiles, but their
`source` fields differ.

``` r

u_sim@source
u_boot@source
```

That source field is scientifically consequential. A
conditional-simulation interval reflects the fitted field distribution.
A covariance-refit bootstrap interval expresses refitting sensitivity
under a parametric covariance experiment. Identical numerical widths
would not make the intervals conceptually interchangeable.

## 18. Kriging standard error remains separate

For a fitted kriging model, use `type = "se"` and provide a prediction
support.

``` r

u_se <- gs_uncertainty(
  fit,
  type = "se",
  newdata = grid
)

u_se@source
```

The source is `kriging_standard_error`. The package does not convert
this standard error into a nominal 95% interval and label it equivalent
to the simulation or bootstrap products. Users may construct a normal
approximation if it is scientifically justified, but that transformation
should be explicit in the analysis and report.

This is one reason the uncertainty layer is useful. It provides a common
object vocabulary without forcing different inferential quantities into
the same formula.

## 19. Coverage is an evaluation, not a decorative statistic

Coverage can only be assessed when a truth value is available
independently of the stochastic interval being evaluated. In a
simulation experiment, the generating field may provide that truth. In a
real agronomic validation study, independently measured test
observations may provide it.

``` r

coverage <- gs_uncertainty(
  boot_v,
  type = "coverage",
  level = 0.90,
  truth = known_truth
)
```

The function reports the fraction of support values falling between the
pointwise lower and upper limits. This number should not be interpreted
as a universal coverage guarantee. It applies to the evaluated scenario,
support, model, and data-generating process.

A scientifically useful validation study repeats the experiment across
many simulated fields or independent datasets and reports Monte Carlo
uncertainty around the observed coverage rate.

## 20. Agronomic example: soil phosphorus risk zones

Suppose the decision target is the area with low available phosphorus. A
kriging mean map may place the threshold boundary at one deterministic
location, while conditional simulations show that the boundary varies
among plausible spatial fields.

The workflow can be:

1.  fit the covariance and ordinary kriging model;
2.  inspect blocked CV to determine how predictions transfer away from
    sample clusters;
3.  simulate conditional fields on the management grid;
4.  threshold each realization according to the agronomic criterion;
5.  calculate the proportion of realizations in which each cell falls
    below the threshold;
6.  summarize the total deficient area across realizations.

The result is not the same as indicator kriging. Conditional Gaussian
simulation produces spatially coherent realizations under the fitted
Gaussian field model. Indicator kriging models threshold indicators
directly. The scientific assumptions and spatial continuity behavior
differ.

## 21. Agronomic example: salinity monitoring

Electrical conductivity monitoring can contain sharp gradients related
to irrigation, drainage, soil texture, or topography. A random
cross-validation split may leave highly correlated neighboring samples
in training and test, producing an error estimate that is optimistic for
a future campaign in a poorly sampled sector.

A buffered or blocked validation scheme can better mimic prediction into
that sector. Conditional simulations can then explore uncertainty in the
location and connectivity of high-salinity zones. A covariance-refit
bootstrap can show whether the broad uncertainty pattern changes
substantially when variogram parameters are refitted under the fitted
model.

The three outputs answer complementary questions. Validation evaluates
transfer performance. Simulation describes possible fields conditional
on the model. Bootstrap evaluates sensitivity to a repeated fitting
experiment. They should appear in separate tables or figure panels with
explicit labels.

## 22. Agronomic example: yield mapping

Yield-monitor data are often extremely dense, which can make naive
random cross-validation almost trivial. Neighboring observations may be
only a few meters apart. A model can appear highly predictive simply
because test points are surrounded by training points from the same
combine pass.

Spatial blocks should be defined at a scale relevant to the intended
management decision, not at the raw point spacing. The analyst may first
aggregate yield support, inspect spatial structure, and then define
blocks corresponding to field sectors or realistic prediction distances.

Simulation is appropriate only after the response support and covariance
model have been defined in a way that matches the scientific question.
Generating thousands of realizations from millions of unprocessed
monitor points is neither a substitute for support definition nor a
computationally responsible default.

## 23. Comparing validation schemes

It is often useful to evaluate the same fitted modeling recipe under
several resampling designs.

``` r

cv_loo <- gs_cv(fit)
cv_blk <- gs_cv(fit, spcv_blocks(k = 5), seed = 260901)
cv_km  <- gs_cv(fit, spcv_kmeans(k = 5), seed = 260901)
cv_buf <- gs_cv(fit, spcv_buffer(100))
```

Do not simply choose the smallest RMSE among these results. The schemes
represent different prediction tasks. A larger error under stronger
spatial separation is expected and may be the relevant estimate for a
new management zone. The difference between LOOCV and separated
validation can itself be reported as evidence that local spatial
proximity contributes substantially to apparent predictive skill.

For transparent comparison, report fold geometry, number of observations
per fold, buffer size, repetition count, and seed along with the
metrics.

## 24. Numerical stability and failed refits

Bootstrap and spatial refit procedures can expose model instability that
is invisible in a single fit. A candidate variogram family may fail to
converge for some reduced training sets or simulated fields. Version
0.6.0 records failed bootstrap replicates and refuses to summarize an
ensemble when too many fits fail.

That behavior should not be “fixed” by quietly dropping arbitrary
failures until a desired interval appears. A high failure rate is
diagnostic evidence. Possible causes include insufficient pair support,
an overparameterized nested variogram, extreme anisotropy, too little
training data after buffering, or a covariance family that is weakly
identified by the sample.

The appropriate response is to simplify the candidate model, redesign
the validation geometry, improve sampling support, or document the
instability as a limitation.

## 25. Spatial resampling and model selection

Spatial CV can be used during model comparison, but repeated model
selection on the same folds can overfit the validation design itself. If
many transformations, covariance families, neighborhood sizes, and trend
specifications are searched, the best observed CV score contains
selection noise.

Version 0.6.0 therefore treats spatial resampling as evidence, not an
automated winner generator. The later
[`gs_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
release will need an explicit policy for search, ranking, and final
assessment. For important studies, nested or external validation may be
appropriate when model tuning is substantial.

The practical rule remains: define a small scientifically defensible
candidate set first, then use spatial validation to compare how those
candidates transfer under the intended prediction geometry.

## 26. Relationship to sampling design

Sampling design asks where observations should be collected. Validation
design asks which observations should be withheld to evaluate a model.
They may use similar spatial algorithms, but the inferential objectives
differ.

A spatially balanced probability sample can improve population coverage
and support design-based estimators. cLHS can improve environmental
covariate coverage for model calibration. Blocked CV removes spatial
regions to evaluate transfer. None of these statements implies that the
same partition object should be reused for all three purposes.

`agriGeoStatFlow` keeps `GeoStatDesign` and `SpatialCVSpec` as separate
classes so the inferential meaning is visible in code and provenance.

## 27. Relationship to 3D soil workflows

The 0.4.0 soil module introduced vertical support, depth
standardization, directional 3D variography, and voxel products. Version
0.6.0 does not generalize every new stochastic method automatically to
those products.

Conditional simulation may be attempted through a compatible fitted
`gstat` object and support, subject to backend and memory constraints.
The dense unconditional simulator, however, is restricted to isotropic
2D covariance. This prevents a 3D bootstrap from silently ignoring the
fitted vertical anisotropy.

A dedicated 3D parametric simulation layer would need covariance
construction in transformed 3D coordinates, voxel chunking, and tests
for vertical range recovery. Those are future numerical gates rather
than hidden assumptions in the present release.

## 28. Relationship to space-time workflows

Version 0.5.0 introduced empirical space-time variograms and
[`gstat::krigeST()`](https://r-spatial.github.io/gstat/reference/krigeST.html)
prediction. The current release adds LTLO validation because
target-oriented separation is already well defined and can be
implemented by refitting the space-time model on each training subset.

Conditional space-time simulation is not claimed.
[`gstat::krigeST()`](https://r-spatial.github.io/gstat/reference/krigeST.html)
does not provide the same simulation route as ordinary spatial `gstat`
prediction, and the package does not emulate it with independent
temporal slices. Such a workaround would destroy the fitted space-time
dependence.

This boundary is documented in
[`gs_capabilities()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
and in the uncertainty errors. Unsupported stochastic requests fail
rather than reverting to a spatial approximation.

## 29. Minimum reporting checklist

For spatial validation, report:

- the prediction target represented by the scheme;
- block size, number of folds, clustering rule, or buffer radius;
- number of repetitions and random seed;
- whether the variogram and model were refitted inside each training
  fold;
- fold sizes and any failed folds;
- performance metrics with their interpretation.

For simulation or bootstrap, report:

- conditional versus unconditional status;
- fitted model and covariance family;
- simulation or bootstrap scheme;
- number of realizations or refits;
- stochastic seed;
- prediction support and grid resolution;
- interval level and whether intervals are pointwise;
- failed refits;
- software versions;
- any memory-driven change made explicitly by the analyst.

## 30. A compact 0.6.0 workflow

``` r

soil <- gs_data("agri_soil_grid", "pH", c("x", "y"), 31985)
fit  <- gs_fit(gs_spec(soil, "pH", method = "ok"))

grid <- gs_prediction_grid(soil, resolution = 25)

cv <- gs_cv(
  fit,
  spcv_blocks(k = 5, buffer = 50),
  seed = 260901
)

sim <- gs_simulate(
  fit,
  grid,
  nsim = 200,
  conditional = TRUE,
  seed = 260901
)

boot <- gs_bootstrap(
  fit,
  grid,
  n = 200,
  scheme = "variogram",
  seed = 260901
)

u_sim  <- gs_uncertainty(sim, "interval", level = 0.90)
u_boot <- gs_uncertainty(boot, "interval", level = 0.90)
```

The final interpretation should keep three statements separate:
predictive performance under spatial separation, conditional field
uncertainty under the fitted model, and sensitivity to covariance
refitting under the parametric bootstrap experiment.

## 31. Common mistakes

### 31.1 Random CV for a distant-transfer claim

Random folds can be useful for some interpolation targets, but they do
not automatically represent transfer to unsampled regions.

### 31.2 Reusing a full-data variogram inside validation

This leaks information from test observations into the covariance
structure. Version 0.6.0 refits within training folds.

### 31.3 Calling every interval a confidence interval

Kriging SE, simulation quantiles, and bootstrap quantiles have different
constructions. Report the source.

### 31.4 Conditional simulation at observed points for a variogram bootstrap

Exact conditional reproduction can collapse the apparent variability.
The covariance-refit bootstrap uses unconditional parametric fields on
the observed support instead.

### 31.5 Treating block refits as iid bootstrap replicates

The current spatial-block scheme is explicitly labelled a delete-block
refit distribution.

### 31.6 Ignoring failed stochastic refits

Failure frequency is part of the model-stability evidence and should be
reported.

## 32. Function-selection guide

| Scientific question | Function |
|----|----|
| How does prediction transfer to separated field regions? | [`spcv_blocks()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) + [`gs_cv()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| How does an irregular sampling cloud separate into spatial folds? | [`spcv_kmeans()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| How well can I predict when no training site is within a specified distance? | [`spcv_buffer()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| How does a space-time model transfer to new locations and times? | [`spcv_ltlo()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) |
| What spatial fields are compatible with observations and the fitted Gaussian model? | `gs_simulate(..., conditional = TRUE)` |
| How variable is covariance refitting under the fitted model? | `gs_bootstrap(..., scheme = "variogram")` |
| How variable is a full parametric refit experiment? | `gs_bootstrap(..., scheme = "parametric")` |
| How sensitive is the map to removing spatial blocks? | `gs_bootstrap(..., scheme = "spatial_blocks")` |
| What is the kriging SE on a prediction support? | `gs_uncertainty(fit, "se", newdata = ...)` |
| What are pointwise simulation or bootstrap quantiles? | `gs_uncertainty(object, "interval")` |

## Final perspective

Spatial uncertainty is not one number. It can describe conditional
prediction under a fitted covariance model, stochastic variation among
plausible fields, uncertainty associated with refitting covariance,
instability under removal of spatial regions, or error observed when
predictions are tested under a deliberately separated design.

Version 0.6.0 adds these components without collapsing their meanings.
The package records the resampling geometry, seed, stochastic source,
support, and backend because those details determine what the resulting
uncertainty can support scientifically.

For agronomic applications, the recommended progression is:

**define the prediction target -\> choose a validation geometry that
represents that target -\> refit within each fold -\> fit and diagnose
the final spatial model -\> generate stochastic products only from a
validated compatible model -\> summarize each uncertainty source
separately -\> report assumptions, support, seed, and limitations.**

That progression keeps a visually compelling spatial product connected
to the evidence required for using it in management, monitoring, and
research decisions.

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

Model-search uncertainty and predictive-process uncertainty remain
different concepts in 0.9.0.
[`gs_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
ranks a portfolio under a common validation design;
[`gs_simulate()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
and
[`gs_bootstrap()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
describe stochastic variation conditional on explicitly fitted models or
refitting schemes. The spread among top-ranked candidate scores should
not be relabelled as a simulation interval, and a conditional simulation
distribution should not be used as evidence that model selection was
certain.

An advanced workflow can use automation to identify several defensible
candidates and then run simulation or bootstrap analyses for those
candidates separately. This reveals whether uncertainty conclusions are
stable to model choice without pretending that the candidate portfolio
is itself a formal model-averaging distribution.

The provenance record stores the source labels and metadata retained by
these stochastic objects. Seeds, engine versions and data signatures
should accompany any archived uncertainty product so a later user can
distinguish a numerical rerun from a scientifically changed analysis.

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

Brenning, Alexander. 2012. “Spatial Cross-Validation and Bootstrap for
the Assessment of Prediction Rules in Remote Sensing: The r Package
Sperrorest.” *2012 IEEE International Geoscience and Remote Sensing
Symposium*, 5372–75. <https://doi.org/10.1109/IGARSS.2012.6352393>.

Meyer, Hanna, Christoph Reudenbach, Tomislav Hengl, Marwan Katurji, and
Thomas Nauss. 2018. “Improving Performance of Spatio-Temporal Machine
Learning Models Using Forward Feature Selection and Target-Oriented
Validation.” *Environmental Modelling & Software* 101: 1–9.
<https://doi.org/10.1016/j.envsoft.2017.12.001>.

Pebesma, Edzer J. 2004. “Multivariable Geostatistics in s: The Gstat
Package.” *Computers & Geosciences* 30 (7): 683–91.
<https://doi.org/10.1016/j.cageo.2004.03.012>.

Roberts, David R., Volker Bahn, Simone Ciuti, et al. 2017.
“Cross-Validation Strategies for Data with Temporal, Spatial,
Hierarchical, or Phylogenetic Structure.” *Ecography* 40 (8): 913–29.
<https://doi.org/10.1111/ecog.02881>.
