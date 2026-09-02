# agriGeoStatFlow: Spatial Sampling Design and the Next Campaign

## 1. Why sampling design belongs inside a geostatistical workflow

A geostatistical map begins before the first variogram is calculated. It
begins when locations are chosen. A campaign that over-samples
accessible high-yield areas, misses wet depressions, avoids distant
field corners, or concentrates measurements along roads changes the
information available to every later model. No interpolation method can
recreate information that the design never collected.

Version 0.3.0 therefore treats sampling design as a first-class stage
rather than an external preprocessing task. The package uses one data
model for candidate locations, selected sites, model fitting and
subsequent validation. A selected design is not returned as an anonymous
set of coordinates. It is returned as a `GeoStatDesign` object that
records method, inferential mode, inclusion probabilities when they
exist, seed, optional backend object, diagnostics and provenance.

The central design rule is:

**Choose the inferential goal before choosing the spatial design.
Probability sampling, covariate coverage and model-driven infill solve
different problems.**

Spatially balanced probability sampling is motivated by the efficiency
gained when sample locations are well spread while retaining a
probability-sampling basis (Stevens and Olsen 2004). The local pivotal
approach provides a practical way to select spatially balanced samples
under equal or unequal inclusion probabilities (Grafström et al. 2012).
Conditioned Latin hypercube sampling instead seeks to reproduce the
multivariate distribution of ancillary information and is widely useful
for digital soil mapping campaigns (Minasny and McBratney 2006). These
methods are complementary. They are not interchangeable inferentially.

The examples in this vignette use the frozen synthetic candidate grid
`agri_sampling_covariates`. It contains coordinates plus elevation,
slope, NDVI, topographic wetness index and a simple accessibility-cost
surrogate. The values are instructional and must not be interpreted as
field evidence.

## 2. Learning objectives

After completing this vignette, the reader should be able to:

1.  distinguish a finite candidate population from a polygon sampling
    frame;
2.  explain why a regular or hexagonal layout is not automatically a
    probability sample;
3.  construct first-order inclusion probabilities from ancillary
    covariates;
4.  verify that inclusion probabilities are bounded and sum to the
    requested sample size;
5.  draw a spatially balanced probability sample with the local pivotal
    method;
6.  explain the inferential meaning stored in a `GeoStatDesign` object;
7.  use cLHS when covariate-space coverage is the campaign objective;
8.  preserve legacy sampling locations in a new design;
9.  recognize why cost constraints can alter coverage objectives;
10. create compact spatial partitions for local modeling or operational
    organization;
11. compare spatial spread diagnostics without treating one scalar
    metric as a universal optimum;
12. use a kriging standard-error surface to guide a later campaign;
13. apply a protection radius around legacy sites;
14. distinguish a model-driven next campaign from a design-based survey;
15. report seeds, candidate frame, covariates and design class
    reproducibly.

## 3. Load the candidate population

``` r

library(agriGeoStatFlow)

cand <- gs_data(
  "agri_sampling_covariates",
  coords = c("x", "y"),
  crs = 31985
)

cand
```

A candidate population represents all locations from which the algorithm
is allowed to select. For a raster-derived campaign this may be the set
of raster-cell centers. For a management zone it may be a dense grid
constrained to accessible land. For an existing monitoring network it
may be a finite list of feasible installations.

Before design, check the CRS:

``` r

gs_crs_check(
  cand,
  require_projected = TRUE,
  action = "error"
)
```

Distances used for spatial balance must have physical meaning. A pair of
longitude and latitude columns should not be passed as if their
Euclidean separation were measured in metres.

## 4. Start by declaring the design goal

The declaration helper does not select sites. It records the intended
design.

``` r

s1 <- sampling_spec(
  method = "balanced",
  n = 80,
  seed = 260901
)

s1
```

A balanced design is labelled `design_based` because it is generated
from prescribed first-order inclusion probabilities through a
probability-sampling algorithm.

Contrast this with cLHS:

``` r

s2 <- sampling_spec(
  method = "clhs",
  n = 80,
  covariates = c("elevation_m", "slope_deg", "ndvi", "twi"),
  seed = 260901
)

s2
```

The cLHS specification is labelled `calibration`. This does not make
cLHS inferior. It communicates that the design is optimized to represent
ancillary-variable distributions rather than to provide the same
probability-sampling basis as a design with known inclusion
probabilities.

Regular and hexagonal layouts are labelled `geometric`. Their spatial
coverage can be excellent, but geometric regularity by itself does not
supply first-order inclusion probabilities for design-based inference.

## 5. Inclusion probabilities are scientific inputs

Suppose a campaign should give additional selection opportunity to high
wetness-index and high-slope locations because these domains are rare
but agronomically important. A probability surface can be constructed
from the ancillary variables.

``` r

p <- gs_inclusion_probs(
  cand,
  formula = ~ twi + slope_deg,
  weights = c(2, 1),
  n = 80
)

range(p)
sum(p)
```

For normalized probabilities, the package enforces three basic
contracts:

- every probability must lie in `[0, 1]`;
- the vector must have one value for every candidate;
- the probabilities must sum to the requested sample size.

The weighted covariate score is internally scaled before normalization.
The function does not claim that a particular weighting rule is
statistically optimal. Weights express campaign priorities and should be
documented.

A uniform design uses equal probabilities:

``` r

p_equal <- gs_inclusion_probs(
  cand,
  n = 80
)

unique(round(p_equal, 8))
```

**Interpretation.** Unequal inclusion probabilities do not mean that the
algorithm is free to choose preferred points deterministically. They
change the probability with which population units enter the sample. The
spatially balanced algorithm then attempts to spread those selections
over the candidate space.

## 6. Spatially balanced probability sampling

When `BalancedSampling` is installed, version 0.3.0 delegates the
balanced draw to `BalancedSampling::lpm2()`.

``` r

if (requireNamespace("BalancedSampling", quietly = TRUE)) {
  design_bal <- gs_sample(
    cand,
    n = 80,
    method = "balanced",
    probs = p,
    seed = 260901
  )

  design_bal
}
```

The local pivotal method supports prescribed inclusion probabilities and
selects a fixed-size sample when they sum to an integer sample size
(Grafström et al. 2012). `agriGeoStatFlow` does not replace that
numerical engine. It validates the inputs, records the design class and
returns selected sites in the same `sf` framework used by later
geostatistical functions.

A balanced design may also use auxiliary covariates when constructing
the balancing space:

``` r

if (requireNamespace("BalancedSampling", quietly = TRUE)) {
  design_bal_aux <- gs_sample(
    cand,
    n = 80,
    method = "balanced",
    probs = p,
    covariates = c("elevation_m", "ndvi"),
    seed = 260901
  )
}
```

Coordinates remain part of the spread criterion. Standardized auxiliary
columns can be appended to the balancing space when the campaign
requires simultaneous geographical and ancillary-variable coverage.

## 7. Why the package refuses a shortcut

This request is intentionally rejected:

``` r

gs_sample(
  cand,
  n = 80,
  method = "random",
  probs = p,
  seed = 260901
)
```

The base simple-random-sampling route cannot guarantee arbitrary unequal
inclusion probabilities. Silently passing weighted probabilities to
[`sample()`](https://rdrr.io/r/base/sample.html) would create a
different sampling mechanism and could misrepresent the inferential
design. The recovery message tells the analyst to use the balanced
probability-sampling route.

This is an example of a broader package principle: a convenient-looking
result is not returned when its statistical meaning would differ from
the declared design.

## 8. Conditioned Latin hypercube sampling

Digital soil mapping often begins with exhaustive or near-exhaustive
ancillary layers such as elevation, terrain derivatives, remotely sensed
vegetation indices and parent-material classes. cLHS was developed to
select a limited number of sites while covering the multivariate
distributions of those ancillary variables (Minasny and McBratney 2006).

``` r

if (requireNamespace("clhs", quietly = TRUE)) {
  design_clhs <- gs_sample(
    cand,
    n = 80,
    method = "clhs",
    covariates = c(
      "elevation_m",
      "slope_deg",
      "ndvi",
      "twi"
    ),
    seed = 260901
  )

  design_clhs
}
```

The resulting object is labelled `calibration`. This label is important
in a thesis or article. A cLHS design can be excellent for training a
spatial prediction model because it covers environmental gradients. That
objective differs from estimating a finite-population mean under a
specified probability design.

### 8.1 Preserve legacy sites

A second campaign may have to retain previous sampling sites for
temporal comparability.

``` r

legacy <- cand[c(25, 240, 460, 710), ]

if (requireNamespace("clhs", quietly = TRUE)) {
  design_clhs_legacy <- gs_sample(
    cand,
    n = 80,
    method = "clhs",
    covariates = c("elevation_m", "ndvi", "twi"),
    legacy = legacy,
    seed = 260901
  )
}
```

In version 0.3.0 every legacy point must coincide with an available
candidate location. This conservative rule prevents an apparently
retained point from actually being replaced by its nearest grid cell
without disclosure.

### 8.2 Cost constraints

Accessibility can be represented by a candidate column:

``` r

if (requireNamespace("clhs", quietly = TRUE)) {
  design_cost <- gs_sample(
    cand,
    n = 80,
    method = "clhs",
    covariates = c("elevation_m", "ndvi", "twi"),
    cost = "road_cost",
    seed = 260901
  )
}
```

Cost is not a nuisance that can be ignored after a mathematically ideal
design is selected. If field crews cannot reach sites, the realized
campaign differs from the nominal design. Therefore access constraints
belong in the planning stage and must be reported.

## 9. Geometric designs remain useful

For regular agronomic fields a regular or hexagonal layout can be
operationally attractive.

``` r

design_reg <- gs_sample(
  cand,
  n = 81,
  method = "regular",
  seed = 260901
)

design_hex <- gs_sample(
  cand,
  n = 81,
  method = "hexagonal",
  seed = 260901
)
```

The finite-grid implementation creates deterministic or systematic
spacing over the candidate set. When the input is a polygon, the route
delegates point generation to
[`sf::st_sample()`](https://r-spatial.github.io/sf/reference/st_sample.html).

Use these designs when geometric coverage is the objective, but report
them as geometric layouts unless an explicit randomization mechanism
provides a probability design.

## 10. Diagnose spatial spread

``` r

if (exists("design_bal")) {
  bal_diag <- gs_balance(design_bal)
  bal_diag
}
```

Version 0.3.0 reports nearest-neighbor spread summaries under one
diagnostics object. These measures are descriptive. A larger median
nearest-neighbor distance may indicate broader spread, while a lower
coefficient of variation may indicate more even local spacing.

Do not select a design only because one distance statistic is largest. A
design can be spatially even while poorly covering an important
environmental gradient. Conversely, cLHS can represent feature space
well while leaving some geographic gaps. The diagnostics should be
interpreted against the campaign goal.

## 11. Compact spatial partitions

Some workflows require compact groups rather than selected sites.
Examples include organizing field crews, creating local model windows,
constructing spatial folds, or defining subsets for later
empirical-Bayesian style procedures.

``` r

parts <- gs_partition(
  cand,
  n_groups = 12,
  min_n = 50,
  seed = 260901
)

parts
```

The 0.3.0 implementation uses projected coordinates and repeated-start
k-means. It then checks the minimum group size. The object records the
assignment vector, group membership, centers and sizes.

A compact partition is not a sampling design. It does not give selected
sites or inclusion probabilities. It is a spatial organization of an
existing point set.

## 12. Close the loop: design the next campaign from uncertainty

The most important integration in this release occurs after a model has
already been fitted. Suppose an initial soil-pH survey has produced a
kriging model and a finite candidate grid. The standard-error surface
identifies locations where the fitted model is least certain under its
assumptions.

``` r

soil <- gs_data(
  "agri_soil_grid",
  response = "pH",
  coords = c("x", "y"),
  crs = 31985
)

fit <- gs_interpolate(
  soil,
  pH,
  method = "ok"
)
```

For a candidate grid represented as points:

``` r

if (requireNamespace("BalancedSampling", quietly = TRUE)) {
  next_design <- gs_next_campaign(
    fit,
    n = 30,
    method = "balanced",
    target = "se",
    grid = cand,
    seed = 260901
  )
}
```

The bridge performs four explicit operations:

1.  predicts standard error at every candidate location;
2.  converts non-negative uncertainty into inclusion-probability scores;
3.  normalizes those probabilities to the desired sample size;
4.  draws a spatially balanced sample.

This is not the same as selecting the 30 cells with the largest standard
errors. Pure ranking can cluster points in one poorly sampled region.
Spatial balancing preserves the uncertainty target while discouraging
redundant neighboring selections.

### 12.1 Protect existing locations

Repeatedly sampling the same neighborhood may be undesirable when the
aim is spatial infill.

``` r

if (requireNamespace("BalancedSampling", quietly = TRUE)) {
  next_design_protected <- gs_next_campaign(
    fit,
    n = 30,
    target = "variance",
    grid = cand,
    legacy = soil,
    protection_radius = 100,
    seed = 260901
  )
}
```

Candidates inside the declared radius of a legacy site receive zero
score before probability normalization. The radius is expressed in the
projected coordinate units and must be justified in relation to sampling
support and field logistics.

## 13. Three agronomic design examples

### 13.1 Soil fertility survey

A municipality-wide soil survey has exhaustive terrain and
remote-sensing covariates but a limited laboratory budget. cLHS can be
used to cover elevation, wetness, slope and vegetation-index
distributions. Existing historical profiles can be retained as legacy
sites. The result should be described as a model-calibration design.

### 13.2 Irrigation sensor network

A finite set of feasible sensor positions is known and the objective
includes network-wide summaries in addition to spatial prediction. A
spatially balanced probability sample with prescribed inclusion
probabilities can disperse sensors while maintaining a
probability-sampling basis. Locations with high irrigation-management
importance can receive larger inclusion probabilities, provided that the
probabilities and target population are fully reported.

### 13.3 Follow-up salinity campaign

An initial electrical-conductivity map has a broad high-uncertainty band
near a drainage transition.
[`gs_next_campaign()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
can convert the standard-error surface into unequal inclusion
probabilities and select spatially balanced infill sites while
protecting existing cores. The new design is model-driven. Its validity
depends on the initial model, candidate frame and uncertainty surface,
so these must be retained in provenance.

## 14. Common mistakes

### 14.1 Calling cLHS a probability sample

The package labels it `calibration`. Preserve that description unless a
separate probability-sampling mechanism justifies another inferential
statement.

### 14.2 Building probabilities that do not sum to sample size

Use
[`gs_inclusion_probs()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
or verify externally supplied probabilities.
`gs_sample(method = "balanced")` rejects an inconsistent sum rather than
renormalizing an undocumented input silently.

### 14.3 Forgetting the candidate frame

The design is conditional on the population of feasible locations.
Removing inaccessible cells after selection changes the realized design.

### 14.4 Confusing spread with covariate coverage

Nearest-neighbor metrics describe geographic spacing. They do not prove
that rare soil-landscape classes are represented.

### 14.5 Selecting only the largest kriging variances

That can create spatial clusters. Model-driven infill should balance
information gain and redundancy.

### 14.6 Ignoring legacy-site purpose

Legacy sites may support temporal comparison, long-term monitoring or
calibration continuity. A design algorithm should not move them
silently.

## 15. Compact decision guide

| Scientific objective | Start with | Interpretation |
|----|----|----|
| Equal-probability survey | `gs_sample(method="balanced")` with equal `probs` | probability design |
| Unequal-priority probability survey | [`gs_inclusion_probs()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) + balanced sampling | probability design |
| Cover ancillary feature space | `gs_sample(method="clhs")` | calibration design |
| Regular field grid | `gs_sample(method="regular")` | geometric design |
| Hexagonal field coverage | `gs_sample(method="hexagonal")` | geometric design |
| Optimize against covariates | `gs_sample(method="annealing")` | calibration design |
| Create local spatial groups | [`gs_partition()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | partition, not sample |
| Add sites where model is uncertain | [`gs_next_campaign()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | model-driven infill |

## 16. Minimum reporting checklist

Before reporting a spatial sampling design, document:

target population or polygon frame;

candidate-grid generation and exclusions;

CRS and coordinate units;

requested and realized sample size;

design method;

inferential mode recorded by the design object;

inclusion probabilities and how they were constructed;

ancillary covariates and their weights;

legacy sites and reason for retaining them;

cost or access restrictions;

random seed;

optional backend and version;

spatial spread diagnostics;

whether the design is probability-based, calibration-oriented or
geometric;

if model-driven, the fitted model and uncertainty target used;

protection radius or other infill restrictions;

any field substitutions made after the nominal design was generated.

## 17. Integrated starter workflow

``` r

library(agriGeoStatFlow)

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

  print(design)
  print(gs_balance(design))
}
```

The result is not simply a point layer. It is a reproducible record of
why those locations were selected and which type of inference the design
can support.

## 17.1 Design diagnostics beyond a map of points

A useful design audit should consider at least three spaces. The first
is geographic space, where distances reveal clustering, gaps and edge
coverage. The second is covariate space, where elevation, slope,
vegetation and moisture proxies indicate whether important environmental
combinations are represented. The third is operational space, where
travel distance, land access, sampling cost and legacy infrastructure
determine whether the nominal sample can actually be realized.

These spaces can conflict. A design that is almost perfectly dispersed
geographically may undersample a narrow wetland class occupying only a
small part of the field. A cLHS design may reproduce ancillary quantiles
but place two sites close together because those nearby cells represent
rare combinations in feature space. A cost-constrained design may
sacrifice ideal coverage to avoid a route that cannot be visited safely.
The correct response is not to hide these trade-offs inside an
optimizer. It is to report the objective and compare the realized design
with that objective.

For teaching, a simple covariate-coverage table can be constructed
directly from the selected sites:

``` r

if (exists("design_bal")) {
  selected <- sf::st_drop_geometry(design_bal@sites)
  population <- sf::st_drop_geometry(cand)

  rbind(
    population = sapply(population[c("elevation_m", "ndvi", "twi")], mean),
    selected = sapply(selected[c("elevation_m", "ndvi", "twi")], mean)
  )
}
```

Means alone are not sufficient for cLHS diagnostics. Quantiles and joint
scatterplots are more informative because the design explicitly seeks
distributional coverage. For a probability design, inclusion
probabilities should also be retained so design-based estimators can be
constructed by an appropriate survey-analysis layer. Version 0.3.0
stores those probabilities but does not pretend that a geostatistical
prediction automatically becomes a design-based estimator.

## 17.2 Repeated campaigns and master-sample thinking

Long-term agricultural monitoring often requires more than one isolated
draw. Soil-carbon surveillance, salinity monitoring, erosion assessment
and irrigation-sensor maintenance can require rotating panels,
replacements and expansion of an existing network. In such settings, the
sequence of samples matters.

The 0.3.0 public adapter focuses on fixed-campaign designs through
`BalancedSampling`, cLHS and geometric layouts. The `spbal` package is
listed as an optional future-facing engine because master-sampling
methods provide a principled way to preserve spatial balance when
samples are extended over time. This functionality is not exposed as a
production verb in 0.3.0 because the package contract still needs to
define how master-sample ordering, replacement sites and accumulated
inclusion probabilities should be stored across campaign objects.

Until that contract is implemented, a user should not emulate master
sampling by simply drawing another independent balanced sample and
combining the two point sets. The union may have undesirable local
redundancy and does not automatically inherit the probability structure
intended for a coordinated master sample.

## 17.3 What should be frozen for reproducibility

A spatial design can change even when the final number of sites remains
the same. Changes in a candidate mask, raster resolution, road-access
layer, ancillary-variable preprocessing, random-number generator,
backend version or legacy-site list can all alter the selected
locations. Therefore a reproducible campaign archive should freeze more
than a seed.

At minimum retain the candidate population or its immutable hash, CRS,
exclusion mask, covariate values, inclusion-probability vector, method
specification, backend versions, seed, selected candidate identifiers
and any field substitutions. If a field team replaces a selected site
because it is inaccessible, record both the nominal and realized
locations. This distinction is scientifically important because the
realized sample, rather than the planned sample, generates the
observations used later.

The provenance stored in `GeoStatDesign` is a starting point. A
project-level workflow should complement it with campaign metadata such
as date, sampling depth, composite-sample protocol, laboratory method
and personnel constraints. The design object answers where and why sites
were selected. It does not replace a complete field-sampling protocol.

## Final perspective

The strongest geostatistical workflow does not begin by asking which
variogram model to fit. It begins by asking what population is being
sampled, what scientific variation must be represented, what inferential
statements are expected, which locations are feasible, and how the
resulting design will influence later prediction.

Version 0.3.0 connects those decisions to the same objects used for
mapping. The practical sequence is:

**define frame -\> declare inferential goal -\> construct probabilities
or coverage criteria -\> select sites -\> diagnose spread -\> collect
data -\> model spatial structure -\> quantify uncertainty -\> design the
next campaign.**

That loop is more informative than treating sampling and interpolation
as unrelated tasks. It also makes limitations visible. A probability
design should remain identifiable as such. A calibration design should
not be relabelled after the fact. A model-driven infill campaign should
retain the model that generated its priorities. Reproducibility begins
at site selection, not at the final map.

### Closing reporting note

If field implementation differs from the nominal design, retain both
versions. Replacing a point because of access, standing water, crop
damage or landowner restriction changes the realized sampling process.
The final analysis should identify these deviations rather than silently
editing the frozen design object.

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

For the concepts in `v07-spatial-sampling-design`, the practical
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

### Connection to version 0.6.0: Sampling design and validation design are different

The locations selected for a new campaign and the locations held out for
validation solve different design problems. A spatially balanced sample
aims to collect information efficiently; a blocked cross-validation
design asks how prediction transfers when nearby information is
unavailable. Version 0.6.0 keeps these objects separate even though both
use spatial geometry. This distinction is especially important when a
legacy campaign is already clustered. A balanced next campaign can
improve future coverage, while current model performance should still be
assessed with a validation scheme representing the intended prediction
target.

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

Automated model search should not be confused with automated sampling
design. The 0.3.0 design objects preserve whether a campaign supports
design-based inference, calibration-oriented coverage or geometric
spacing. Version 0.9.0 uses those observations as the support for
candidate comparison but does not retroactively change the design class
because one model validates better.

The engine registry can help identify optional sampling engines
installed on a laboratory computer, while keeping them detached from the
namespace. This is useful when reproducing a campaign design on another
machine.
[`gs_provenance()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
can also fingerprint a `GeoStatDesign`, including its stored metadata
and a signature of selected sites, so a future field season can verify
whether the same design object is being reused.

For adaptive next-campaign planning, keep selection uncertainty separate
from model-selection uncertainty. A ranked prediction model may inform
where uncertainty is large, but campaign design still requires explicit
inclusion-probability or calibration logic.

The same principle applies when old sampling sites are carried into a
new campaign. Provenance can verify the selected-site object, but the
inclusion mechanism and inference class remain scientific metadata that
should be reported directly rather than inferred later from the
coordinates.

This separation should remain explicit in every automated report and
every future adaptive campaign.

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

Grafström, Anton, Niklas L. P. Lundström, and Lina Schelin. 2012.
“Spatially Balanced Sampling Through the Pivotal Method.” *Biometrics*
68 (2): 514–20. <https://doi.org/10.1111/j.1541-0420.2011.01699.x>.

Minasny, Budiman, and Alex B. McBratney. 2006. “A Conditioned Latin
Hypercube Method for Sampling in the Presence of Ancillary Information.”
*Computers & Geosciences* 32 (9): 1378–88.
<https://doi.org/10.1016/j.cageo.2005.12.009>.

Stevens, Don L., and Anthony R. Olsen. 2004. “Spatially Balanced
Sampling of Natural Resources.” *Journal of the American Statistical
Association* 99 (465): 262–78.
<https://doi.org/10.1198/016214504000000250>.
