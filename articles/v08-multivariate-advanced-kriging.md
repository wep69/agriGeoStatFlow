# agriGeoStatFlow: Multivariate, Indicator, Probability and Disjunctive Kriging

## 1. Why this tutorial exists

Many agronomic mapping questions are not adequately represented by a
single continuous response predicted independently of everything else.
Soil phosphorus may co-vary with pH or clay content. A
disease-management decision may depend on the probability that severity
exceeds a threshold rather than the expected severity. A salinity map
may need cumulative probabilities at several agronomic limits. A
multivariate analysis may improve prediction only if direct and
cross-covariance models form a valid joint covariance system.

Version 0.3.0 adds four related but distinct capabilities:

1.  direct and cross-variography for several variables;
2.  linear models of coregionalization and cokriging;
3.  indicator and probability kriging for threshold-oriented questions;
4.  a native bi-Gaussian disjunctive-kriging implementation that remains
    explicitly release-gated until independent numerical validation is
    executed locally.

The package does not present these as a hierarchy in which a more
complicated method is automatically better. The central rule is:

**Use multivariate or threshold-oriented geostatistics only when the
scientific estimand changes or when a secondary variable contributes
defensible spatial information. Validate the joint model before
interpreting the map.**

The classical multivariable engine is `gstat`, whose data model and
multivariable covariance architecture are documented by Pebesma (2004).
The disjunctive route follows the bi-Gaussian Hermite-factor exposition
of Ortiz et al. (2005), but its numerical certification is deliberately
separated from source-code availability.

## 2. Learning objectives

After completing this vignette, the reader should be able to:

1.  distinguish a direct variogram from a cross-variogram;
2.  identify why paired observations are required by the 0.3.0
    multivariate route;
3.  fit a linear model of coregionalization using one common structure;
4.  explain positive-semidefinite coregionalization matrices;
5.  inspect the minimum eigenvalue diagnostic returned after LMC
    fitting;
6.  fit cokriging with one primary and one or more secondary variables;
7.  compare primary-variable cokriging predictions with a univariate
    baseline;
8.  create threshold indicators without confusing them with continuous
    predictions;
9.  request several cumulative threshold probabilities through indicator
    kriging;
10. explain order-relation violations and the isotonic correction used
    in 0.3.0;
11. fit probability kriging at a single threshold;
12. distinguish indicator kriging from probability kriging;
13. state the bivariate-Gaussian assumption underlying the package’s
    disjunctive route;
14. run the bivariate diagnostic before experimental DK validation;
15. understand why
    [`gs_disjunctive()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
    is blocked by default in the source candidate;
16. report probability surfaces with thresholds, direction of
    probability and validation caveats.

## 3. Prepare a multivariate agronomic dataset

``` r

library(agriGeoStatFlow)

soil <- gs_data(
  "agri_soil_grid",
  response = "pH",
  coords = c("x", "y"),
  crs = 31985
)
```

For illustration, suppose the dataset contains pH, phosphorus and clay
percentage. The package requires each requested variable to be numeric
and paired at the same points for the current LMC route.

``` r

vars <- c("pH", "P_mg_dm3", "clay_g_kg")
soil[vars]
```

Complete pairing is intentionally conservative in 0.3.0. More general
multivariate missing-data patterns require choices about which pair sets
contribute to each cross-variogram and how that affects admissibility.
Those extensions should not be introduced silently.

## 4. Direct and cross-variograms

For two spatial variables, the direct variograms describe
within-variable spatial continuity. The cross-variogram summarizes how
increments in one variable co-vary with increments in the other over
separation distance.

``` r

xv <- gs_cross_variogram(
  soil,
  pH,
  secondary = c("P_mg_dm3", "clay_g_kg"),
  lag = 100,
  n_lags = 12
)

xv
```

The returned `GeoStatVariogram` retains the empirical table and the
multivariable `gstat` object needed by the next stage. The `settings`
record preserves the primary variable, secondary variables, lag design
and the fact that cross-components were requested.

Directional cross-variography can be requested when sampling geometry
and process knowledge support it:

``` r

xv45 <- gs_cross_variogram(
  soil,
  pH,
  secondary = "P_mg_dm3",
  lag = 100,
  n_lags = 12,
  direction = 45
)
```

**Interpretation.** A visible cross-variogram is not sufficient evidence
that a secondary variable will improve cokriging. The cross-structure
must be jointly admissible, and predictive improvement should be
evaluated against a suitable univariate baseline.

## 5. Linear model of coregionalization

A collection of separately fitted direct and cross-variograms can
violate covariance constraints even when each curve looks plausible. The
linear model of coregionalization represents the multivariate covariance
structure with shared basic variogram structures and coregionalization
matrices.

``` r

lmc <- gs_lmc(
  xv,
  models = "Sph"
)

lmc
```

The 0.3.0 adapter delegates numerical fitting to
[`gstat::fit.lmc()`](https://r-spatial.github.io/gstat/reference/fit.lmc.html).
The engine projects coefficient matrices to the positive-semidefinite
space during fitting. `agriGeoStatFlow` then reconstructs the sill
matrices and inspects their eigenvalues.

``` r

lmc@diagnostics$min_eigenvalue
lmc@eigenvalues
```

If a materially negative eigenvalue remains beyond numerical tolerance,
the package stops rather than returning a cokriging object that fails
the covariance contract.

Version 0.3.0 intentionally restricts the public LMC shortcut to a
common first variogram family. Requests containing several model names
trigger a warning and use the first family. Fully nested multi-structure
LMCs require a larger numerical validation battery and are not disguised
as completed functionality.

## 6. Cokriging under the common prediction grammar

``` r

fit_cok <- gs_interpolate_multi(
  soil,
  primary = pH,
  secondary = c("P_mg_dm3", "clay_g_kg"),
  method = "cok",
  variogram = lmc
)
```

The engine fit remains available:

``` r

raw_cok <- gs_engine_fit(fit_cok)
raw_cok
```

Prediction uses the same verb as the univariate families:

``` r

new_sites <- soil[1:10, ]

pred_cok <- gs_predict(
  fit_cok,
  new_sites,
  type = "prediction"
)

pred_cok
```

The adapter selects the primary variable by name rather than taking the
first backend prediction column. This matters because a multivariable
`gstat` prediction can contain estimates and variances for every modeled
variable.

### 6.1 Compare with ordinary kriging

``` r

fit_ok <- gs_interpolate(
  soil,
  pH,
  method = "ok"
)

pred_ok <- gs_predict(
  fit_ok,
  new_sites
)
```

A useful comparison asks whether the secondary variables improve
predictive performance at locations where they are informative. It
should not ask which fitted map appears smoother. Spatial
cross-validation must respect the intended prediction setting, including
whether secondary-variable values would actually be known at target
locations.

## 7. Indicator kriging: several cumulative thresholds

Suppose an agronomic pH decision uses thresholds 5.5 and 6.0. Define the
target explicitly as the probability that pH is less than or equal to
each threshold.

``` r

fit_ik <- gs_indicator(
  soil,
  pH,
  thresholds = c(5.5, 6.0)
)

p_ik <- gs_predict(
  fit_ik,
  new_sites,
  type = "probability"
)

p_ik
```

Each response is converted to a binary indicator:

``` math
I_c(s) = \begin{cases}
1, & Z(s) \le c,\\
0, & Z(s) > c.
\end{cases}
```

An empirical variogram and fitted spherical starting model are built
separately for each threshold in the 0.3.0 route. The resulting
estimates are clamped to `[0,1]` because a probability surface cannot be
interpreted outside that domain.

### 7.1 Order relations

For thresholds `c1 < c2`, a valid cumulative distribution must satisfy

``` math
P\{Z(s) \le c_1\} \le P\{Z(s) \le c_2\}.
```

Separate indicator-kriging models can violate that order numerically.
Version 0.3.0 applies a row-wise isotonic correction when several
ordered thresholds are predicted.

This correction repairs cumulative ordering. It does not prove that the
entire estimated conditional distribution is well calibrated.
Threshold-wise validation remains necessary.

## 8. Probability kriging: combine original values and one indicator

Probability kriging uses the threshold indicator together with the
original continuous variable in a bivariate cokriging system.

``` r

fit_pk <- gs_probability(
  soil,
  pH,
  threshold = 5.5
)

p_pk <- gs_predict(
  fit_pk,
  new_sites,
  type = "probability"
)

p_pk
```

The implementation creates the original response and indicator as two
variables in `gstat`, estimates their direct and cross-variograms, fits
an LMC, then extracts the indicator prediction.

The output column is named to preserve probability direction, for
example `prob_le_5.5`. This is preferable to a generic column called
`probability`, because `P(Z <= c)` and `P(Z > c)` are different
agronomic statements.

## 9. Indicator kriging versus probability kriging

The methods should not be selected from their names alone.

| Question | Indicator kriging | Probability kriging |
|----|----|----|
| Uses binary threshold indicator | yes | yes |
| Uses original continuous value jointly | no | yes |
| Several thresholds in one public call | yes | no in 0.3.0 |
| Requires cross-covariance with original variable | no | yes |
| Main output | cumulative threshold probability | cumulative threshold probability |

Probability kriging can use information in the original variable beyond
the binary classification, but that advantage depends on a defensible
bivariate model. Indicator kriging is simpler and can be repeated across
several thresholds, but separate models may need order correction.

## 10. Bivariate-Gaussian diagnostics before disjunctive kriging

The bi-Gaussian disjunctive route works on normal-score transformed
values and a bivariate Gaussian assumption for paired spatial values.
Version 0.3.0 provides a diagnostic before the experimental fit.

``` r

biv <- gs_check_bivariate(
  soil,
  pairs = "pH",
  simulations = 999,
  seed = 260901
)

biv
```

The current diagnostic constructs nearest-neighbor pairs in normal-score
space, estimates their correlation and computes Mardia-style bivariate
skewness and kurtosis summaries. A simulation reference under a
bivariate normal model with the estimated correlation provides
descriptive tail areas.

These diagnostics are not a universal hypothesis-test certificate.
Nearest-neighbor pairing is a practical screening device. Bivariate
Gaussian behavior may vary with lag, direction or local domain. The
purpose of the function is to prevent the strongest distributional
assumption in DK from remaining invisible.

## 11. Why disjunctive kriging is gated in 0.3.0

The source contains a Hermite-factor implementation based on the
bi-Gaussian construction described by Ortiz et al. (2005). Normal-score
data are expanded in normalized probabilists’ Hermite polynomials. Each
nonconstant Hermite factor is predicted by simple kriging. Indicator
coefficients for a Gaussian cutoff are then used to reconstruct
cumulative local probabilities.

The ordinary public call stops deliberately:

``` r

gs_disjunctive(
  soil,
  pH,
  thresholds = c(5.5, 6.0)
)
```

The error class is `agrigeostat_error_numerical`. The message explains
that the source route exists but its independent numerical release gate
has not been executed in the current build environment.

For local validation only:

``` r

fit_dk_test <- gs_disjunctive(
  soil,
  pH,
  thresholds = c(5.5, 6.0),
  n_hermite = 20,
  allow_experimental = TRUE
)
```

This distinction is intentional. An advanced method should not become
apparently production-ready merely because code has been written. The
release gate requires analytic coefficient checks, simulation with known
Gaussian targets, probability boundedness and monotonicity, sensitivity
to Hermite truncation, and comparison with an independent reference
implementation or reproducible published example.

Until those checks pass locally, DK output must be described as
experimental validation output rather than a certified package result.

## 12. The Hermite probability target

For a standard-normal transformed process `Y(s)` and cutoff `y_c`, the
cumulative indicator is

``` math
I\{Y \le y_c\}.
```

With normalized probabilists’ Hermite functions `H_n`, its nonconstant
expansion coefficients follow from Gaussian integration:

``` math
a_n(y_c) = -\frac{\phi(y_c)}{\sqrt{n}}H_{n-1}(y_c), \qquad n \ge 1.
```

The reconstructed cumulative probability uses

``` math
\widehat{P}(Y(s_0) \le y_c) = \Phi(y_c) + \sum_{n=1}^{N} a_n(y_c)\widehat{H_n}(s_0).
```

This explicit direction is important. Using coefficients for an
exceedance indicator with a cumulative baseline, or reversing the sign
convention, produces a mathematically inconsistent probability. The
0.3.0 numerical validation script therefore includes coefficient
identities as a separate gate before spatial predictions are compared.

## 13. Three agronomic examples

### 13.1 Soil phosphorus with pH and clay as secondary information

Phosphorus availability often reflects both measured nutrient levels and
soil chemical/physical context. A cokriging analysis can examine whether
pH and clay provide spatially structured secondary information. The
workflow should compare direct and cross-variograms, inspect LMC
admissibility, predict phosphorus as the primary target and compare
predictive error against univariate kriging.

A high cross-correlation alone does not guarantee improvement. A
secondary variable may be redundant with the primary sampling geometry,
measured with different support, or unavailable at prediction sites.

### 13.2 Probability of acidity below a liming threshold

If a management decision is triggered below a defined pH threshold, the
estimand is a probability map rather than a smooth map of expected pH.
[`gs_indicator()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
can estimate probabilities for several pH limits.
[`gs_probability()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
can use the original pH values jointly with one indicator. The report
should state the threshold, probability direction, validation scheme and
whether order-relation correction was needed.

### 13.3 Salinity risk classes

Electrical conductivity can have several agronomic thresholds associated
with increasing crop sensitivity. Multi-threshold indicator kriging can
provide a cumulative set of probabilities. Differences between adjacent
cumulative probabilities can later form interval-class probabilities,
but those derived classes should be checked for non-negativity and
sum-to-one behavior before interpretation.

## 14. Common mistakes

### 14.1 Fitting direct and cross-variograms independently without admissibility checks

A set of individually plausible curves can imply an invalid joint
covariance model. Use an LMC and inspect the coregionalization
eigenvalues.

### 14.2 Adding weak secondary variables because cokriging is available

Cokriging is not automatically better than ordinary kriging. Secondary
variables should have scientific meaning, appropriate support and
demonstrable predictive contribution.

### 14.3 Reading an indicator prediction as a continuous-value prediction

A value of `0.8` on `prob_le_5.5` is a modeled cumulative probability,
not predicted pH `0.8`.

### 14.4 Forgetting probability direction

Always state whether the map is `P(Z <= c)` or `P(Z > c)`. The package
names cumulative columns explicitly to reduce this ambiguity.

### 14.5 Ignoring crossing probability curves

Several threshold models can violate cumulative order. Version 0.3.0
applies isotonic ordering, but the need for a correction should still be
reported in a detailed analysis.

### 14.6 Treating DK as certified because an experimental flag exists

`allow_experimental = TRUE` exists for numerical validation. It is not
an endorsement for routine scientific reporting before the release gate
passes.

## 15. Validation strategy by method

| Method | Minimum numerical check |
|----|----|
| cross-variogram | equality with direct `gstat::variogram(..., cross=TRUE)` |
| LMC | agreement with [`gstat::fit.lmc()`](https://r-spatial.github.io/gstat/reference/fit.lmc.html) plus eigenvalue check |
| cokriging | primary prediction equality with fitted raw `gstat` object |
| IK | direct threshold-model equality, bounded probabilities, cumulative ordering |
| PK | raw bivariate indicator prediction equality and boundedness |
| DK | analytic Hermite identities, simulation truth, truncation sensitivity, independent reference comparison |

A single RMSE value is not enough for this module. Some failures concern
mathematical admissibility rather than predictive ranking.

## 16. Minimum reporting checklist

Document:

primary and secondary variables;

measurement support for every variable;

paired-data rule and missing-data handling;

lag width, cutoff and directional settings;

direct and cross-variogram structures;

LMC family and fitting backend;

coregionalization eigenvalue diagnostics;

cokriging target and secondary data available at prediction sites;

univariate comparison model;

indicator thresholds;

direction of reported probability;

whether cumulative order correction was applied;

probability-kriging LMC details;

bivariate-Gaussian screening if DK is evaluated;

Hermite truncation order for experimental DK;

numerical-validation status of the method;

prediction-validation scheme;

backend and package versions;

limits on extrapolation and transfer to unsampled domains.

## 17. Integrated multivariate starter workflow

``` r

library(agriGeoStatFlow)

soil <- gs_data(
  "agri_soil_grid",
  response = "pH",
  coords = c("x", "y"),
  crs = 31985
)

xv <- gs_cross_variogram(
  soil,
  pH,
  secondary = "P_mg_dm3"
)

lmc <- gs_lmc(
  xv,
  models = "Sph"
)

fit_cok <- gs_interpolate_multi(
  soil,
  primary = pH,
  secondary = "P_mg_dm3",
  variogram = lmc
)

fit_ik <- gs_indicator(
  soil,
  pH,
  thresholds = c(5.5, 6.0)
)

fit_pk <- gs_probability(
  soil,
  pH,
  threshold = 5.5
)
```

The three fitted objects answer different questions. Cokriging predicts
the continuous primary response using secondary spatial information.
Indicator kriging predicts cumulative threshold probabilities.
Probability kriging predicts one threshold indicator while using the
original response jointly. They belong under a common geostatistical
grammar because they share spatial-structure and prediction concepts,
not because their estimands are identical.

## 17.1 Support compatibility in multivariate geostatistics

Cokriging is most defensible when the primary and secondary measurements
refer to compatible spatial support. This condition can be easy to
overlook in agronomy. A laboratory pH value from a composite 0 to 20 cm
soil sample, a clay estimate from a profile horizon, an
apparent-electrical-conductivity reading integrating a larger soil
volume and an NDVI pixel do not observe exactly the same support even
when their coordinates coincide.

Version 0.3.0 checks variable names, pairing and covariance
admissibility, but it cannot infer whether supports are scientifically
compatible. The analyst must document this. When supports differ
materially, a cross-variogram can reflect both the underlying process
relationship and the change of support. A numerically valid LMC does not
solve that conceptual problem.

A practical report should therefore describe sampling depth or horizon,
composite radius, sensor footprint, raster resolution and temporal
alignment for every secondary source. If a secondary variable is
exhaustive on the prediction grid, state how its values were generated
there. If it is available only at the primary sample points, a cokriging
workflow that expects the secondary variable everywhere may not match
the intended operational prediction setting.

## 17.2 Cross-validation must reproduce the deployment scenario

The value of a secondary variable should not leak into validation in a
way that would be impossible for future prediction. Suppose pH is the
primary response and apparent electrical conductivity is measured
exhaustively by a proximal sensor. It is reasonable to retain
conductivity at validation locations because it will also be available
for future target cells. In contrast, if clay percentage is measured
only through laboratory analysis at the same soil cores as pH, treating
clay as known at every validation point may overstate future cokriging
performance unless a separate clay map is genuinely available.

The correct validation unit is therefore determined by the deployment
scenario, not only by the mathematical model. Version 0.3.0 exposes the
raw `gstat` model and common prediction objects, while more elaborate
multivariate spatial-fold contracts are scheduled for expansion with the
later resampling module. Until then, analysts should construct withheld
sets deliberately and document which secondary information is considered
available at prediction time.

## 17.3 Probability calibration is different from point-prediction accuracy

A threshold map should not be validated only by comparing its associated
continuous prediction with observed values. If the scientific product is
`P(pH <= 5.5)`, validation should assess the probability itself. Useful
summaries include Brier score, calibration by probability bins, event
frequency within predicted-risk groups and discrimination measures when
the event definition is scientifically appropriate.

A probability of 0.8 is not validated because eight out of ten
neighboring map cells look acidic. Calibration concerns repeated cases
or defensible withheld observations whose event status is known. Spatial
dependence complicates the apparent sample size, so uncertainty in
calibration summaries should not be treated as if all validation cases
were independent.

For several thresholds, cumulative probabilities should be monotone.
After isotonic correction, adjacent differences can be interpreted as
interval probabilities only if the full set remains coherent and
sufficiently dense for the intended class boundaries. A small set of two
or three agronomic thresholds often communicates more honestly than
dozens of finely spaced thresholds whose individual variograms are
weakly estimated.

## 17.4 Numerical release gates for advanced methods

A package-level release gate should distinguish four types of evidence.
First, analytic identities should be checked without spatial data. For
DK this includes recurrence relations for normalized Hermite
polynomials, orthonormal moments under Gaussian simulation and the sign
and magnitude of indicator-expansion coefficients. Second, deterministic
adapter equivalence should be checked against the underlying engine.
Cokriging predictions from the wrapper should equal predictions from the
stored `gstat` object to a declared tolerance.

Third, simulation truth should be used when no exact engine counterpart
exists. Gaussian random fields with known covariance and known
thresholds can reveal whether probability estimates are bounded,
monotone and approximately calibrated as sample size increases. Fourth,
an independent implementation or published worked example should be
reproduced where possible. Agreement across these layers is stronger
evidence than a visually plausible surface.

This is why
[`gs_disjunctive()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
remains gated. Source code, documentation and unit tests are necessary,
but they are not sufficient for a method whose correctness depends on
polynomial convention, transform direction and covariance assumptions.
The local validation script supplied with the release is designed to
turn that experimental route into a future certified route only after
these checks are executed and reviewed.

## Final perspective

Version 0.3.0 expands the package from univariate mapping to a more
complete decision-oriented workflow. The recommended sequence for
multivariate analysis is:

**inspect paired data -\> estimate direct/cross structure -\> fit
admissible LMC -\> predict primary variable -\> compare against
univariate baseline.**

For threshold analysis:

**define threshold and probability direction -\> fit indicator or
probability model -\> check boundedness and ordering -\> validate
threshold predictions -\> communicate probability rather than only the
expected response.**

For disjunctive kriging:

**screen the bi-Gaussian assumption -\> verify analytic coefficients -\>
execute the independent numerical gate -\> only then consider scientific
use.**

That last sequence is deliberately stricter. Advanced geostatistical
methods can produce convincing maps even when a sign convention,
covariance constraint or distributional assumption is wrong. The package
therefore treats mathematical validity and numerical validation as part
of the user-facing workflow rather than hidden implementation details.

### Reproducibility checkpoint for 0.3.0

Before moving to the next module, retain the input object, CRS, declared
variables, function call, relevant seed, backend availability and any
warnings. This checkpoint makes later comparisons interpretable and
prevents a changed sampling frame, transformed response or model
specification from being mistaken for the original analysis.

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

For the concepts in `v08-multivariate-advanced-kriging`, the practical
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

For repeated multivariate monitoring, preserve the distinction between
cross-variable dependence and temporal dependence; adding a time axis
does not turn a cross-variogram into a space-time covariance model.

### Connection to version 0.6.0: Uncertainty limits for advanced kriging in 0.6.0

The simulation module does not yet claim multivariate conditional
simulation for cokriging, indicator kriging, probability kriging or
experimental disjunctive kriging. Their prediction products remain
available, but
[`gs_simulate()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
refuses unsupported stochastic combinations rather than simulating only
the primary marginal field and presenting that result as multivariate
uncertainty. This release boundary is intentional. A future multivariate
simulator must preserve cross-covariance and threshold constraints, and
it will require numerical tests beyond those used for univariate
Gaussian simulation.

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

The public automated search in 0.9.0 is intentionally narrower than the
multivariate toolbox in this vignette. It does not automatically
enumerate LMC structures, cokriging variable sets, indicator thresholds
or disjunctive-kriging orders. These workflows involve additional
validity constraints that deserve dedicated candidate-generation and
numerical gates rather than a generic Cartesian product.

This limitation is a scientific safeguard. A future multivariate
automation layer should check positive-semidefinite coregionalization
matrices, harmonize cross-variogram support and validate
primary-variable prediction under a common multivariate fold design.
Until then, use the explicit functions described here and compare
defensible alternatives manually.

[`geostat_engines()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
can still show which R/Python engines declare multivariate or kriging
capabilities, but a registry capability is not a promise of public
adapter equivalence. Provenance should record the actual engine object
and software version used for the accepted multivariate analysis.

For teaching and review, this boundary is useful: automation is allowed
only where the package can state precisely what was enumerated, how each
candidate was refitted, and which numerical validity conditions were
checked. Multivariate expansion will require the same standard before it
is promoted.

Until that gate exists, explicit multivariate modeling remains the
scientifically preferred and fully traceable route.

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

Ortiz, Julián M., Bora Oz, and Clayton V. Deutsch. 2005. “A Step by Step
Guide to Bi-Gaussian Disjunctive Kriging.” In *Geostatistics Banff
2004*, vol. 2. Springer.
<https://doi.org/10.1007/978-1-4020-3610-1_114>.

Pebesma, Edzer J. 2004. “Multivariable Geostatistics in s: The Gstat
Package.” *Computers & Geosciences* 30 (7): 683–91.
<https://doi.org/10.1016/j.cageo.2004.03.012>.
