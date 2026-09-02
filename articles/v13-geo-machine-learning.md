# Geo-Machine Learning, Residual Kriging, and Area of Applicability

## 1. Purpose of this vignette

Version 0.8.0 adds a machine-learning layer to `agriGeoStatFlow`, but
the package does not treat machine learning as a replacement for
geostatistics or spatial design. The purpose of the new layer is
narrower and more useful: fit flexible predictive relationships between
an agronomic response and environmental covariates, evaluate those
relationships under spatially realistic resampling, quantify conditional
response quantiles when a quantile forest is appropriate, identify
residual spatial structure that may justify residual kriging, and map
the predictor-space domain in which the validation result is expected to
apply.

The central workflow is:

**define target -\> audit predictors -\> spatial resampling -\> fit QRF
-\> inspect spatial performance -\> tune under the same spatial logic
-\> inspect cross-fitted residuals -\> residual kriging if justified -\>
AOA -\> explanation with caution -\> reporting**.

This sequence is intentionally conservative. Random forests are powerful
nonlinear predictors, but a high apparent accuracy under ordinary random
cross-validation can be misleading when nearby observations share
environmental conditions. Similarly, a visually smooth prediction map
does not establish transferability to unsampled environmental
combinations.

The teaching dataset used here is synthetic and frozen. It contains no
field evidence and must not be cited as an empirical result.

## 2. Learning objectives

After completing this vignette, the reader should be able to:

1.  distinguish a predictive ML model from a geostatistical covariance
    model;
2.  explain why spatial resampling must be chosen before hyperparameter
    tuning;
3.  fit a quantile random forest with
    [`ml_ranger()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md)
    and
    [`gs_ml()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md);
4.  interpret conditional QRF quantiles without calling them kriging
    standard errors;
5.  tune `mtry` and terminal-node size under spatial folds;
6.  construct residual kriging from out-of-fold residuals rather than
    optimistic in-sample residuals;
7.  distinguish ML mean-function uncertainty from residual-kriging
    variance;
8.  compute a Dissimilarity Index and Area of Applicability with the
    same validation folds used for model fitting;
9.  interpret variable importance, PDP, and ALE as model-explanation
    summaries rather than causal effects;
10. build a reproducible agronomic mapping workflow that reports
    performance, transferability, and residual spatial structure
    separately.

## 3. The teaching dataset

``` r

library(agriGeoStatFlow)

ml_dat <- gs_data(
  "agri_ml_mapping",
  response = "yield_t_ha",
  coords = c("x", "y"),
  crs = 31985
)
```

The frozen fixture contains 420 synthetic sampling locations. Variables
include elevation, slope, NDVI, clay content, electrical conductivity,
soil moisture, yield, and soil organic carbon. The response-generating
equations contain nonlinear terms and a spatial residual component so
that the dataset can illustrate both flexible regression and residual
spatial structure.

Before model fitting, identify the intended prediction task. A model
trained to predict yield within one field has a different validation
target from a model intended to transfer across farms or seasons. The
0.8.0 API cannot infer that scientific target from the response column
alone.

## 4. Predictor audit before fitting

A predictor should be available at prediction time, measured on a
compatible support, and scientifically defensible. Avoid predictors that
contain the response directly or indirectly. For example, a post-harvest
variable that is only known after yield measurement may produce a high
apparent predictive score but cannot support prospective yield mapping.

The package blocks the simplest target-leakage error by refusing to use
the response column as a predictor. It also refuses missing predictor
values rather than silently imputing them. More subtle leakage remains
the analyst’s responsibility.

``` r

predictors <- c(
  "ndvi",
  "elevation_m",
  "slope_deg",
  "EC_dS_m",
  "clay_g_kg",
  "soil_moisture_pct"
)
```

Coordinates are not automatically added as predictors. If they are
deliberately included, the analyst should justify that decision because
coordinates can act as a flexible surrogate for location and may reduce
transferability.

## 5. Declare the learner

The default learner specification is a quantile random forest using
`ranger`.

``` r

learner <- ml_ranger(
  num_trees = 1000L,
  quantiles = c(.05, .50, .95),
  importance = "permutation",
  num_threads = 1L
)
```

`num_threads = 1L` is the reproducibility default. Users may increase
the number of threads for performance, but exact numerical
reproducibility can depend on the engine and platform. The package
records the installed `ranger` version in provenance.

The quantile vector must be strictly increasing and lie inside `(0,1)`.
The package does not automatically reinterpret percentages such as `5`,
`50`, and `95` as probabilities.

## 6. Spatial resampling is part of the model specification

The default
[`gs_ml()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md)
call requires a `SpatialCVSpec`. This design decision prevents a tuning
workflow from silently falling back to ordinary random cross-validation.

``` r

cv_plan <- spcv_blocks(
  k = 5
)
```

Alternative plans include coordinate k-means and buffered validation.
The right choice depends on the prediction target. If the practical task
is interpolation into nearby unsampled locations, a modest spatial
separation may be reasonable. If the task is transfer to new fields or
distinct landscape units, a more stringent separation may be necessary.

The folds are stored in the fitted object’s provenance. They are not
regenerated for AOA using a different random seed or a different
validation philosophy.

## 7. Fit the first QRF model

``` r

fit_ml <- gs_ml(
  ml_dat,
  yield_t_ha,
  predictors = predictors,
  learner = learner,
  resampling = cv_plan,
  seed = 260901
)
```

The fitted object contains two kinds of information. First, it stores
the final random forest fitted to all observations for prediction.
Second, it stores out-of-fold predictions from the spatial validation
scheme. The second component is the appropriate starting point for
reporting validation metrics and constructing cross-fitted residuals.

Do not report the training error as predictive performance. A random
forest can fit complex patterns within the training data, and spatial
autocorrelation can make nearby validation observations easier to
predict than truly independent target locations.

## 8. Conditional mean prediction

Prediction through the common API uses
[`gs_predict()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md).

``` r

pred <- gs_predict(
  fit_ml,
  ml_dat[1:20, ],
  type = "prediction"
)
```

For a pure `ranger` regression fit, `prediction` is the conditional
mean-type forest prediction returned by the backend. It should be
interpreted on the response scale. When a prediction grid is supplied as
a `stars` object whose attributes contain the required predictors, the
result is returned under the `GeoStatSurface` product contract.

## 9. Quantile random forests

Quantile regression forests estimate conditional response quantiles. The
current `ranger` backend supports this route directly when the forest is
fitted with `quantreg = TRUE`.

``` r

qpred <- gs_predict(
  fit_ml,
  ml_dat[1:20, ],
  type = "quantile",
  quantiles = c(.05, .50, .95)
)
```

The resulting columns are `q05`, `q50`, and `q95`. Their spread reflects
conditional distributional information learned by the QRF. It is not the
same object as a geostatistical kriging variance. The package therefore
refuses `type = "se"` for the QRF route rather than manufacturing a
standard-error label from quantile width.

A broad conditional interval can indicate heterogeneous response
behavior in a portion of predictor space. A narrow interval does not
guarantee that the location is inside the model’s Area of Applicability.
Conditional distributional spread and transferability answer different
questions.

## 10. Tune only under spatial resampling

[`gs_ml_tune()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md)
compares candidate values of `mtry` and terminal-node size using a
spatial resampling plan.

``` r

tuning <- gs_ml_tune(
  fit_ml,
  grid = expand.grid(
    mtry = c(2, 3, 4),
    min_node_size = c(3, 5, 10)
  ),
  metric = "rmse",
  seed = 260902
)
```

The returned `GeoStatCompare` object is labelled as
hyperparameter-tuning evidence. It is not an external validation result
because the same folds are used to choose the hyperparameters. A
manuscript that tunes and reports performance on the same folds should
make that limitation clear or, preferably, add an outer validation layer
when sample size permits.

The smallest RMSE is not an automatic scientific decision. Inspect
whether the selected learner is stable across folds and whether apparent
gains are meaningful relative to the variation among spatial partitions.

## 11. Cross-fitted residuals

The final model can leave spatial structure unexplained. A naive
workflow would compute residuals from predictions made on the same
observations used to fit the random forest. Those residuals can be too
small and can misrepresent spatial dependence.

[`gs_residual_kriging()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md)
therefore uses out-of-fold predictions by default.

``` r

fit_rk <- gs_residual_kriging(
  fit_ml,
  crossfit = TRUE
)
```

For each training observation, the residual is calculated from a
prediction produced by a model that did not use that observation in the
corresponding fold. If repeated folds are available, the package
averages the out-of-fold predictions for that observation before
computing the cross-fitted residual.

## 12. Residual variography

Residual kriging is only useful if there is meaningful residual spatial
dependence after the ML mean function has been fitted. The residual
component is represented by an ordinary-kriging fit using `gstat` and
the package’s established variogram machinery.

The purpose is not to force every ML model into a hybrid. If the
residual variogram is nearly pure nugget or if spatial validation shows
no practical gain, retaining the simpler ML model may be preferable.

The hybrid prediction has the form

``` math
\widehat{Y}(s) = \widehat{m}_{ML}(X_s) + \widehat{e}_{K}(s),
```

where the first term is the learned ML mean function and the second is
the kriged cross-fitted residual.

## 13. Prediction from the hybrid

``` r

rk_pred <- gs_predict(
  fit_rk,
  ml_dat[1:20, ],
  type = "prediction"
)
```

The response-scale prediction is formed by adding the ML prediction and
the residual kriging prediction.

``` r

rk_se <- gs_predict(
  fit_rk,
  ml_dat[1:20, ],
  type = "se"
)
```

The `se` route returns the residual-kriging standard error only. It does
not include uncertainty from estimating the random-forest mean function.
The provenance states this limitation explicitly.

## 14. Why hybrid QRF quantiles are blocked

It may be tempting to add the kriged residual prediction to each QRF
quantile and call the result a hybrid predictive interval. That
operation does not automatically represent the joint uncertainty of the
ML and residual spatial components. Version 0.8.0 therefore blocks
`type = "quantile"` for residual-kriging fits.

A future fully probabilistic hybrid model could propagate both
components jointly. Until then, the package prefers an explicit
limitation over a numerically convenient but statistically ambiguous
interval.

## 15. Area of Applicability

A model can perform well under spatial cross-validation and still be
asked to predict into environmental conditions that are poorly
represented by training data. The Area of Applicability addresses this
transferability problem in predictor space.

``` r

if (requireNamespace("CAST", quietly = TRUE)) {
  aoa <- gs_aoa(
    fit_ml,
    ml_dat
  )
}
```

[`gs_aoa()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md)
delegates the Dissimilarity Index and AOA calculation to `CAST`. The
call passes the training predictors, the variable-importance weights
from the fitted random forest, and the spatial training/test folds
retained by
[`gs_ml()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md).
For buffered spatial validation, the explicit training indices are also
supplied because the training set is not simply the complement of the
test set.

## 16. Interpreting DI and AOA

DI measures how dissimilar a new predictor combination is from the
training information under the CAST methodology. AOA is obtained by
comparing DI with a threshold calibrated from the training-data
validation structure.

A site inside the AOA is not guaranteed to have a small error. Rather,
the model is being applied within a predictor-space domain for which the
cross-validation performance is considered relevant under the method
assumptions. A site outside the AOA should be labelled as extrapolation
in predictor space even if it is geographically close to a training
location.

This distinction is especially useful in digital soil mapping and
precision agriculture because a management field may contain
environmental combinations absent from the sampled sites.

## 17. AOA is not an uncertainty interval

The AOA product should be reported alongside, not instead of, predictive
uncertainty. Consider three different outputs:

1.  QRF quantiles describe conditional response distribution learned by
    the forest.
2.  Residual-kriging variance describes uncertainty in the residual
    spatial interpolation component under that model.
3.  AOA describes whether the new predictor combination is supported by
    the training predictor space and validation design.

These quantities are complementary. Combining them into a single
undocumented score would obscure their different meanings.

## 18. Permutation importance

``` r

imp <- gs_explain(
  fit_ml,
  method = "permutation"
)
```

Permutation importance summarizes how strongly predictive performance
depends on a predictor inside the fitted random forest. Correlated
predictors can share or redistribute importance. A low importance score
does not prove that a variable is biologically irrelevant, and a high
score does not prove a causal effect.

When interpretation is a central scientific objective, report predictor
definitions, spatial structure, correlation, and data support alongside
importance values.

## 19. Partial dependence

``` r

pdp_ndvi <- gs_explain(
  fit_ml,
  method = "pdp",
  variables = "ndvi"
)
```

The 0.8.0 PDP implementation varies a numeric predictor over a
representative grid while averaging predictions over the observed
distribution of the other model predictors. This can create unrealistic
predictor combinations when covariates are strongly correlated. For
example, changing soil moisture while holding other variables at
observed combinations may imply combinations that do not occur in the
field.

Use PDP as a description of the fitted model, not as a controlled
experimental response curve.

## 20. Accumulated local effects

``` r

ale_ec <- gs_explain(
  fit_ml,
  method = "ale",
  variables = "EC_dS_m"
)
```

ALE summarizes local prediction differences within intervals of the
observed predictor distribution and then accumulates those effects. This
can be more appropriate than PDP when predictors are correlated, but it
still remains a model-explanation device. Version 0.8.0 implements a
first-order numerical ALE for numeric predictors.

The result carries a spatial-caution message in its metadata. The
message is part of the object contract so downstream reports do not
silently lose the inferential limitation.

## 21. Spatial confounding and interpretation

Spatially structured covariates can proxy for omitted processes. An
elevation variable may partly represent drainage, soil development, or
management history. NDVI may reflect crop condition, soil water,
nutrient status, and phenological timing simultaneously.
Machine-learning importance cannot separate these causal pathways
automatically.

If scientific explanation rather than prediction is the primary
objective, combine model explanation with experimental knowledge, causal
reasoning, independent measurements, and sensitivity analyses. Do not
convert feature importance into agronomic mechanism without additional
evidence.

## 22. Comparing ML and residual kriging

A useful comparison asks whether kriging cross-fitted residuals improves
spatial prediction for the intended target. The comparison should use
spatially appropriate assessment data. Training error is not suitable.

Possible reporting elements include spatial-CV RMSE for the pure ML
model, spatial-CV RMSE for a properly nested hybrid evaluation, residual
variogram structure, proportion of the prediction domain inside the AOA,
and sensitivity of results to the spatial partition.

Version 0.8.0 provides the fitting composition and stores the required
fold information, but a publication-grade nested comparison should be
designed explicitly when hyperparameters and residual spatial models are
selected from the same data.

## 23. Mapping soil organic carbon

The same fixture can use `SOC_g_kg` as the response.

``` r

fit_soc <- gs_ml(
  ml_dat,
  SOC_g_kg,
  predictors = c(
    "elevation_m", "slope_deg", "ndvi",
    "clay_g_kg", "EC_dS_m", "soil_moisture_pct"
  ),
  resampling = spcv_blocks(k = 5),
  seed = 260903
)
```

For digital soil mapping, report whether predictor rasters have matching
support and temporal relevance. A vegetation index from a different
season or a terrain derivative computed at a very different resolution
can introduce support mismatch even when all columns are numerically
available.

## 24. Mapping yield

Yield mapping often combines soil, terrain, remote-sensing, and
management information. The flexible mean function can capture nonlinear
interactions, but validation should match the intended deployment. If
the model will be used in a new field, random points from the original
field are not an adequate test of transferability.

A field-level or block-level resampling design can be more informative
when enough independent spatial units are available. The AOA should then
be evaluated for the destination field using the same predictors and
validation logic.

## 25. Tuning and external validation

Tuning is a model-selection activity. External validation is a
performance-assessment activity. When the same spatial folds are used to
select hyperparameters and to report the final score, performance can
still be optimistic because the folds informed the model choice.

For high-stakes mapping, use nested resampling or an independent spatial
validation set. The package labels the
[`gs_ml_tune()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md)
result as `hyperparameter_tuning_not_external_performance` to make this
distinction visible in downstream workflows.

## 26. Missing values and extrapolation

Version 0.8.0 does not silently impute missing ML predictors during
fitting or prediction. Imputation choices can alter both the prediction
and the predictor-space distances used for AOA. If imputation is
scientifically justified, perform it as an explicit preprocessing step
and document the method before constructing the `GeoStatFit`.

Likewise, do not replace an AOA warning by clipping predictor values to
the observed range. That changes the prediction problem. A domain
outside the supported predictor space should be reported as such or
addressed through additional sampling.

## 27. Reproducibility

The fitted object records the package version, R version, `ranger`
version, seed, predictor names, learner specification, resampling
object, out-of-fold predictions, folds, and QRF quantiles.
[`gs_aoa()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md)
records the installed CAST version in the output provenance.

For computationally intensive analyses, also record thread count,
operating system, and any preprocessing of predictor rasters. The
package defaults to a single ranger thread because it is a simpler
reproducibility baseline.

## 28. Reporting checklist

Before reporting a Geo-ML spatial map, document:

- the response and prediction target;
- the sampling design and spatial support;
- all predictors and their acquisition dates or scales when relevant;
- the spatial resampling scheme and its parameters;
- learner hyperparameters and whether they were tuned;
- the seed and installed engine version;
- out-of-fold spatial performance;
- QRF quantiles if used and their interpretation;
- whether residual kriging was based on cross-fitted residuals;
- the residual variogram and whether the hybrid improved relevant
  validation;
- the meaning and limitation of residual-kriging SE;
- the DI/AOA method and proportion of the prediction domain outside AOA;
- explanation method and caution about correlation, spatial confounding,
  and causality;
- evidence for transfer to the intended deployment domain.

## 29. Integrated starter workflow

``` r

library(agriGeoStatFlow)

d <- gs_data(
  "agri_ml_mapping",
  response = "yield_t_ha",
  coords = c("x", "y"),
  crs = 31985
)

preds <- c(
  "ndvi", "elevation_m", "slope_deg",
  "EC_dS_m", "clay_g_kg", "soil_moisture_pct"
)

fit <- gs_ml(
  d,
  yield_t_ha,
  predictors = preds,
  learner = ml_ranger(
    num_trees = 1000L,
    quantiles = c(.05,.50,.95)
  ),
  resampling = spcv_blocks(k = 5),
  seed = 260901
)

q <- gs_predict(
  fit,
  d[1:20, ],
  type = "quantile"
)

rk <- gs_residual_kriging(
  fit,
  crossfit = TRUE
)

imp <- gs_explain(
  fit,
  "permutation"
)

if (requireNamespace("CAST", quietly = TRUE)) {
  domain <- gs_aoa(fit, d)
}
```

## 30. Final perspective

Geo-Machine Learning adds flexibility to the `agriGeoStatFlow` grammar,
but the package keeps the order of reasoning unchanged. First define
what is sampled and what will be predicted. Then choose a validation
design that represents that prediction target. Fit the flexible mean
function only after those decisions. Inspect whether residual spatial
dependence remains. Use residual kriging only when it solves a
demonstrated problem. Finally, examine whether the prediction domain
resembles the training predictor space.

The practical contribution of version 0.8.0 is therefore not simply a
random-forest wrapper. It is the connection among spatial resampling,
QRF distributional prediction, cross-fitted residual geostatistics,
predictor-space transferability, and transparent model explanation under
one reproducible object grammar.

## 31. Predictor correlation and importance stability

Agronomic predictors are often strongly correlated. Clay content,
water-holding capacity, electrical conductivity, topographic position,
and vegetation indices can share spatial patterns. In a random forest,
correlated variables can substitute for one another. As a result,
permutation importance may be divided among several variables or may
change when one correlated variable is removed.

A useful sensitivity analysis refits the model under scientifically
defensible predictor subsets and asks whether the main prediction
pattern, spatial validation score, and AOA change materially. This is
more informative than treating one importance ranking as a permanent
hierarchy of agronomic mechanisms.

When a predictor is expensive to acquire, importance can help motivate a
reduced candidate set, but the reduction should be evaluated under the
same spatial resampling scheme. Removing a variable because its training
importance is small and then claiming improved generalization from the
same data is not sufficient evidence.

## 32. Feature selection under spatial validation

Feature selection can itself overfit. If dozens of predictor
combinations are screened and the best subset is chosen using one set of
spatial folds, the selected subset has adapted to those folds. Version
0.8.0 does not automatically perform large-scale feature selection for
this reason.

A disciplined workflow can use domain knowledge to define a small set of
plausible predictor groups, compare those groups under spatial
resampling, and reserve an outer validation layer for final performance
assessment. This is consistent with the package philosophy that
model-selection evidence and performance evidence should not be silently
merged.

For example, a soil-carbon workflow might compare a terrain-only set, a
terrain-plus-remote-sensing set, and a full set including measured soil
covariates. The comparison should answer whether the added information
improves transfer to the target domain, not merely whether training fit
increases.

## 33. Spatial resolution and support mismatch

Machine-learning software usually treats predictor columns as ordinary
numerical inputs. Spatial mapping requires an additional question: what
area or volume does each value represent? A soil sample may represent a
small core, an EC observation may represent a sensor footprint, an NDVI
pixel may cover several square metres, and a terrain derivative may have
been calculated at another resolution.

Combining these predictors can be useful, but support mismatch should be
documented. Resampling all rasters to a common grid does not make their
original measurement supports identical. If the prediction target is
plot-level yield, predictors should be aggregated or extracted in a way
that corresponds to the plot support whenever possible.

The AOA also operates on the supplied predictor values. Therefore, a
change in raster resolution, aggregation, or temporal compositing can
change the predictor-space distances and the resulting AOA.

## 34. Temporal alignment of remotely sensed predictors

A spatial ML model may use variables collected at different dates. NDVI
measured after a stress event can carry information that would not have
been available at an earlier decision date. If the model is intended for
in-season decision support, predictor timing is part of the target
definition.

Before fitting, classify predictors as static, pre-season,
contemporaneous, or post-outcome. A predictor that is legitimate for
retrospective mapping may be leakage for prospective forecasting. The
package cannot identify this temporal leakage from column names, so it
must be addressed in the data protocol and vignette or manuscript
methods.

For multi-season applications, a later package layer may combine the
Geo-ML grammar with the space-time framework. Version 0.8.0 deliberately
keeps the common ML adapter at projected 2D point support so that the
spatial validation and AOA contracts are clear.

## 35. Choosing the spatial validation scale

The apparent performance of a spatial model depends strongly on how far
test observations are separated from training observations. A blocked CV
with very small blocks can resemble interpolation among nearby points,
while large blocks can approximate transfer to new spatial regions.
Neither is universally correct.

Choose block size or buffer radius from the intended prediction problem,
sampling density, and expected spatial dependence. One useful
sensitivity analysis repeats the assessment across several defensible
separation scales. If performance deteriorates rapidly as separation
increases, the model may be effective for local interpolation but weak
for geographic transfer.

This interpretation also informs residual kriging. A hybrid model can
improve local interpolation by capturing residual covariance, yet offer
little benefit for distant transfer when the residual correlation range
is short.

## 36. Prediction-domain construction

A prediction grid for Geo-ML must contain every predictor used by the
fitted model. Before calling
[`gs_predict()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md),
verify coordinate reference system, extent, pixel alignment, units,
factor levels, and missing values. Version 0.8.0 refuses missing
predictor values rather than silently dropping pixels or substituting an
imputation rule.

When a `stars` object is used, each predictor should be an attribute
over a common spatial grid. The output preserves that grid and returns
either the prediction or the requested QRF quantiles. AOA can then be
computed over the same predictor stack, making it possible to report a
prediction map together with a support mask derived from the training
predictor space.

A useful publication figure can show the prediction surface, the AOA
boundary or mask, and selected observed points. This presentation makes
unsupported extrapolation visible instead of hiding it behind a
continuous color surface.

## 37. Residual maps as a model-development tool

Residual maps are diagnostic, not merely decorative. After spatial
cross-validation, map the out-of-fold residuals and look for coherent
geographic patches, directional patterns, or management-zone structure.
A cluster of positive residuals can indicate missing covariates, local
bias, or residual covariance.

If residual patterns correspond to a known process, adding an
interpretable predictor may be preferable to residual kriging. If the
pattern appears as a continuous spatial field with no measured
covariate, residual kriging can be a useful predictive composition. The
decision should be informed by the residual variogram and spatial
validation rather than by map aesthetics.

Out-of-fold residual maps are preferable to training residual maps
because each residual represents a prediction made without fitting that
observation in its fold.

## 38. Communication of a final Geo-ML product

A complete communication package should not consist of one prediction
raster. At minimum, consider reporting: the observed sampling locations;
the prediction map; one or more QRF conditional quantile maps when
distributional prediction is relevant; the AOA or DI map; spatial
validation metrics; a residual map or residual variogram when a hybrid
model is used; and a concise explanation summary.

The narrative should state what each layer means. For example, a high
predicted yield outside the AOA is a model output in a poorly supported
predictor domain, not a high-confidence recommendation. A wide QRF
interval inside the AOA indicates response heterogeneity despite
predictor-space support. A small residual-kriging SE does not account
for random-forest estimation uncertainty.

These distinctions make the final product scientifically stronger
because they separate prediction magnitude, conditional distribution,
residual spatial interpolation, and transferability rather than
compressing them into a single map or score.

### Unified validation interface

A fitted Geo-ML model already stores the spatial out-of-fold predictions
used during fitting. They can be recovered without pretending that
ordinary leave-one-out validation was performed:

``` r

cv_stored <- gs_cv(fit_ml, scheme = "stored")
```

A different spatial design can be evaluated by passing a new
`SpatialCVSpec`. Residual kriging uses an outer spatial validation loop
and refits both the ML component and the cross-fitted residual model
inside each training fold. Its standardized-error diagnostics remain
unavailable because the kriging variance describes the residual
component only and is not the total uncertainty of the hybrid predictor.

## Connection to 0.9.0 automation and provenance

Geo-ML already contains its own spatial hyperparameter tuning through
[`gs_ml_tune()`](https://wep69.github.io/agriGeoStatFlow/reference/geo-ml.md).
The new
[`gs_auto()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
function does not wrap this tuner inside a second generic search,
because doing so without nested validation could reuse the same folds
for tuning and external performance claims. Keep the Geo-ML tuning
contract described here and treat geostatistical automated search as a
separate workflow.

The engine registry records `ranger` and `CAST` as supported R engines
and lists Python packages only as opt-in interoperability targets. A
Python machine-learning or kriging package should not be substituted
because it is installed. Every public adapter requires its own numerical
and resampling gate.

For reproducibility,
[`gs_provenance()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
can fingerprint the fitted Geo-ML object, predictor names, stored
spatial-validation metadata and package versions without returning the
raw training table. Archive this fingerprint with the AOA product and
the actual model object so transferability decisions can be traced
later.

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
