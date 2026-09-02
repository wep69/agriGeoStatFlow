# agriGeoStatFlow 1.0.0 Architecture

## Stable grammar

The public grammar is **Design -\> Data -\> Explore -\> Structure -\>
Fit -\> Validate -\> Predict -\> Uncertainty -\> Compare -\> Diagnose
-\> Communicate -\> Next campaign**. S7 objects are specifications and
products; `sf`/`stars` remain the spatial data models. Engine-native
objects are preserved inside package fit objects.

## Layering

1.  Data/support: sf, stars, CRS, units, 2D/3D/time.
2.  Scientific specification: variogram, neighborhood, sampling,
    covariance, priors, ML, automation.
3.  Engine adapters: R-first; Python optional.
4.  Validation: numerical equivalence, simulation truth,
    dependence-aware resampling, Bayesian calibration.
5.  Products: surfaces, voxels, uncertainty, CV, comparisons, designs.
6.  Communication/reproducibility: tables, plots, reports, provenance
    and bundles.

Communication functions never refit a model.
