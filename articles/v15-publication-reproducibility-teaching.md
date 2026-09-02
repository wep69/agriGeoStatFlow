# Publication, Reproducibility, and Guided Teaching in agriGeoStatFlow 1.0.0

## 1. Why communication enters at 1.0.0

A geostatistical workflow can be technically correct and still be
difficult to review, reproduce, or teach. A map may omit the support on
which prediction was made. A table may show rounded variogram parameters
without preserving the estimates from which it was created. A report may
state that cross-validation was performed without identifying whether
the folds were random, spatially blocked, buffered, or space-time. A
reproducibility archive may accidentally contain confidential farm
coordinates because an entire fit object was saved without considering
what it embeds.

Version 1.0.0 addresses this last stage of the workflow after the
estimation layers are already present. The release adds five public
functions:

``` r

gs_table()
gs_plot()
gs_report()
gs_reproducibility_bundle()
gs_tour()
```

They are deliberately not fitting functions. Their rule is:

**The scientific object is authoritative. Communication functions may
extract, format, visualize, document, or archive stored results, but
they do not silently refit the analysis.**

This separation supports reproducibility principles such as recording
how results were produced, preserving software versions and random
seeds, and keeping published results connected to computational outputs,
as emphasized by Sandve et al. (2013) and Wilson et al. (2017).

The examples in this vignette use frozen synthetic teaching datasets.
They demonstrate software behavior and reporting logic; they are not
agronomic field evidence.

## 2. Learning objectives

After completing this vignette, the reader should be able to:

1.  distinguish an authoritative numeric object from a formatted table;
2.  extract class-aware tables without refitting a model;
3.  explain why display rounding must not replace stored estimates;
4.  create observed-versus-predicted and residual validation plots;
5.  export raster figures at 600 dpi and preserve vector output for
    PDF/SVG;
6.  write a Markdown or Quarto report skeleton that separates methods,
    validation, interpretation and limitations;
7.  include provenance without embedding raw observations in the report;
8.  construct a reproducibility bundle with explicit raw-data policy;
9.  verify bundle-level SHA-256 checksums;
10. distinguish a provenance hash from a release hash and from the
    original data;
11. decide when prediction products may be distributed even when raw
    field data cannot;
12. use
    [`gs_tour()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_tour.md)
    to teach workflow order without triggering heavy engines;
13. explain why a guided tour does not replace the focused scientific
    vignette;
14. connect all 16 package blocks to the consolidated 1.0.0 grammar;
15. prepare a publication handoff that reports the numerical-validation
    status honestly.

## 3. The 1.0.0 output grammar

The final analysis grammar is:

**design -\> data -\> explore -\> structure -\> fit -\> validate -\>
predict -\> uncertainty -\> compare -\> diagnose -\> communicate -\>
next campaign**.

Communication is intentionally after validation. A smooth surface is not
promoted to a publication figure simply because it exists. The analyst
first decides whether the model is adequate for the stated target.
Likewise, a reproducibility bundle is not a substitute for validation.
It records and protects artifacts after the analyst has defined what
they mean.

A minimal example is:

``` r

library(agriGeoStatFlow)

soil <- gs_data(
  "agri_soil_grid",
  response = "pH",
  coords = c("x", "y"),
  crs = 31985
)

fit <- soil |>
  gs_spec(pH, method = "ok") |>
  gs_fit()

cv <- gs_cv(fit)
```

At this point `fit` and `cv` are scientific objects. The new functions
consume them:

``` r

gs_table(cv, component = "metrics")
gs_plot(cv, type = "observed_predicted")
gs_report(cv, "soil_pH_analysis.md")
gs_reproducibility_bundle(cv, "soil_pH_bundle")
```

## 4. Tables are views over stored numbers

Consider cross-validation metrics. The unformatted object contains
machine-precision numeric columns.

``` r

metrics <- gs_table(
  cv,
  component = "metrics",
  format = "data.frame"
)

str(metrics)
```

For manuscript text, display formatting can be requested:

``` r

gs_table(
  cv,
  component = "metrics",
  format = "markdown",
  digits = 3
)
```

The second operation does not mutate `cv@metrics`. `digits = 3` controls
display only. A test in the 1.0.0 release contract extracts the data
frame before and after presentation-format calls and requires exact
identity of the authoritative numeric columns.

This distinction matters for quantities such as RMSE, nugget, partial
sill, range, standardized residual summaries, posterior intervals, AOA
dissimilarity and model-ranking scores. A rounded value printed in a
thesis is not a replacement for the value used in downstream
calculations.

## 5. Class-aware components

[`gs_table()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_table.md)
recognizes the major product classes. For example:

``` r

gs_table(variogram_fit, component = "model")
gs_table(cv, component = "predictions")
gs_table(comparison)
gs_table(diagnostics, component = "checks")
gs_table(auto, component = "candidates")
gs_table(auto, component = "failures")
```

The purpose of `component` is explicit extraction, not hidden
recomputation. If a requested component does not exist, the function
raises `agrigeostat_error_output` instead of inventing a substitute.

For `format = "flextable"`, the optional `flextable` package is
required. It remains in `Suggests`; the core package does not depend on
Word-oriented rendering.

## 6. Markdown and HTML tables

Markdown output is useful for manuscripts, reports and issue discussions
because it is portable plain text. HTML output is useful when a rendered
web report is required. Both are presentation layers.

``` r

md <- gs_table(cv, "metrics", "markdown", digits = 4)
html <- gs_table(cv, "metrics", "html", digits = 4)
```

Character escaping is performed for the selected format. The numerical
source remains the same data frame.

## 7. Validation plots before final maps

A publication workflow should normally show validation evidence before
presenting a prediction map as the main result.

``` r

gs_plot(
  cv,
  type = "observed_predicted"
)
```

The diagonal line represents equality between observed and predicted
values. It is not a fitted regression line and therefore does not add an
extra model to the diagnostic.

Residual-style output is also available:

``` r

gs_plot(
  cv,
  type = "residuals"
)
```

Interpret patterns rather than only visual attractiveness. Systematic
curvature can indicate unresolved mean structure. Increasing error
spread may indicate heteroscedasticity. Clusters can motivate
investigation of spatial support or management-zone structure. A plot is
a diagnostic view, not a statistical test by itself.

## 8. Variogram figures retain empirical and fitted information

For a `GeoStatVariogram`,
[`gs_plot()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_plot.md)
displays stored empirical semivariance against distance. For a
`GeoStatVariogramFit`, the empirical points are retained and the fitted
backend model is evaluated for visualization.

``` r

gs_plot(empirical_variogram)
gs_plot(fitted_variogram)
```

The plotted fitted line is a view of the stored fitted variogram, not a
second call to model fitting. This matters because the publication
figure must correspond to the model that produced the kriging
predictions.

## 9. Spatial products and uncertainty maps

Surface-like objects are converted to a plotting table only for
visualization. The spatial object remains the authoritative product.

``` r

gs_plot(
  surface,
  file = "soil_pH_prediction.tiff",
  width = 7,
  height = 5,
  dpi = 600
)
```

Raster formats accept the explicit `dpi`; 600 dpi is the package
publication default. PDF and SVG remain vector output. The package does
not silently change the spatial resolution of a prediction surface
merely to create an image.

When mapping uncertainty, name the uncertainty source. Kriging standard
error, conditional-simulation interval width, bootstrap interval width
and Bayesian posterior predictive uncertainty are not synonyms.

## 10. Avoid misleading figure semantics

A good geostatistical figure should make at least four distinctions
visible when relevant:

- observation locations versus prediction support;
- prediction magnitude versus uncertainty;
- interpolation domain versus extrapolation or AOA-excluded domain;
- raw observations versus fitted or smoothed products.

The communication layer cannot infer all scientific context
automatically. Axis labels, captions and manuscript methods remain the
analyst’s responsibility.

## 11. Reports are source documents, not automatic conclusions

[`gs_report()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_report.md)
writes a Markdown or Quarto source skeleton:

``` r

gs_report(
  fit,
  file = "soil_mapping.md",
  title = "Soil pH geostatistical analysis"
)
```

The report contains sections for analysis identity, scientific question
and estimand, data/support, model specification, validation, primary
stored numerical output, interpretation, limitations, provenance and a
reproduction checklist.

It deliberately does not generate a confident biological conclusion from
a model object. Agronomic interpretation can depend on treatment
context, soil chemistry, sampling design, decision thresholds, economic
costs and field knowledge not encoded in the fit.

## 12. Quarto source is optional

``` r

gs_report(
  fit,
  file = "soil_mapping.qmd",
  format = "qmd"
)
```

Writing a `.qmd` file does not require Quarto to be installed. Rendering
it does. Quarto remains optional so the R package can be installed and
used without a system Quarto executable.

## 13. Provenance connects the report to the object

When `include_provenance = TRUE`, the report includes the data signature
and provenance SHA-256 generated by
[`gs_provenance()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md).

``` r

prov <- gs_provenance(fit)
prov$sha256
```

The provenance digest records canonicalized metadata. It is useful for
detecting that an analysis object or its declared metadata differs from
another object. It does not mean that the underlying raw data have been
published, nor does it independently validate the scientific model.

## 14. Reproducibility bundles have an explicit privacy boundary

A final analysis can be archived as:

``` r

gs_reproducibility_bundle(
  cv,
  path = "cv_bundle",
  include_data = FALSE,
  include_predictions = TRUE,
  include_session = TRUE
)
```

The default is intentionally conservative. `include_data = FALSE` means
the bundle does not export the raw or normalized data property merely
because the object has one. This is important for commercial farms,
breeding programs, pest-surveillance coordinates and other settings
where spatial observations may be sensitive.

## 15. What a bundle contains

A typical bundle contains:

``` text
MANIFEST.json
SHA256SUMS.txt
provenance.json
session-info.txt
predictions.rds     # when a stored derived prediction product exists
```

If and only if the user states:

``` r

include_data = TRUE
```

a `data.rds` file can be included when the object exposes a data
component.

The manifest records bundle format, package version, object class,
inclusion policy and file inventory. `SHA256SUMS.txt` records hashes for
bundle artifacts except itself, avoiding checksum self-reference.

## 16. Bundle finalization is transactional

The function creates files in a temporary sibling directory. Only after
the bundle content has been written is the directory finalized under the
requested name. If bundle construction fails, the temporary partial
bundle is removed. This prevents a directory that looks complete from
remaining after a mid-process error.

A non-empty destination directory is refused rather than overwritten
silently.

## 17. Three different hashes

Users should distinguish:

1.  **data signature**: fingerprint of the relevant spatial
    support/response metadata where available;
2.  **object provenance SHA-256**: fingerprint of normalized analysis
    metadata;
3.  **file SHA-256**: digest of a concrete file in a bundle or source
    release.

These hashes answer different questions. A file hash tells whether bytes
changed. An object-provenance hash tells whether normalized metadata
changed. Neither says that the model is correct.

## 18. Session information matters

A reproducible numerical analysis depends on software context. The
bundle records `sessioninfo::session_info()` when that optional package
is available and falls back to
[`utils::sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html)
otherwise.

This records the actual runtime rather than assuming that the version
described in package documentation is the version used in a later
analysis. This distinction is especially important for optional engines
such as INLA, `brms`, `sdmTMB`, `ranger`, `CAST` and Python packages.

## 19. Reproducibility does not require publishing confidential data

Reproducibility and unrestricted data disclosure are related but not
identical. A project can preserve scripts, package versions, seeds,
methods, hashes and derived artifacts while raw coordinates remain under
controlled access. When raw observations cannot be released, the report
should state the access policy and explain which derived artifacts are
public.

The principle aligns with Sandve et al. (2013): keep track of how every
result was produced, record external program versions and random seeds,
and connect plots to underlying results. It also aligns with Wilson et
al. (2017) in treating organized, documented computational work as part
of ordinary research practice rather than an optional final cleanup
step.

## 20. Do not confuse source-release freeze with analysis bundle

The package release itself contains a `FREEZE_MANIFEST_1.0.0.md` and
external SHA-256 file. That freeze identifies the package source
snapshot.

A call to
[`gs_reproducibility_bundle()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_reproducibility_bundle.md)
identifies a particular analysis object and selected outputs. One source
release can therefore support many analysis bundles. Conversely, an
analysis bundle should record which package release produced it.

## 21. Guided tours: why they exist

`agriGeoStatFlow` spans classical geostatistics, spatial design, 3D,
space-time, simulation, Bayesian models and Geo-ML. A new user should
not be forced to learn all 100 functions before completing a defensible
workflow.

``` r

gs_tour("soil_mapping")
```

returns ordered steps and identifies the frozen teaching dataset
associated with the path.

## 22. The six tours

``` r

gs_tour("soil_mapping")
gs_tour("sampling")
gs_tour("3d_soil")
gs_tour("spatiotemporal")
gs_tour("bayesian")
gs_tour("geo_ml")
```

The topics correspond to coherent scientific questions, not individual
engines.

## 23. `run = FALSE` is the teaching default

By default, a tour does not fit models. It returns the pedagogical
sequence. This is useful in classrooms where optional engines may not be
installed and in package checks where Bayesian or large spatial fits
would be inappropriate.

The user can inspect:

``` r

tour <- gs_tour("soil_mapping")
tour$steps
```

before deciding which focused vignette to follow.

## 24. `run = TRUE` remains lightweight

``` r

tour <- gs_tour(
  "soil_mapping",
  run = TRUE,
  seed = 260901
)

tour$artifact
```

The artifact is a deterministic summary of the frozen teaching dataset.
It records dimensions, numeric summaries and the SHA-256 of the fixture
file. It does not run kriging, MCMC, a forest, INLA, Python or another
heavy optional backend.

## 25. Why a tour is not an analysis wizard

A teaching tour states an order of questions. It does not inspect a new
dataset and automatically decide that ordinary kriging, SPDE, random
forest or another method is scientifically correct. Model choice remains
connected to the user’s estimand, support, process knowledge and
validation target.

This is the same reason
[`gs_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
is introduced only after explicit spatial analysis and validation
concepts are already available.

## 26. Soil mapping tour

The soil-mapping path emphasizes:

- CRS-aware data normalization;
- duplicate/support audit;
- ESDA;
- empirical and fitted variogram;
- ordinary kriging and a deterministic baseline;
- validation;
- uncertainty;
- communication and provenance.

A student can then move to vignettes 01 through 06 for depth.

## 27. Sampling tour

The sampling path begins with the target population rather than with an
interpolation method. It distinguishes design-based spatial balance from
calibration-oriented cLHS/annealing and from geometric regular designs.

A sampling-design object should be archived with its inference label and
inclusion probabilities where applicable, because a later analyst cannot
reconstruct design-based meaning from sample coordinates alone.

## 28. 3D soil tour

The 3D tour begins with horizon support and the decision between
2.5D/depth-function and full-3D strategies. It emphasizes vertical
units, depth sign, anisotropy convention and validation by depth.

The tour deliberately avoids a rule that full-3D ordinary kriging is
always more advanced or always preferable.

## 29. Spatiotemporal tour

The space-time path requires a declared temporal unit before covariance
parameters are interpreted. It then moves through site-time support,
empirical ST structure, covariance family, fitting, dependence-aware
validation and x-y-time prediction.

The teaching order makes temporal extrapolation visible rather than
presenting every time slice as equivalent interpolation.

## 30. Bayesian tour

The Bayesian path starts with likelihood, estimand and prior. It
includes prior predictive analysis before posterior fitting, followed by
engine-specific diagnostics, posterior predictive checking and spatial
validation.

The tour does not call MCMC or INLA when `run = TRUE`; it only
summarizes the teaching fixture.

## 31. Geo-ML tour

The Geo-ML path emphasizes spatial resampling before performance
reporting, then tuning, AOA, residual kriging with cross-fitted
residuals, and model explanation without causal language.

Quantile forests, residual-kriging uncertainty and AOA answer different
questions and therefore remain separate products.

## 32. Publication checklist for classical geostatistics

Before exporting a classical kriging result, document:

- response and units;
- projected CRS and coordinate units;
- sample support;
- trend treatment;
- empirical variogram settings;
- covariance model and fitted parameters;
- neighborhood;
- validation design and metrics;
- prediction support;
- uncertainty type;
- extrapolation limitations.

## 33. Publication checklist for simulation and bootstrap

For simulation-based work, add:

- conditional versus unconditional simulation;
- number of realizations;
- random seed;
- support and memory strategy;
- whether intervals summarize simulation or bootstrap;
- bootstrap scheme and what was refitted;
- coverage experiment when a truth-generating simulation is available.

## 34. Publication checklist for Bayesian models

For Bayesian geostatistics, add:

- likelihood and link;
- prior specification and rationale;
- mesh or GP approximation;
- chains/iterations or INLA integration settings;
- convergence diagnostics where applicable;
- posterior predictive checking;
- interval type: latent credible versus predictive;
- spatial validation or transfer target;
- prior/mesh sensitivity for consequential results.

## 35. Publication checklist for Geo-ML

For Geo-ML, add:

- predictor list and provenance;
- spatial resampling geometry;
- tuning design;
- performance metrics from an external or appropriately nested target;
- QRF interval semantics if used;
- AOA/DI definition and coverage;
- residual-kriging cross-fitting logic;
- explanation method and non-causal interpretation.

## 36. A manuscript table should not become the data source

A common reproducibility error is to copy rounded values from a
publication table into subsequent calculations. In the 1.0.0 grammar,
the direction is one-way:

**authoritative object -\> extracted data frame -\> formatted table**.

Downstream calculations should return to the object or its
full-precision extracted data frame, not scrape values from Markdown,
HTML, Word or PDF.

## 37. A publication map should retain its computational parent

The same principle applies to figures. The TIFF or SVG is a presentation
artifact. The spatial prediction object remains the computational
parent. A reproducibility bundle can store the prediction object or
derived product separately from the rendered image.

This makes it possible to regenerate a figure at another size or style
without changing the underlying model result.

## 38. Do not hide validation status

This source release can be statically audited in an environment without
R, but numerical certification requires the R-based gates. A report
generated before those gates have been executed should say so.

The package documentation uses the phrases **static validation PASS**
and **numerical validation PASS** separately. One must not be
substituted for the other.

## 39. Reproducibility and optional engines

Optional engines create an additional responsibility. If a result uses
INLA, `brms`, `spBayes`, `spTimer`, `sdmTMB`, `ranger`, `CAST` or a
Python engine, record the actual installed version in the analysis
provenance or session information.

Historical article citations describe methods and software designs. They
do not prove that a future installed version behaves identically. This
is why version metadata and methodological references are stored as
distinct forms of evidence.

## 40. Reporting an automated search

For
[`gs_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md),
a report should include the declared search space, pruning rules, number
of successful and failed candidates, common validation design, primary
ranking criterion and Pareto logic if used.

Do not report only the first row of
[`gs_rank_models()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
as if the search itself were invisible.

## 41. Reporting AOA with a model map

If
[`gs_aoa()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md)
is used, map applicability alongside prediction or mask predictions
outside the declared applicable domain when that matches the decision
context.

AOA does not mean that predictions inside the domain are correct. It
identifies predictor-space similarity relative to the
training/validation setting.

## 42. Reporting sampling design

For a new campaign created with
[`gs_sample()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
or
[`gs_next_campaign()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md),
archive the design object before field teams modify locations. If
logistics require deviations, record the implemented locations
separately rather than overwriting the original design.

This preserves the difference between intended design and realized
campaign.

## 43. Reporting 3D conventions

A 3D soil result must state horizontal CRS/unit, vertical unit, depth
sign, support interval, anisotropy ratios and any nonzero roll opt-in. A
voxel image without those conventions is not fully interpretable.

## 44. Reporting space-time conventions

A space-time result should state the temporal unit used by `STSpec`, the
covariance family, interpretation of `stAni`, temporal support of
training data, and whether the prediction period represents
interpolation or extrapolation.

## 45. Example: complete communication handoff

``` r

# Scientific fit and validation were completed earlier.
metrics <- gs_table(cv, "metrics", "data.frame")

# Presentation copies.
gs_table(cv, "metrics", "markdown", digits = 3)
gs_plot(cv, "observed_predicted", file = "cv.tiff", dpi = 600)

# Methods/results skeleton.
gs_report(
  cv,
  "analysis.md",
  title = "Spatial validation of soil pH mapping"
)

# Reproducibility archive without raw coordinates.
gs_reproducibility_bundle(
  cv,
  "analysis_bundle",
  include_data = FALSE,
  include_predictions = TRUE
)
```

The full-precision `metrics` object can be used for downstream checks.
The formatted table is for presentation.

## 46. Example: private field coordinates

Suppose a producer agreement prohibits distribution of point
coordinates. The model can still be documented and its code/provenance
archived.

``` r

gs_reproducibility_bundle(
  final_object,
  "public_supplement",
  include_data = FALSE
)
```

The report should state that raw spatial observations are available only
under the relevant access agreement. Do not bypass that policy by saving
the entire fit object into the public bundle if the fit embeds data.

## 47. Example: internal full archive

For an internal laboratory archive where data governance permits
storage:

``` r

gs_reproducibility_bundle(
  final_object,
  "internal_archive",
  include_data = TRUE,
  include_predictions = TRUE,
  include_session = TRUE
)
```

The explicit argument documents that the analyst intended to include
data.

## 48. What `gs_report()` deliberately does not do

It does not:

- select the best model;
- declare a p-value significant;
- infer causality from spatial association;
- decide a fertilizer recommendation;
- hide a failed validation gate;
- render proprietary data public;
- install an optional engine;
- rerun Bayesian sampling;
- create a Python environment.

A report skeleton supports scientific writing; it does not replace
scientific judgment.

## 49. What `gs_reproducibility_bundle()` deliberately does not do

It does not:

- make a model numerically certified;
- guarantee long-term readability of every engine-native object;
- publish or license raw data;
- replace source version control;
- replace the package release manifest;
- infer which files are legally redistributable.

These boundaries are part of the contract.

## 50. What `gs_tour()` deliberately does not do

It does not:

- automatically analyze a user’s dataset;
- run heavy MCMC or large simulations;
- recommend one engine as universally best;
- replace the 15 focused vignettes;
- turn a synthetic fixture into field evidence.

It is a navigation tool for the package’s analysis grammar.

## 51. The API freeze

Version 1.0.0 contains the planned 100 public functions from the formal
implementation specification. The names and core meanings are frozen for
the 1.x series under normal deprecation policy.

API stability does not mean numerical stagnation. Engines may improve,
performance may change, validation coverage may expand, bugs may be
corrected and new adapters may be certified. Such work should preserve
the meaning of established public arguments or follow explicit
deprecation when change is unavoidable.

## 52. Release-level validation

The 1.0.0 release gate combines:

1.  static source audit;
2.  full Rd/export coverage;
3.  vignette-length policy;
4.  reference metadata audit;
5.  representative direct-engine numerical gates;
6.  stochastic truth/calibration gates;
7.  leakage tests;
8.  communication no-numeric-change tests;
9.  reproducibility-bundle checksum tests;
10. local Windows installation/build/check procedure;
11. source ZIP/TAR.GZ freeze and external SHA-256 verification.

An environment without R can complete the static and cryptographic
parts. It cannot legitimately claim the numerical or CRAN check
portions.

## 53. Final reporting checklist

Before a result leaves the notebook, thesis or manuscript workflow,
confirm:

the prediction/decision target is stated;

support, CRS and units are documented;

preprocessing is explicit;

engine and version are recorded;

covariance, prior or learner specification is described;

validation design matches the target;

uncertainty source is named correctly;

spatial or temporal extrapolation is disclosed;

AOA is reported when used;

display rounding has not replaced full-precision values;

raw-data sharing policy is explicit;

seed and software context are recorded;

numerical validation status is stated;

source release/hash is recorded where appropriate;

figures and tables can be traced back to authoritative objects.

## 54. Recommended teaching sequence after 1.0.0

A compact semester path is:

1.  integrated vignette `v00`;
2.  data/CRS `v01`;
3.  ESDA and variography `v02-v03`;
4.  classical prediction `v04-v06`;
5.  sampling `v07`;
6.  multivariate/advanced kriging `v08`;
7.  3D and space-time `v09-v10`;
8.  simulation/uncertainty `v11`;
9.  Bayesian `v12`;
10. Geo-ML `v13`;
11. automation/interoperability `v14`;
12. communication/reproducibility `v15`.

The guided tours can be used to introduce each branch before students
run the longer focused workflow.

## 55. Final perspective

The purpose of a consolidated scientific package is not merely to expose
many algorithms. It is to preserve the chain of reasoning from sampling
support to published evidence.

In `agriGeoStatFlow` 1.0.0, that chain is:

**design -\> support -\> exploratory evidence -\> spatial structure -\>
fitted model -\> target-aware validation -\> prediction -\> uncertainty
-\> comparison -\> diagnosis -\> communication -\> reproducibility -\>
next campaign**.

The final five functions close that chain without adding another
estimator. They make stored results easier to inspect, teach, publish
and archive while preserving the distinction between scientific
computation and presentation.

## 56. A worked handoff from validation to publication

Consider a soil-property map that has already passed its scientific
fitting and target-aware validation steps. The publication handoff
should be treated as a sequence of immutable transformations rather than
a new analysis. First, extract the full-precision validation metrics and
retain them as an R object. Second, create the rounded presentation
table. Third, generate the figure from the same validation object.
Fourth, write the report skeleton. Fifth, create the checksummed bundle.
This order makes it possible to audit every visible result back to the
same parent object.

``` r

metrics_full <- gs_table(cv, "metrics", "data.frame")
metrics_md <- gs_table(cv, "metrics", "markdown", digits = 3)

p_cv <- gs_plot(cv, "observed_predicted")

gs_report(
  cv,
  "final_validation.md",
  title = "Validation of the spatial prediction model"
)

gs_reproducibility_bundle(
  cv,
  "final_validation_bundle",
  include_data = FALSE,
  include_predictions = TRUE,
  include_session = TRUE
)
```

If the printed manuscript later shows a value that does not agree with
`metrics_full`, the discrepancy is a communication error rather than a
reason to rerun the model. This distinction prevents accidental analytic
drift during manuscript revision.

## 57. Review-oriented communication

Reviewers commonly ask questions that map directly onto the 1.0.0
communication objects: What was the prediction target? How were folds
constructed? Were coordinates projected? Was a transformation learned
before or inside validation? What does the uncertainty interval
represent? Which software version was used? Was the prediction domain
within the training predictor space? The report and bundle are designed
to make these questions answerable without requiring the reviewer to
reverse-engineer every internal S7 property.

A good response package can therefore contain a concise report, the
validation table, the exact rendered figure, provenance metadata, and a
source-release identifier. When raw field data cannot be shared, the
response should state that limitation rather than replacing the original
coordinates with undocumented altered values.

## 58. Thesis and dissertation archiving

Long-lived academic documents often outlast the workstation on which an
analysis was performed. A thesis archive should therefore record more
than a final PDF. At minimum, preserve the package source release or
repository tag, the analysis scripts, the data-access statement, the
session record, the relevant prediction or validation objects, and
SHA-256 checksums. The reproducibility bundle is one component of that
archive, not the entire archive.

For teaching laboratories, a lighter archive can use the frozen
synthetic datasets and
[`gs_tour()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_tour.md)
artifacts. This allows students to reproduce conceptual outputs without
distributing real farm data or requiring every optional Bayesian/Python
backend.

## 59. Communicating uncertainty without overclaiming

The communication layer intentionally retains the uncertainty vocabulary
established earlier in the package. A kriging standard error is tied to
the fitted geostatistical model and support. A conditional-simulation
distribution represents variability under the simulation model
conditional on observations. A bootstrap distribution includes the
variability induced by the declared resampling/refitting scheme. A
Bayesian predictive interval integrates posterior uncertainty according
to the declared likelihood, priors and engine. A
quantile-regression-forest interval describes a learned conditional
response distribution. These quantities can all be useful, but they do
not become equivalent merely because each can be drawn as a shaded
interval.

A figure caption should therefore identify the source. A generic phrase
such as “95% confidence interval” should not be used unless that is
truly the interval being shown.

## 60. The consolidated release as a teaching object

The 1.0.0 API freeze also has pedagogical value. Students can learn a
stable vocabulary across the semester:
[`gs_data()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
for support,
[`gs_variogram()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
for structure,
[`gs_fit()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
for a model,
[`gs_cv()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
for validation,
[`gs_predict()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
for prediction, and the specialized branches only when the scientific
problem requires them. The final communication verbs then mirror
ordinary scientific practice: inspect a table, inspect a figure, write a
report, archive the computation, and revisit the workflow through a
guided tour.

This means the package can be taught as one analysis language rather
than as a sequence of unrelated wrappers around external engines. The
engines remain visible and citable, but the scientific questions
determine the progression.

Sandve, Geir Kjetil, Anton Nekrutenko, James Taylor, and Eivind Hovig.
2013. “Ten Simple Rules for Reproducible Computational Research.” *PLOS
Computational Biology* 9 (10): e1003285.
<https://doi.org/10.1371/journal.pcbi.1003285>.

Wilson, Greg, Jennifer Bryan, Karen Cranston, Justin Kitzes, Lex
Nederbragt, and Tracy K. Teal. 2017. “Good Enough Practices in
Scientific Computing.” *PLOS Computational Biology* 13 (6): e1005510.
<https://doi.org/10.1371/journal.pcbi.1005510>.
