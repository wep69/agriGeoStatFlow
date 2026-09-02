# Auditable Automation, Engine Discovery, Python Interoperability, and Provenance

## 1. Why automation is introduced late

Version 0.9.0 adds automation only after the package has already
introduced spatial support, exploratory analysis, variography, classical
kriging, sampling design, 3D soil models, space-time covariance,
simulation, Bayesian models, and Geo-Machine Learning. This order is
intentional. Automated search is useful only when the candidate set has
scientific meaning and the validation design can distinguish useful
generalization from local interpolation.

The guiding rule is:

**Declare the candidate space, keep a ledger of every candidate,
validate candidates under the same spatial logic, retain failures and
pruning reasons, and treat ranking as evidence rather than as a proof
that one model is universally best.**

`agriGeoStatFlow` therefore does not use
[`gs_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
as a synonym for Empirical Bayesian Kriging, AutoML, or model averaging.
The function enumerates a declared search space, removes combinations
that are scientifically or computationally invalid under the 0.9.0
contract, fits feasible candidates, applies the same validation scheme
whenever possible, records failures, and then provides a table that can
be ranked independently.

The same release introduces the engine registry and the optional Python
bridge. These components are related because automation should know
which engines exist, but they are deliberately separated. Installing a
Python package does not make it the default engine. Finding a Python
package on the computer does not authorize the package to replace
`gstat`. The user must opt in to Python environment management, and
public statistical adapters must pass their own numerical gates before
they become interchangeable choices in a common fit API.

The teaching examples remain synthetic. Their purpose is to show
software and reasoning contracts, not to report agronomic evidence.

## 2. Learning objectives

After completing this vignette, the reader should be able to:

1.  construct a bounded search space with
    [`auto_search()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md);
2.  explain why an automated geostatistical search must reuse a common
    validation design;
3.  distinguish a pruned candidate from a candidate that failed during
    fitting;
4.  inspect every candidate rather than reading only the first ranked
    row;
5.  explain why normal-score transformation is pruned from validated
    automated search in version 0.9.0;
6.  use
    [`gs_rank_models()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
    with one or several lower-is-better criteria;
7.  understand deterministic tie breaking and Pareto screening;
8.  inspect the R and Python engine registry without attaching optional
    engines;
9.  confirm that Python is not initialized when the R package is loaded;
10. inspect an existing Python environment with
    [`gs_py_status()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md);
11. create a dedicated environment explicitly with
    [`gs_py_install()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
    when Python comparison is needed;
12. distinguish status/round-trip interoperability from a validated
    statistical adapter;
13. extract reproducibility metadata with
    [`gs_provenance()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md);
14. interpret a data signature as a fingerprint rather than a
    replacement for the source data;
15. archive a model-search portfolio without embedding raw field
    observations in its provenance record;
16. describe the validation gates that must precede future public Python
    fitting engines.

## 3. The 0.9.0 workflow in one map

The workflow can be summarized as:

**scientific question -\> candidate definition -\> candidate ledger -\>
deterministic pruning -\> common validation -\> fit/failure ledger -\>
metrics -\> ranking/Pareto screen -\> interpretation -\> provenance -\>
optional cross-language benchmark**.

The order matters. A user should not first run hundreds of model
combinations and only later decide what the prediction target is. A
target such as mapping soil phosphorus within a sampled field,
predicting to a new management zone, or transferring a model to another
farm implies different validation designs. The search should inherit
that design.

The Python branch is parallel:

**R-native workflow -\> engine registry -\> Python status -\> explicit
environment opt-in -\> numeric round-trip gate -\> engine-specific
adapter gate -\> benchmark**.

The bridge never changes the default path of the first workflow.

## 4. Start from a defensible agronomic target

Consider soil phosphorus mapping.

``` r

library(agriGeoStatFlow)

soil <- gs_data(
  "agri_soil_grid",
  response = "P_mg_dm3",
  coords = c("x", "y"),
  crs = 31985
)
```

Before automation, inspect the geometry, distribution, trend, and
empirical spatial structure exactly as in the focused vignettes.

``` r

gs_validate_data(soil, P_mg_dm3, strict = TRUE)
gs_esda(soil, P_mg_dm3)
gs_variogram(soil, P_mg_dm3)
```

Automation does not make these steps obsolete. They define whether the
candidate set is plausible. If the response has obvious non-stationary
management-zone structure, a search over stationary ordinary-kriging
variograms may answer the wrong question very efficiently.

## 5. Declare the candidate search rather than hiding it

A compact search can be declared as:

``` r

search <- auto_search(
  transforms = c("none", "log"),
  models = c("Sph", "Exp", "Mat"),
  anisotropy = c(FALSE, TRUE),
  methods = "ok",
  engines = "gstat",
  max_candidates = 20L
)
```

This object is a specification. It does not fit a model. The full
Cartesian product is known before estimation begins. In the example
there are twelve declared combinations. This is small enough to inspect
and large enough to demonstrate how transformation, covariance family,
and anisotropy affect validation.

`max_candidates` is a safety contract. It prevents a short function call
from silently expanding into an unexpectedly large computation. If a
user wants a larger search, the bound must be increased consciously and
the computational and multiplicity implications should be documented.

A useful search is not necessarily a large search. Adding every
variogram family, several transformations, multiple methods, several
anisotropy states and several engines can create many nominal candidates
that are scientifically redundant. Search-space design is itself a
modeling decision.

## 6. Candidate pruning is information

The candidate ledger distinguishes three states:

- `ok`: the candidate was fitted and, when requested, validated;
- `pruned`: the candidate was deliberately not fitted because it
  violates a known release contract or duplicates another candidate;
- `failed`: the candidate passed deterministic pruning but the fit or
  validation failed.

This distinction matters. A pruned normal-score candidate under
cross-validation is not evidence that normal-score transformation is
scientifically poor. It means the 0.9.0 automated workflow refuses to
estimate a data-dependent normal-score mapping on the full dataset and
then reuse that mapping inside held-out folds. Doing so would allow test
information into the transformation.

Similarly, an IDW candidate does not depend on a fitted variogram
family. If the Cartesian product contains IDW crossed with several
variogram models, the redundant combinations are pruned so the candidate
count is not inflated artificially.

Simple kriging is pruned unless a finite known mean is supplied.
Universal kriging is pruned unless the covariates are declared. Block
kriging is pruned unless block dimensions are declared. These are
scientific requirements, not merely software arguments.

## 7. Use a common validation design

For spatial mapping, a spatially separated validation design is usually
more informative than random observation-level splits when the target is
transfer to new locations.

``` r

rs <- spcv_blocks(
  k = 5,
  buffer = 50,
  seed = 260901
)

auto <- gs_auto(
  soil,
  P_mg_dm3,
  search = search,
  criterion = "rmse",
  resampling = rs,
  seed = 260901
)
```

Every feasible candidate receives the same `SpatialCVSpec` and seed.
Each fold refits the spatial model using the corresponding training
observations. The full-data fitted variogram is not carried into a
held-out fold.

The requirement of common folds is central to fair comparison. If one
candidate is evaluated on easy test locations and another on difficult
ones, a ranking can reflect fold composition rather than model quality.
The `GeoStatAuto` metadata therefore keeps the shared resampling object
and seed.

## 8. Inspect the portfolio before ranking

The automated object is intentionally not only a winning fit.

``` r

auto@candidates
auto@failures
auto@comparison@table
names(auto@fits)
```

The candidate table records transformation, variogram model, anisotropy
state, method, engine, status, pruning/failure reason and estimated
anisotropy parameters when automatic directional estimation succeeds.

The failure ledger stores the candidate identifier, failure stage,
message and condition class. This is important for reproducibility. If a
Matérn fit becomes singular, or one anisotropic candidate cannot obtain
enough directional structure, that fact should remain visible in the
analysis record. Silently dropping failures can make an automated search
appear more stable than it was.

## 9. Automatic anisotropy is a proposal, not a discovery theorem

When `anisotropy = TRUE`, version 0.9.0 obtains directional empirical
variograms at four orientations and uses their practical-range contrast
to propose a geometric anisotropy rotation and ratio. The proposal is
passed to the standard variogram specification and the directional
diagnostics are retained.

This is intentionally modest. Four directional summaries do not prove a
physical transport direction, row effect, drainage pathway, or tillage
effect. A candidate that performs better with this proposal says that a
directional covariance representation improved the declared validation
target. The agronomic interpretation still requires knowledge of field
layout, slope, management history and sampling geometry.

For high-consequence analysis, inspect the directional variograms and
compare the automatic proposal with a manually justified anisotropy
specification.

## 10. Transformations and leakage

Log transformation is parameter free once the scale is defined, so it
can be applied consistently within the automated search when all
response values are positive. Arcsine-square-root transformation is
similarly deterministic for proportions in `[0,1]`.

Normal-score transformation is different. Its mapping depends on the
empirical distribution. Automatically estimated Box-Cox lambda is also
data dependent. If these are estimated before the folds are created, the
held-out values influence preprocessing. Version 0.9.0 therefore prunes
`nst` and automatically fitted Box-Cox candidates whenever validation is
requested.

This restriction is not a statement that these transformations are
invalid. It is a release gate. A future automated workflow can support
them after the transformation itself is fitted independently within
every training fold and its inverse mapping is propagated consistently
to predictions.

The general lesson extends beyond geostatistics: preprocessing belongs
inside the resampling loop whenever it learns parameters from the data.

## 11. Ranking is a summary, not a verdict

The default
[`gs_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
ranking uses the declared criterion, commonly RMSE. A richer ranking can
be recomputed:

``` r

ranked <- gs_rank_models(
  auto,
  criteria = c("rmse", "abs_me"),
  weights = c(0.75, 0.25),
  pareto = TRUE
)

ranked@table
```

Each criterion is normalized among successful candidates and lower
values are preferred. The weighted score is transparent. Exact score
ties are resolved by lexical candidate identifier so repeated runs with
identical evidence do not change order unpredictably.

Pareto screening asks a different question: is a candidate dominated by
another candidate that is at least as good on every selected criterion
and strictly better on at least one? A Pareto-front candidate is not
automatically the preferred scientific model. It simply cannot be
dismissed on the chosen metrics by another member of the portfolio.

Weights should therefore be justified by the prediction objective. A
strong weight on RMSE emphasizes average squared error. Adding absolute
mean error discourages systematic bias. Standardized-error metrics are
meaningful only when candidates provide comparable prediction variances.
Criteria with no finite values are not silently converted to zero
evidence.

## 12. Do not call this Empirical Bayesian Kriging

Automated variogram-model comparison and Empirical Bayesian Kriging are
not the same algorithm.
[`gs_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
does not repeatedly estimate a variogram distribution from subsets and
integrate predictions over that distribution under an EBK formulation.
It performs explicit candidate search, validation and ranking.

The distinction is important for manuscripts and teaching. A methods
section should say that several declared geostatistical candidates were
compared under a common spatial validation design. It should list the
candidate dimensions and ranking criteria. It should not use an
established method name for a different algorithm merely because both
approaches automate parts of spatial modeling.

## 13. Engine discovery without engine attachment

The engine registry can be inspected directly:

``` r

geostat_engines()
geostat_engines(capability = "kriging")
geostat_engines(python = FALSE, available = TRUE)
```

The registry records engine identifier, language, software package,
capability tags, first package version in which the bridge was declared,
support status and runtime availability.

For R engines, availability is checked with
[`requireNamespace()`](https://rdrr.io/r/base/ns-load.html) rather than
attaching the package. Optional packages remain optional. For Python
engines, discovery is deferred unless Python information is requested
explicitly. This helps guarantee that a normal R-native workflow does
not initialize Python accidentally.

A registry row means that `agriGeoStatFlow` knows the engine and its
intended capability. It does not imply that every capability has a
public adapter. The `status` field is therefore part of the contract.

## 14. Why Python remains optional

The project uses an R-first architecture. R spatial objects, package
classes, vignettes and release validation must work without Python.
Python is useful for comparison, specialized simulation, additional
variogram implementations and Bayesian benchmarking, but it is not a
prerequisite for ordinary use of the package.

The package has no `.onLoad()` call that imports Python. It does not
create an environment during installation. It does not download Python
packages when a geostatistical R function is called. These behaviors are
important for CRAN-style package hygiene, teaching laboratories, offline
computers and reproducible Windows installations.

The current `reticulate` guidance recommends explicit Python
requirements and delayed initialization. Version 0.9.0 follows the
stronger project rule that even those requirements are not declared at
package load because the Python bridge is optional for all native
workflows.

## 15. Inspect Python deliberately

``` r

gs_py_status()
```

The result reports the bridge packages:

- `gstools`;
- `pykrige`;
- `scikit-gstat`;
- `gstatsim`;
- `pymc`.

The table includes package/module names, detected version, Python
executable when discoverable, selected environment, whether `reticulate`
is installed and whether Python was already initialized.

An unavailable package is a status value, not a package-load error. A
user who never calls
[`gs_py_status()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
should be able to complete the R workflow without knowing whether Python
is installed.

## 16. Create an environment only by explicit request

``` r

# Run only when Python comparison is actually wanted.
gs_py_install(
  envname = "r-agrigeostatflow",
  method = "virtualenv",
  packages = c(
    "gstools",
    "pykrige",
    "scikit-gstat",
    "gstatsim"
  )
)
```

A project-specific virtual environment reduces accidental interaction
with unrelated Python projects. Conda is also supported for users who
manage scientific Python that way.

`recreate = TRUE` is intentionally explicit because recreating an
environment can remove package versions needed for another analysis. The
returned installation record contains the requested packages and a fresh
status check.

For a long-lived research project, record exact versions after
installation rather than assuming that a future `pip install` resolves
the same dependency set.

## 17. Interoperability has levels

The phrase “Python support” can hide several different claims. Version
0.9.0 separates them:

1.  **discovery:** the package can report whether an engine exists;
2.  **environment management:** the package can create an opt-in
    environment and install requested packages;
3.  **numeric round trip:** coordinates and values can cross R/Python
    without material change;
4.  **adapter construction:** an R wrapper can call an engine operation
    with documented arguments;
5.  **numerical equivalence:** the wrapper agrees with a direct call to
    the same engine;
6.  **scientific equivalence:** two different engines produce results
    that agree within a justified tolerance under an explicitly
    harmonized model.

Passing level 3 does not establish level 6. Version 0.9.0 promotes the
first three levels and includes an internal PyKrige ordinary-kriging
adapter for local validation. Public Python statistical fitting remains
gated until engine-specific argument conventions, covariance
parameterizations, anisotropy and prediction variance have independent
numerical tests.

## 18. Numeric round-trip gate

The bridge validation uses the same projected coordinates and response
values on both sides. The maximum absolute R-to-Python-to-R error must
remain below `1e-10` for the frozen numeric fixture.

This gate may sound trivial, but it detects column-order errors,
unintended integer conversion, transposed coordinate matrices and
object-conversion mistakes before those problems become statistical
discrepancies.

The gate is separate from kriging equivalence. If a PyKrige prediction
differs from a `gstat` prediction, the first question should be whether
the two engines were given the same covariance model and parameters, not
whether their default automatic variogram fit happens to share a model
name.

## 19. What the Python registry says in 0.9.0

`GSTools` is registered for variography, kriging, simulation and metric
space-time modeling. The project paper documents random fields, kriging
and variogram fitting (Müller et al. 2022).

`PyKrige` is registered for 2D/3D ordinary and universal kriging and
regression-kriging comparison. Its current documentation shows ordinary
and universal kriging in two and three dimensions.

`scikit-gstat` is registered for variogram estimation and
kriging-oriented comparison. Its software paper describes its
variogram-estimation architecture (Mälicke 2022).

`GStatSim` is registered for interpolation and simulation comparison;
its paper emphasizes geostatistical interpolation and conditional
simulation (MacKie et al. 2023).

`PyMC` is registered as a probabilistic-programming engine, not as a
drop-in kriging implementation. The Bayesian package layer remains
R-first in 0.7.0, while PyMC provides a future benchmarking path.

These rows are capability metadata. They do not make the Python engines
silent alternatives inside
[`gs_fit()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md).

## 20. Provenance is part of the analysis object

A fitted or automated object can be archived with:

``` r

p <- gs_provenance(auto)
p$sha256

json <- gs_provenance(auto, "json")
text <- gs_provenance(auto, "text")
```

The provenance record includes object class, installed package version,
R version, stored model metadata, a data signature and a SHA-256 digest
over normalized metadata.

The data signature includes a hash of coordinates, response values when
the object exposes a response, CRS information and column names. The
returned provenance does not include the raw observation table. This
protects the role of provenance as a reproducibility fingerprint rather
than an accidental duplicate of potentially restricted field data.

A hash is not a backup. The original dataset, scripts and package
snapshot must still be archived according to the research
data-management plan.

## 21. Compare two field seasons

Suppose a soil mapping workflow is repeated one year later. The two
analyses may have the same R code but different package versions, Python
environments, field coordinates or candidate-search settings. Provenance
makes those changes visible.

``` r

p_2026 <- gs_provenance(auto_2026)
p_2027 <- gs_provenance(auto_2027)

identical(p_2026$sha256, p_2027$sha256)
```

A different hash does not explain why the analyses differ. It signals
that the normalized record differs and prompts inspection of the fields.
The scientific comparison should then determine whether the difference
comes from data, support, software, seed, model specification or another
component.

## 22. Automation with soil phosphorus

A defensible classroom workflow is:

``` r

search_p <- auto_search(
  transforms = c("none", "log"),
  models = c("Sph", "Exp", "Mat"),
  anisotropy = c(FALSE, TRUE),
  methods = "ok"
)

portfolio_p <- gs_auto(
  soil,
  P_mg_dm3,
  search = search_p,
  criterion = "rmse",
  resampling = spcv_blocks(k = 5, buffer = 50),
  seed = 260901
)

portfolio_p@candidates
portfolio_p@failures
portfolio_p@comparison@table
```

The teaching question is not “which model won?” The questions are: which
assumptions changed between candidates, which candidates failed, whether
anisotropy improved transfer to separated locations, whether
transformation altered bias, and whether the top candidates are
practically distinguishable.

## 23. Automation with yield anisotropy

Yield data may contain directional structure created by management
passes, drainage, row orientation or landscape gradients. An automated
isotropic-versus-anisotropic comparison can be useful as a screening
exercise.

The candidate result should still be compared with field metadata. If
the proposed anisotropy rotation aligns with machinery direction but the
field also contains a strong trend, detrending and experimental-layout
information may be more scientifically informative than accepting the
anisotropic covariance candidate automatically.

## 24. Automation after 3D soil analysis

The 0.9.0 specification anticipates automated 3D candidate comparison
conceptually, but the public
[`gs_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
implementation in this release is restricted to the R-native 2D `gstat`
route covered by its common validation gate. It does not silently
flatten a 3D soil volume or reuse a 2D validation result.

For 3D soil-carbon analysis, use the explicit 0.4.0 workflow and compare
candidates manually until a 3D automated-search gate has been
implemented and validated. This is an example of how a roadmap feature
can be narrower in a frozen version than the long-term API concept.

## 25. Common mistake: searching before defining the target

A model selected to interpolate within a dense sampled field may not be
the best model for transfer to unsampled farms. The validation design
should resemble the intended use. Automation inherits this principle; it
cannot infer the scientific deployment target from coordinates alone.

## 26. Common mistake: treating every candidate as independent evidence

Several candidates can be minor parameterizations of the same model
family. Their validation errors are correlated because they use the same
observations and folds. Counting twelve candidates as twelve independent
replications of a conclusion is incorrect.

## 27. Common mistake: reporting only the winner

A one-row report hides instability. At minimum report the search
definition, number of declared candidates, number pruned, number failed,
validation design, ranking criteria and a short table of leading
candidates. When several candidates have practically equivalent
performance, say so.

## 28. Common mistake: letting Python change silently

An environment named `r-agrigeostatflow` can contain different package
versions at different times. Before a benchmark, save
[`gs_py_status()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
and provenance with the analysis. For archival reproducibility, also
retain an environment requirements file outside the package source
snapshot when Python engines are actually used.

## 29. Common mistake: cross-engine equality without parameter harmonization

`gstat`, GSTools and PyKrige can all perform kriging, but model names do
not guarantee identical covariance conventions, parameter meanings,
automatic fitting or treatment of the nugget. A cross-engine benchmark
must harmonize the mathematical model first and then compare predictions
under explicit tolerances.

## 30. Common mistake: treating the provenance hash as validation

A SHA-256 digest answers whether a normalized record changed. It does
not tell whether the model is scientifically appropriate, whether the
software is correct, or whether predictions generalize. Provenance
supports auditability; it does not replace numerical and scientific
validation.

## 31. Reporting template for automated search

A methods section should state:

- the prediction target and spatial support;
- the candidate dimensions included in
  [`auto_search()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md);
- deterministic pruning rules;
- the spatial validation scheme and buffer, if any;
- whether transformations were parameter free or fold-local;
- the seed;
- the ranking criteria and weights;
- whether Pareto screening was used;
- the number of successful, pruned and failed candidates;
- how near-ties were interpreted;
- the final model chosen and the scientific reason for that choice.

If Python was used, additionally report the Python
executable/environment, `reticulate` version, engine version, adapter
gate and whether comparison was within-engine or cross-engine.

## 32. Minimum validation checklist

Before treating an automated result as scientific evidence, verify:

projected coordinates and valid support;

candidate set justified by the scientific problem;

candidate count below the declared bound;

common validation design reused;

preprocessing learned inside folds, or pruned when that contract is
unavailable;

candidate failures retained;

ranking metrics recomputed from stored predictions when audited;

tie-break rule documented;

anisotropy proposal inspected rather than interpreted automatically;

Python absent at package load;

Python bridge round-trip passed before statistical adapter tests;

engine versions recorded;

provenance hash stored with the analysis;

original data and source snapshot archived separately from the hash.

## 33. Integrated 0.9.0 example

``` r

soil <- gs_data(
  "agri_soil_grid",
  response = "P_mg_dm3",
  coords = c("x", "y"),
  crs = 31985
)

audit <- gs_validate_data(soil, P_mg_dm3, strict = TRUE)

search <- auto_search(
  transforms = c("none", "log", "nst"),
  models = c("Sph", "Exp", "Mat"),
  anisotropy = c(FALSE, TRUE),
  methods = "ok",
  max_candidates = 25L
)

portfolio <- gs_auto(
  soil,
  P_mg_dm3,
  search = search,
  resampling = spcv_blocks(k = 5, buffer = 50),
  criterion = "rmse",
  seed = 260901
)

ranked <- gs_rank_models(
  portfolio,
  criteria = c("rmse", "abs_me"),
  weights = c(.75, .25),
  pareto = TRUE
)

engines <- geostat_engines(capability = "kriging")
python <- gs_py_status()
provenance <- gs_provenance(portfolio)
```

Interpret this as one traceable chain. The audit establishes that the
data are usable. The search declares the hypotheses to compare. Spatial
folds define the prediction problem. The candidate ledger records what
happened. Ranking summarizes validation rather than erasing it. The
engine registry records available alternatives without changing the
chosen backend. Python status remains optional. Provenance makes the
resulting software context auditable.

## 34. Connection to version 1.0.0

Version 0.9.0 closes the modeling and interoperability roadmap. Version
1.0.0 is reserved for consolidation: API freeze, publication tables and
plots, report generation, reproducibility bundles, guided tours, final
cross-version tests and the complete scientific release audit.

That sequence is important. Communication functions should render
authoritative objects already produced by validated workflows. They
should not recalculate models silently. The 0.9.0 candidate ledger and
provenance record therefore become foundational inputs to the 1.0.0
reporting layer.

## Final perspective

Automation is most useful when it makes decisions more visible, not less
visible. `agriGeoStatFlow` 0.9.0 treats automated geostatistical search
as a reproducible experiment over a declared set of models. The
experiment has a common validation design, known pruning rules, recorded
failures, explicit ranking criteria and a reproducibility fingerprint.

Python interoperability follows the same philosophy. A bridge is not
scientific equivalence merely because an object crosses a language
boundary. Discovery, environment management, numeric conversion, adapter
correctness and scientific equivalence are separate validation levels.
R-native workflows remain complete without Python, while optional Python
engines can be introduced only as their contracts become independently
testable.

The resulting workflow is therefore:

**design the analysis -\> declare candidates -\> validate fairly -\>
inspect the portfolio -\> rank transparently -\> record provenance -\>
benchmark other engines only when needed.**

## 35. A reviewer’s audit trail

A reviewer or project supervisor should be able to reconstruct the logic
of an automated result without rerunning every candidate immediately.
The minimum audit trail consists of the `AutoSearchSpec`, candidate
ledger, failure ledger, common resampling specification, ranking table,
selected fit and provenance record. Together these objects answer what
was considered, what was excluded before fitting, what failed
numerically, what evidence was used for ranking and which software/data
context produced the result.

This is particularly important when automation is used in a thesis or a
multi-season monitoring project. Search spaces often evolve after
exploratory work. If an analyst first compares three variogram families
and later adds a transformation or anisotropy candidate, the provenance
and candidate ledgers should make that change visible. A final table
copied into a manuscript cannot provide that history by itself.

## 36. A teaching exercise on pruning versus failure

A useful classroom exercise is to create a search containing `none`,
`log`, and `nst` for a positive soil variable, then run spatial
validation. Students should predict which candidates are expected to be
pruned before examining the output. The NST rows illustrate a
methodological pruning decision. A deliberately difficult variogram
family or anisotropy candidate may instead reach fitting and fail
numerically. These are different events.

The exercise helps separate software reliability from scientific
eligibility. A candidate can be scientifically eligible yet numerically
unstable, and a candidate can be computationally possible yet
methodologically ineligible under the declared validation contract. Good
automation makes both distinctions visible.

## 37. Cross-language benchmarks should start from fixed parameters

When comparing an R engine with PyKrige, GSTools, or another Python
engine, begin with a covariance model whose parameters are fixed
explicitly on both sides. Do not begin by asking both engines to
estimate their own default variograms and then attribute the prediction
difference to the kriging solver. Automatic fitting procedures can use
different objective functions, weighting rules, parameter bounds and
definitions of range.

A staged benchmark should first verify coordinates and response round
trip, then compare covariance values for selected distances, then
compare kriging predictions and variances under harmonized parameters,
and only after that compare automatic fitting workflows. This
progression localizes discrepancies and produces a defensible numerical
tolerance. Version 0.9.0 provides the infrastructure and documents the
required gate, while leaving public Python fitting disabled until those
tests are completed for each adapter.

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

MacKie, Emma J., Michael Field, Lijing Wang, et al. 2023. “GStatSim
V1.0: A Python Package for Geostatistical Interpolation and Conditional
Simulation.” *Geoscientific Model Development* 16: 3765–83.
<https://doi.org/10.5194/gmd-16-3765-2023>.

Mälicke, Mirko. 2022. “SciKit-GStat 1.0: A SciPy-Flavored Geostatistical
Variogram Estimation Toolbox Written in Python.” *Geoscientific Model
Development* 15: 2505–32. <https://doi.org/10.5194/gmd-15-2505-2022>.

Müller, Sebastian, Lennart Schüler, Alraune Zech, and Falk Heße. 2022.
“GSTools V1.3: A Toolbox for Geostatistical Modelling in Python.”
*Geoscientific Model Development* 15: 3161–82.
<https://doi.org/10.5194/gmd-15-3161-2022>.
