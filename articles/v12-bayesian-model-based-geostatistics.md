# Bayesian Model-Based Geostatistics for Agronomic Spatial Data

## 1. Why this vignette exists

Bayesian geostatistics is often introduced by replacing one fitting
command with another. That shortcut hides the decisions that matter
most. A model-based spatial analysis requires a response model, a mean
structure, a latent spatial process, a covariance scale, priors, a
computational representation, posterior diagnostics and a prediction
target. These components should be stated before software is compared.

Version 0.7.0 of `agriGeoStatFlow` therefore adds Bayesian modeling as a
branch of the existing spatial grammar rather than as a replacement for
classical variography and kriging. The workflow remains design-aware and
CRS-aware. Bayesian inference adds a probability model for unknown
quantities and propagates uncertainty through that model. It does not
make weak spatial support, confounding, extrapolation or poor coordinate
information disappear.

The central rule for this vignette is:

**State the estimand and model hierarchy, inspect prior implications,
diagnose the computational method, check posterior predictions, and
report uncertainty in the scale that answers the agronomic question.**

The numerical backends are established packages rather than new samplers
implemented inside `agriGeoStatFlow`. The SPDE route is motivated by the
link between Matérn Gaussian fields and sparse Gaussian Markov random
fields described by Lindgren et al. (2011). The Stan-based route uses
`brms`, whose multilevel interface and explicit prior framework are
documented by Bürkner (2017). Gaussian point-referenced MCMC models can
use `spBayes` (Finley et al. 2015). Space-time GP, AR and GPP models can
use `spTimer` (Bakar and Sahu 2015). `sdmTMB` supplies SPDE-based
generalized mixed models and can be connected to Stan sampling through
`tmbstan` (Anderson et al. 2025; Monnahan and Kristensen 2018).

These engines solve related problems using different parameterizations
and computational algorithms. Version 0.7.0 does not assert numerical
identity across them.

## 2. Learning objectives

After working through this vignette, the reader should be able to:

1.  distinguish a Bayesian model from a Bayesian computation engine;
2.  identify the likelihood, fixed effects, spatial process and
    observation error in a model hierarchy;
3.  describe a spatial-range prior in the coordinate units of the
    analysis;
4.  explain why prior predictive checking should precede posterior
    interpretation;
5.  construct a documented mesh proposal without treating an automatic
    mesh as universally adequate;
6.  fit a Gaussian spatial model through more than one backend without
    claiming the models are mathematically identical;
7.  fit a binary disease surface with an appropriate response family;
8.  distinguish deterministic INLA approximation from MCMC diagnostics
    such as R-hat and effective sample size;
9.  obtain posterior predictive summaries at new locations;
10. inspect posterior predictive residuals and interval coverage;
11. use PSIS-LOO only when pointwise log likelihoods are available under
    a compatible model contract;
12. interpret posterior probability and credible intervals without
    translating them into frequentist p-values;
13. recognize extrapolation beyond sampled covariate or spatial support;
14. retain raw backend objects for engine-specific diagnostics; and
15. report priors, computation, convergence, prediction and limitations
    reproducibly.

## 3. The model before the engine

A useful generic model begins with observations at locations $`s_i`$:

``` math
y_i \mid \eta_i,\theta_y \sim p(y_i \mid \eta_i,\theta_y),
```

with linear predictor

``` math
g(\mu_i)=\mathbf{x}_i^\mathsf{T}\boldsymbol{\beta}+w(s_i),
```

where $`g(\cdot)`$ is a link function, $`\boldsymbol{\beta}`$ contains
fixed effects and $`w(s)`$ is a latent spatial process. For a Gaussian
response one may write

``` math
y_i=\mathbf{x}_i^\mathsf{T}\boldsymbol{\beta}+w(s_i)+\varepsilon_i,
\qquad
\varepsilon_i\sim N(0,\sigma_\varepsilon^2).
```

The spatial process may follow a Matérn covariance family or an
approximation to it. Priors complete the model:

``` math
p(\boldsymbol{\beta},\theta_w,\theta_y)
```

and posterior inference follows from

``` math
p(\boldsymbol{\beta},w,\theta_w,\theta_y\mid y)
\propto
p(y\mid\boldsymbol{\beta},w,\theta_y)
\,p(w\mid\theta_w)
\,p(\boldsymbol{\beta},\theta_w,\theta_y).
```

This formulation shows why a common interface should describe concepts
rather than force all engines into one numerical parameterization. INLA
works with a sparse latent Gaussian representation and deterministic
integration. Stan-based approaches sample a posterior distribution.
`spBayes` uses MCMC implementations designed for point-referenced
spatial models. The target may be similar, but the objects and
diagnostics need not be the same.

## 4. Frozen agronomic teaching data

Version 0.7.0 adds `agri_mbg_binary`, a synthetic point-referenced
fixture generated with master seed `260901`. It contains 180 sites and
variables suitable for three teaching questions:

| Variable               | Teaching role                               |
|------------------------|---------------------------------------------|
| `soil_disease`         | binary soil-borne disease occurrence        |
| `soc_g_kg`             | continuous soil organic carbon response     |
| `canopy_temperature_C` | continuous crop-canopy temperature response |
| `elevation_m`          | terrain covariate                           |
| `ndvi`                 | vegetation covariate                        |
| `clay_g_kg`            | soil texture covariate                      |
| `x`, `y`               | synthetic projected metre coordinates       |

Load it through the normal spatial boundary:

``` r

mbg <- gs_data(
  "agri_mbg_binary",
  response = "soc_g_kg",
  coords = c("x", "y"),
  crs = 31985
)

gs_validate_data(mbg, "soc_g_kg")
gs_crs_check(mbg, require_projected = TRUE)
```

The data are teaching fixtures, not observations from a real farm.
Posterior precision from this dataset is software evidence only.

## 5. Priors are part of the analysis specification

[`prior_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
stores prior intent in quantities that have agronomic interpretation
before translation to an engine.

``` r

pr <- prior_spec(
  range = list(value = 800, prob = 0.05),
  sigma = 2,
  nugget = 1,
  fixed = 5,
  reference = FALSE
)
```

The range quantity is expressed in coordinate units. If coordinates are
metres, `range = 800` represents 800 m. A value that was reasonable in
metres would be meaningless if coordinates were accidentally degrees.
This is one reason Bayesian models do not weaken the package requirement
for an explicit projected CRS.

`sigma` represents the prior scale associated with spatial variation.
`nugget` represents an observation-scale or residual-scale prior where
the engine and family contain such a parameter. `fixed` gives a common
scale for fixed-effect priors. The engine adapter translates these
concepts into its own syntax and records the translation in the fitted
object.

A data-scaled reference preset can be requested:

``` r

pr_ref <- prior_spec(reference = TRUE)
```

Reference-preset mode uses documented data-scaled defaults when a
quantity was not supplied. It is a starting point for teaching and
exploratory work, not evidence that the default prior is scientifically
appropriate for every study.

### 5.1 What a prior should express

A useful range prior can express knowledge such as: correlation is
unlikely to remain strong beyond the longest management zone; or prior
soil surveys suggest patch scales of several hundred metres. A
process-scale prior can reflect plausible unexplained spatial variation
on the response scale. Fixed-effect priors should account for the units
or standardization of predictors.

A prior should not be selected only because it makes a sampler converge.
Computational behavior may reveal a weakly identified model, but
changing a prior solely to remove a warning changes the scientific
model. The change should be justified and documented.

## 6. Prior predictive reasoning

Before conditioning on the observed response, ask what outcomes the
prior model can generate. This is the purpose of prior predictive
checking.

For the validated `brms` route:

``` r

if (requireNamespace("brms", quietly = TRUE)) {
  fit_soc <- gs_bayes(
    mbg,
    soc_g_kg,
    covariates = c("elevation_m", "ndvi", "clay_g_kg"),
    engine = "brms",
    priors = pr,
    seed = 260901,
    approx = "hsgp",
    k = 20,
    chains = 4,
    iter = 2000
  )

  prior_sim <- gs_prior_predictive(
    fit_soc,
    draws = 500,
    seed = 260901
  )
}
```

The implementation rebuilds a prior-only `brms` model rather than
treating posterior simulations as if they were prior simulations. Other
engines preserve the prior record in 0.7.0, but prior-only predictive
simulation is blocked unless the engine-specific route has passed the
release gate.

A prior predictive distribution that routinely generates impossible
negative concentrations, implausible crop temperatures or near-certain
disease at all sites should prompt revision before the posterior is
interpreted.

## 7. Meshes as computational representations

SPDE methods represent a continuous spatial field using basis functions
defined over a triangulation. The mesh is therefore computational, but
it is not irrelevant to inference.

``` r

mesh <- mesh_auto(
  mbg,
  strategy = "balanced"
)

mesh@max_edge
mesh@cutoff
mesh@offset
mesh@provenance
```

Three automatic strategies are provided:

- `conservative`: smaller triangles and more exterior support;
- `balanced`: intermediate defaults for teaching and routine first fits;
- `fast`: coarser proposal for exploratory computation.

The object is a proposal. Backend-specific mesh construction occurs when
the model is fitted. For an important analysis, inspect the resulting
mesh relative to sampling density, domain boundary and expected spatial
range. A mesh with triangles much larger than the process scale can be
too coarse. A needlessly dense mesh can add computation without
resolving additional supported information.

## 8. INLA-SPDE for a binary soil-disease surface

A binary disease response illustrates model-based geostatistics beyond
Gaussian kriging.

``` r

if (requireNamespace("INLA", quietly = TRUE)) {
  disease_fit <- gs_bayes(
    mbg,
    soil_disease,
    covariates = c("ndvi", "clay_g_kg"),
    engine = "inla-spde",
    family = binomial(),
    priors = prior_spec(
      range = list(value = 800, prob = 0.05),
      sigma = 1,
      fixed = 2.5,
      reference = TRUE
    ),
    mesh = mesh
  )
}
```

The adapter builds a Matérn SPDE object with penalized-complexity prior
inputs for range and spatial standard deviation. A projection matrix
links observation locations to mesh nodes. Fixed effects and the latent
field are assembled into an INLA stack, and the raw INLA result is
preserved inside `GeoStatFit`.

INLA is not an MCMC sampler. Consequently, this would be conceptually
incorrect:

``` r

# Incorrect conceptual request:
# report R-hat for an INLA fit
```

Instead:

``` r

if (exists("disease_fit")) {
  inla_diag <- gs_bayes_diagnostics(disease_fit)
  inla_diag@checks
}
```

The diagnostics can retain WAIC, CPO and other INLA quantities, while
explicitly stating that R-hat and effective sample size do not apply to
deterministic nested-Laplace integration.

## 9. brms GP and HSGP spatial models

For a Gaussian response, `brms` offers a high-level Stan interface.
Version 0.7.0 exposes both exact GP syntax and an HSGP option.

``` r

if (requireNamespace("brms", quietly = TRUE)) {
  soc_hsgp <- gs_bayes(
    mbg,
    soc_g_kg,
    covariates = c("elevation_m", "ndvi", "clay_g_kg"),
    engine = "brms",
    family = gaussian(),
    priors = prior_spec(reference = TRUE),
    seed = 260901,
    approx = "hsgp",
    k = 20,
    gp_cov = "matern52",
    chains = 4,
    iter = 4000,
    warmup = 2000,
    cores = 4,
    control = list(adapt_delta = 0.95)
  )
}
```

The package creates internal `.gs_x` and `.gs_y` coordinates for the GP
term. The original `sf` object remains the authoritative spatial data
object. HSGP basis size `k` is recorded in provenance because
computational approximation is part of reproducibility.

A more complex model is not automatically better. Increasing `k` should
be supported by sensitivity analysis, predictive performance and the
spatial scale that the sampling network can identify.

## 10. MCMC diagnostics

For brms and the tmbstan route, convergence diagnostics are gathered
with `posterior`.

``` r

if (exists("soc_hsgp")) {
  dg <- gs_bayes_diagnostics(
    soc_hsgp,
    rhat = 1.01,
    ess_bulk = 400,
    ess_tail = 400
  )

  dg@checks
  dg@details$flagged
}
```

The thresholds are release defaults, not a license to ignore the shape
of traces, divergent transitions or difficult geometry. A parameter with
acceptable R-hat can still be weakly identified. Effective sample size
should be interpreted relative to the inferential quantity. Posterior
prediction may need more effective draws than a rough estimate of a
central tendency.

If the sampler reports divergences, high treedepth, poor mixing or low
effective sample size, the warning should remain visible. Possible
responses include rescaling predictors, improving priors, revisiting the
model parameterization or increasing computation. The appropriate
response depends on the cause.

## 11. Posterior prediction

Posterior prediction asks a different question from kriging based on a
single estimated variogram. Parameter and latent-field uncertainty are
propagated according to the Bayesian model and engine.

``` r

new_sites <- mbg[1:20, ]

if (exists("soc_hsgp")) {
  soc_pred <- gs_posterior_predict(
    soc_hsgp,
    new_sites,
    draws = 1000,
    probs = c(0.025, 0.5, 0.975),
    seed = 260901
  )

  soc_pred@data
}
```

The common product includes posterior mean, median and requested
quantiles when available. The `GeoStatSurface` provenance identifies the
engine and probabilities. The output should be described as posterior
predictive only when observation-level uncertainty is included by the
backend route.

For INLA-SPDE, the adapter rebuilds an INLA stack with observed and
prediction rows. Prediction responses are `NA`, so they do not
contribute new likelihood information. This is a prediction-stack
reconstruction, not a refit that treats unobserved outcomes as data.

For `sdmTMB`, the fitted Bayesian `stanfit` is preserved, but common
posterior spatial prediction remains gated in 0.7.0 until the
installed-version MCMC draw format can be translated and numerically
checked. This is preferable to silently returning a
Laplace-approximation prediction and calling it an MCMC posterior
surface.

## 12. Posterior predictive checking

A fitted posterior is not the end of the workflow. Posterior predictive
checking asks whether replicated outcomes generated under the fitted
model resemble data features that matter scientifically.

``` r

if (exists("soc_hsgp")) {
  pp_dist <- gs_pp_check(
    soc_hsgp,
    type = "distribution",
    ndraws = 100
  )

  pp_resid <- gs_pp_check(
    soc_hsgp,
    type = "residual",
    ndraws = 200
  )
}
```

The available checks include distributional shape, residual behavior,
spatial pattern and interval coverage. Do not reduce posterior
predictive checking to a single goodness-of-fit number. A model may
reproduce the marginal distribution while leaving a spatially structured
residual pattern. Another may predict central values well while
underestimating extremes.

For disease mapping, useful checks can include prevalence, concentration
of predicted probabilities near zero or one, and whether residual
spatial clustering remains. For SOC, examine tails and
heteroscedasticity. For canopy temperature, check whether the model
reproduces both warm and cool field zones.

## 13. spBayes as a Gaussian point-referenced MCMC route

`spBayes` remains valuable when the scientific model matches its
point-referenced Gaussian-process framework.

``` r

if (requireNamespace("spBayes", quietly = TRUE)) {
  fit_spb <- gs_bayes(
    mbg,
    soc_g_kg,
    covariates = c("elevation_m", "ndvi"),
    engine = "spbayes",
    priors = prior_spec(reference = TRUE),
    seed = 260901,
    n_samples = 6000,
    burnin = 3000,
    cov_model = "exponential"
  )

  spb_diag <- gs_bayes_diagnostics(fit_spb)
}
```

The 0.7.0 common adapter restricts this route to Gaussian `spLM` models.
`spBayes` itself has wider capabilities, but an orchestration layer
should not advertise an engine feature until the translation, prediction
and validation contracts are implemented. The raw fit is always
accessible for advanced engine-specific work.

A single MCMC chain does not support a meaningful between-chain R-hat.
Accordingly, the common diagnostic reports effective sample size and
engine acceptance information while leaving R-hat unavailable rather
than substituting another statistic.

## 14. spTimer and repeated monitoring

`spTimer` is a current CRAN package for Bayesian GP, AR and GPP
space-time modeling. Its place in `agriGeoStatFlow` is different from
the two-dimensional INLA and brms examples.

``` r

mon <- gs_data(
  "agri_irrigation_monitoring",
  response = "soil_moisture_pct",
  coords = c("x", "y"),
  crs = 31985
)

if (requireNamespace("spTimer", quietly = TRUE)) {
  # The installed-version adapter requires the long-format time column
  # to be identified explicitly through `time`.
  fit_timer <- gs_bayes(
    mon,
    soil_moisture_pct,
    covariates = c("soil_temperature_C", "elevation_m"),
    engine = "sptimer",
    time = "date",
    model = "GP",
    n_samples = 5000,
    burnin = 1000,
    seed = 260901
  )
}
```

Time remains part of the support. A space-time engine should not be used
merely because a table contains a date column. Repeated observations,
temporal ordering and the predictive target should justify the model.

## 15. sdmTMB plus tmbstan

`sdmTMB` represents spatial fields through an SPDE/GMRF framework and
can rebuild models for Bayesian sampling with Stan. The package
documentation emphasizes the Jacobian adjustments required for Bayesian
parameter transformations, and the 0.7.0 adapter requests
`bayesian = TRUE` before passing the TMB object to `tmbstan`.

``` r

if (
  requireNamespace("sdmTMB", quietly = TRUE) &&
  requireNamespace("tmbstan", quietly = TRUE)
) {
  fit_tmb <- gs_bayes(
    mbg,
    soc_g_kg,
    covariates = c("elevation_m", "ndvi"),
    engine = "sdmTMB",
    priors = prior_spec(reference = TRUE),
    mesh = mesh,
    seed = 260901,
    chains = 4,
    iter = 2000,
    warmup = 1000,
    control = list(adapt_delta = 0.9)
  )
}
```

This route uses PC Matérn prior intent and Normal fixed-effect priors
where the backend supports the translation. The full `stanfit` is
preserved for standard Stan diagnostics. Posterior spatial prediction is
deliberately not exposed through the common product until the draw
adapter has passed its independent numerical gate.

## 16. Predictive comparison with PSIS-LOO

Predictive criteria are useful when they correspond to the same
observations and comparable likelihoods. For compatible brms fits:

``` r

if (exists("soc_hsgp")) {
  # Example only: fit an alternative model first.
  # soc_hsgp_alt <- gs_bayes(...)
  # cmp <- gs_loo(base = soc_hsgp, alternative = soc_hsgp_alt)
}
```

[`gs_loo()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
uses PSIS-LOO for models that expose compatible pointwise log
likelihoods under the common contract, following the
predictive-evaluation principles described by Vehtari et al. (2017). It
records expected log predictive density, effective number of parameters,
LOO information criterion and the maximum Pareto-k diagnostic.

INLA WAIC or CPO is not relabeled as LOO. A table that places unlike
criteria under the same column heading would create apparent
comparability that the methods do not support.

## 17. Three agronomic workflows

### 17.1 Soil organic carbon

Scientific question: how does SOC vary spatially after accounting for
terrain, vegetation and clay?

A defensible workflow is:

1.  inspect sampling support and CRS;
2.  standardize or interpret covariates on meaningful scales;
3.  formulate priors for spatial range, process variation and fixed
    effects;
4.  inspect the mesh or HSGP basis sensitivity;
5.  fit the model;
6.  diagnose computation;
7.  check posterior predictive distribution and residual spatial
    pattern;
8.  predict with credible or predictive intervals;
9.  compare only scientifically plausible alternatives;
10. report the spatial scale supported by data and priors.

### 17.2 Soil-borne disease occurrence

Scientific question: what is the posterior probability of occurrence
across the sampled domain?

A binary likelihood is required. A Gaussian transformation of zeros and
ones is not an equivalent analysis. Report posterior occurrence
probability and its uncertainty, not a continuous kriging prediction
clipped to the interval `[0,1]`.

### 17.3 Canopy temperature

Scientific question: where are canopy temperatures unusually high after
accounting for vegetation status and terrain?

The response is continuous, but the operational target may be exceedance
probability rather than posterior mean. Version 0.7.0 common prediction
provides posterior summaries; specialized exceedance products can be
constructed from the retained backend draws and are candidates for later
product-layer consolidation.

## 18. What the common API does not imply

The statement

``` r

fit1 <- gs_bayes(..., engine = "inla-spde")
fit2 <- gs_bayes(..., engine = "brms")
```

does not imply that `fit1` and `fit2` have identical priors, latent
representations or numerical integration. Even apparently similar Matérn
models can differ through mesh approximation, GP basis,
parameterization, likelihood details and default priors.

The common interface exists so that the analyst can state shared
scientific concepts, preserve provenance and obtain compatible products
when they are genuinely defined. It should make differences easier to
audit, not hide them.

## 19. Validation strategy for Bayesian engines

Deterministic engine equivalence is inappropriate for Bayesian methods
that use different approximations or samplers. Version 0.7.0 therefore
defines several numerical gates:

1.  **prior translation tests:** engine objects must reflect the
    declared prior intent;
2.  **mesh tests:** coordinate extent and mesh settings must survive
    translation;
3.  **simulation recovery:** fitted posterior intervals should recover
    known generating values at expected rates across repeated simulated
    datasets;
4.  **MCMC diagnostics:** slow gates require R-hat and effective
    sample-size thresholds for MCMC engines;
5.  **posterior prediction:** dimensions, CRS, probabilities and
    coverage are checked at frozen locations;
6.  **prior predictive identity:** prior-only simulations are kept
    separate from posterior simulations;
7.  **predictive comparison:** LOO is compared only when log-likelihood
    contracts are compatible.

These gates are more informative than checking whether two Bayesian
packages return the same decimal number.

## 20. Reproducibility and provenance

A Bayesian result depends on more than the R formula. Archive:

- package version;
- engine version;
- R version;
- seed;
- prior specification;
- mesh or basis settings;
- family and link;
- MCMC chains, iterations and warmup when applicable;
- sampler control settings;
- posterior diagnostic thresholds;
- prediction probabilities;
- data support and CRS.

``` r

if (exists("soc_hsgp")) {
  soc_hsgp@provenance
  gs_engine_fit(soc_hsgp)
}
```

The raw engine object is retained intentionally. A future reviewer
should be able to inspect sampler diagnostics or INLA components not
standardized by the package.

## 21. Prior sensitivity as part of the analysis

A spatial prior is scientifically consequential when the data contain
limited information about the range, marginal spatial variance, nugget,
or regression coefficients. Sensitivity analysis should therefore focus
on priors that can materially change the agronomic conclusion rather
than cycling mechanically through many alternatives. A useful workflow
is to define a central prior set, identify one or two defensible
alternatives, refit the model, and compare posterior predictions,
uncertainty widths, spatial range, and any decision threshold that
matters to the study.

For example, a soil-carbon study may be sensitive to whether the prior
puts substantial mass on very short spatial ranges. Short-range priors
can permit locally variable surfaces, whereas longer-range priors favor
broader spatial continuity. The relevant question is not which prior
gives the smallest information criterion. The question is whether the
scientific conclusion, such as the estimated area below a carbon
threshold or the ranking of candidate sampling zones, changes under
defensible prior knowledge.

``` r

if (exists("mbg")) {
  prior_central <- prior_spec(range = 800, sigma = 3, nugget = 2, fixed = 5)
  prior_shorter <- prior_spec(range = 400, sigma = 3, nugget = 2, fixed = 5)
  prior_longer  <- prior_spec(range = 1400, sigma = 3, nugget = 2, fixed = 5)
}
```

The package deliberately stores the declared `PriorSpec` in fit
provenance so that a sensitivity table can be reconstructed later. When
an engine requires a parameterization that differs from the common
grammar, the translated engine-specific prior should also be inspected
through
[`gs_engine_fit()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md).

## 22. Computational scaling and engine choice

Bayesian spatial models can be computationally demanding for different
reasons. INLA-SPDE gains efficiency by representing a continuous field
on a sparse mesh. HSGP approximates a Gaussian process through a finite
basis and can reduce the cost of dense covariance calculations.
`spBayes` provides direct Gaussian-process MCMC machinery and can be
attractive for classical Gaussian model-based geostatistics. `spTimer`
addresses explicitly temporal hierarchical models. Bayesian `sdmTMB`
uses a TMB representation combined with MCMC through `tmbstan` when the
required software stack is available.

These approaches are not interchangeable implementations of one
numerical algorithm. Their approximations, latent representations,
priors, supported likelihoods, and diagnostics differ. Engine choice
should therefore consider the scientific likelihood, data size,
geometry, need for space-time structure, computational budget, and
whether a required posterior quantity is available through the adapter.
Version 0.7.0 does not silently fall back to another engine when a
requested posterior operation is not validated for the selected backend.

For teaching and reproducible analysis, start with a reduced dataset or
a deliberately coarse computational specification to verify the complete
workflow. Increase mesh resolution, HSGP basis dimension, chains,
iterations, or other controls only after the model specification and
diagnostics are coherent. Computational refinement should be documented
because a more expensive fit can still represent a poorly chosen model.

## 23. Spatial validation is different from ordinary predictive comparison

PSIS-LOO is useful when pointwise log-likelihood contributions are
available and the importance-sampling diagnostics are acceptable. It
does not automatically answer the question of prediction at a spatially
separated location. In spatial data, nearby observations can make
observation-level leave-one-out performance optimistic for a target that
involves transfer to new parts of a field, farm, watershed, or region.

The resampling tools introduced in version 0.6.0 remain relevant after
the Bayesian layer is added. A Bayesian model can have well-behaved
R-hat, adequate ESS, and a favorable LOO score while still requiring a
spatially separated validation design for the intended application.
Conversely, a blocked validation scheme may be unnecessarily severe when
the actual task is interpolation among densely monitored points.

For that reason,
[`gs_loo()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
in version 0.7.0 is intentionally narrow and does not relabel WAIC, CPO,
DIC, or a spatial cross-validation score as LOO. The analyst should
state which predictive target is being assessed and choose a validation
design that reproduces that target as closely as possible.

## 24. Credible intervals, predictive intervals, and decision statements

A posterior interval for a latent spatial mean is not the same object as
a posterior predictive interval for a new observation. The predictive
distribution also includes observation-level variability, and its
interval will generally be wider. This distinction is particularly
important for agricultural thresholds. Estimating the probability that
latent soil pH is below a management threshold and predicting whether
the next laboratory observation will fall below that threshold are
different questions.

Reports should name the target explicitly. Useful wording includes “95%
posterior credible interval for the latent mean,” “95% posterior
predictive interval for a new observation,” and “posterior probability
that the latent response is below the agronomic threshold.” Avoid
generic labels such as “Bayesian confidence interval” because they
obscure the estimand and can encourage incorrect interpretation.

When a probability map is used for action, report the threshold, the
posterior event being calculated, and the decision rule separately. A
map showing `P(pH < 5.5 | data) > 0.8` describes uncertainty about a
defined event. Whether 0.8 is sufficient to trigger liming, additional
sampling, or another action is a decision criterion that should be
justified outside the statistical model.

## 25. Common mistakes in Bayesian geostatistics

- **Choosing priors after seeing the desired map.** Prior sensitivity
  should test defensible assumptions, not tune the posterior toward a
  preferred surface.
- **Treating a mesh as a neutral plotting grid.** Mesh resolution
  changes the latent approximation and should be checked for adequacy
  and computational stability.
- **Reporting MCMC diagnostics for deterministic INLA output.** R-hat
  and ESS are sampler diagnostics and are not manufactured for INLA
  fits.
- **Calling WAIC, DIC, CPO and PSIS-LOO the same criterion.** They have
  different constructions and should retain their names.
- **Ignoring spatial prediction targets.** Observation-level LOO can
  answer a different question from transfer to a spatially separated
  region.
- **Using posterior intervals without naming the estimand.** Latent
  means, future observations and threshold probabilities require
  different posterior summaries.
- **Hiding engine-specific limitations behind a common API.** A unified
  interface should simplify syntax while preserving the distinction
  between validated backend capabilities.

## 26. Reporting checklist

Before a Bayesian spatial result enters a thesis, manuscript or
technical report, document:

experimental or survey support;

projected CRS and coordinate units;

response family and link;

fixed covariates and their scales;

spatial-process representation;

prior distributions and their rationale;

mesh or HSGP settings;

engine and version;

seed and MCMC settings where relevant;

R-hat, ESS, divergences and other sampler diagnostics where applicable;

INLA-specific diagnostics for deterministic approximation;

prior predictive reasoning;

posterior predictive checks;

prediction target and interval type;

evidence of spatial or covariate extrapolation;

predictive-comparison criterion and its compatibility requirements;

sensitivity to important prior or computational choices;

limits of interpretation.

## 27. Function-selection guide

| Question | Start with | Escalate when needed |
|----|----|----|
| How do I describe common prior intent? | [`prior_spec()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | engine-specific prior controls |
| How do I propose an SPDE mesh? | [`mesh_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | manual engine mesh inspection |
| How do I fit a binary spatial outcome? | `gs_bayes(..., family = binomial())` | alternative link or richer hierarchy |
| How do I fit a Gaussian GP/HSGP? | `gs_bayes(..., engine = "brms")` | basis sensitivity and prior sensitivity |
| How do I use sparse SPDE inference? | `gs_bayes(..., engine = "inla-spde")` | mesh/prior sensitivity |
| How do I inspect prior outcomes? | [`gs_prior_predictive()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | manual backend checks |
| How do I predict posterior outcomes? | [`gs_posterior_predict()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | backend-specific derived quantities |
| How do I check fit to observed patterns? | [`gs_pp_check()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | targeted discrepancy measures |
| How do I check MCMC convergence? | [`gs_bayes_diagnostics()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | backend trace and sampler diagnostics |
| How do I compare compatible brms fits? | [`gs_loo()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md) | K-fold spatial validation when dependence demands it |

## 28. Minimum integrated workflow

A compact advanced analysis is:

``` r

mbg <- gs_data(
  "agri_mbg_binary",
  response = "soc_g_kg",
  coords = c("x", "y"),
  crs = 31985
)

pr <- prior_spec(
  range = 800,
  sigma = 3,
  nugget = 2,
  fixed = 5,
  reference = TRUE
)

mesh <- mesh_auto(mbg, strategy = "balanced")

if (requireNamespace("INLA", quietly = TRUE)) {
  fit <- gs_bayes(
    mbg,
    soc_g_kg,
    covariates = c("elevation_m", "ndvi", "clay_g_kg"),
    engine = "inla-spde",
    priors = pr,
    mesh = mesh
  )

  diag <- gs_bayes_diagnostics(fit)
  pp <- gs_pp_check(fit, type = "spatial")
  pred <- gs_posterior_predict(fit, mbg[1:20, ])
}
```

The order is intentional. A model should not be selected, mapped and
reported before its prior assumptions, computation and predictive
behavior have been checked.

## Final perspective

Bayesian geostatistics is most useful when it makes uncertainty and
hierarchy explicit. Its scientific advantage does not come from
replacing a p-value with a posterior interval or from automatically
producing smoother maps. It comes from stating a probability model for
observations and latent spatial structure, incorporating defensible
prior information, propagating uncertainty, and evaluating whether the
fitted model reproduces features of the data that matter to the
agronomic question.

In `agriGeoStatFlow`, the recommended sequence is:

**design and spatial support -\> response model -\> prior intent -\>
mesh or GP representation -\> Bayesian fit -\> computational diagnostics
-\> prior/posterior predictive checking -\> posterior prediction -\>
predictive validation/comparison -\> reporting and provenance.**

The 0.7.0 layer keeps the engine visible throughout that sequence. This
is deliberate. A unified API should reduce avoidable translation errors
while preserving the statistical distinctions that determine what can
legitimately be inferred.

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

The 0.9.0 automated search does not mix Bayesian and classical
candidates in a single RMSE leaderboard by default. Bayesian models
carry prior choices, posterior diagnostics and predictive criteria whose
interpretation is not captured by a generic variogram-family Cartesian
product. Use the Bayesian workflow in this vignette and compare
compatible models with engine-appropriate diagnostics.

[`geostat_engines()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
records INLA-SPDE, brms, spBayes, spTimer, sdmTMB and PyMC as distinct
engines or future benchmarking paths. This does not imply that their
priors, latent processes or posterior approximations are numerically
interchangeable. PyMC remains a registry/bridge engine in 0.9.0, not a
silent replacement for the R-first Bayesian adapters.

[`gs_provenance()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
is especially valuable for Bayesian models because it records engine and
package metadata together with stored prior/model information. For MCMC
work, also archive seeds, sampler settings and posterior objects; a
provenance hash verifies metadata identity but cannot reconstruct
posterior draws that were not saved.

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

Anderson, Sean C., Eric J. Ward, Philina A. English, Lewis A. K.
Barnett, and James T. Thorson. 2025. “sdmTMB: An r Package for Fast,
Flexible, and User-Friendly Generalized Linear Mixed Effects Models with
Spatial and Spatiotemporal Random Fields.” *Journal of Statistical
Software* 115 (2): 1–46. <https://doi.org/10.18637/jss.v115.i02>.

Bakar, Khandoker Shuvo, and Sujit K. Sahu. 2015. “spTimer:
Spatio-Temporal Bayesian Modeling Using r.” *Journal of Statistical
Software* 63 (15): 1–32. <https://doi.org/10.18637/jss.v063.i15>.

Bürkner, Paul-Christian. 2017. “Brms: An r Package for Bayesian
Multilevel Models Using Stan.” *Journal of Statistical Software* 80 (1):
1–28. <https://doi.org/10.18637/jss.v080.i01>.

Finley, Andrew O., Sudipto Banerjee, and Alan E. Gelfand. 2015. “spBayes
for Large Univariate and Multivariate Point-Referenced Spatio-Temporal
Data Models.” *Journal of Statistical Software* 63 (13): 1–28.
<https://doi.org/10.18637/jss.v063.i13>.

Lindgren, Finn, Håvard Rue, and Johan Lindström. 2011. “An Explicit Link
Between Gaussian Fields and Gaussian Markov Random Fields: The
Stochastic Partial Differential Equation Approach.” *Journal of the
Royal Statistical Society: Series B (Statistical Methodology)* 73 (4):
423–98. <https://doi.org/10.1111/j.1467-9868.2011.00777.x>.

Monnahan, Cole C., and Kasper Kristensen. 2018. “No-u-Turn Sampling for
Fast Bayesian Inference in ADMB and TMB: Introducing the Adnuts and
Tmbstan r Packages.” *PLOS ONE* 13 (5): e0197954.
<https://doi.org/10.1371/journal.pone.0197954>.

Vehtari, Aki, Andrew Gelman, and Jonah Gabry. 2017. “Practical Bayesian
Model Evaluation Using Leave-One-Out Cross-Validation and WAIC.”
*Statistics and Computing* 27 (5): 1413–32.
<https://doi.org/10.1007/s11222-016-9696-4>.
