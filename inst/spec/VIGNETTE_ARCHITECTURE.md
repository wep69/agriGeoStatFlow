# agriGeoStatFlow: Vignette Architecture and Pedagogical Length Standard

**Canonical model:** the supplied `mixedFlowR: From Experimental Design to Advanced Mixed-Model Workflows` foundations-to-advanced tutorial.

## 1. Central integrative vignette

**File:** `v00-foundations-to-advanced-tutorial.Rmd`

The central vignette defines 100% of the reference length for the release. It must follow the supplied tutorial's pedagogical structure:

1. why the tutorial exists;
2. learning objectives;
3. package map;
4. teaching datasets;
5. start with sampling support, coordinates, CRS and units;
6. ESDA before modeling;
7. variogram foundations;
8. fit the first ordinary-kriging model;
9. diagnose and cross-validate before interpretation;
10. deterministic alternatives;
11. transformations, declustering and detrending;
12. neighborhood choice;
13. model comparison;
14. sampling design and analysis-to-design loop;
15. multivariate, indicator and probability kriging;
16. 3D soil-profile workflows;
17. spatiotemporal geostatistics;
18. simulation and uncertainty;
19. Bayesian model-based geostatistics;
20. geo-machine learning and residual kriging;
21. automated candidate portfolios;
22. optional Python engines;
23. publication outputs and provenance;
24. two integrated agronomic workflows;
25. common mistakes and corresponding functions;
26. compact function-selection guide;
27. minimum reporting checklist;
28. suggested next vignettes;
29. complete exported-function registry;
30. one starter script.

Every analytical section must contain code, interpretation, limitations and an explicit statement of what the result does **not** justify when such a warning is scientifically relevant.

## 2. Length rule

- `v00` = 100% reference length.
- Focused thematic vignettes = 50–60% of the frozen `v00` source word count for the same release.
- `v98-api-example-catalog.Rmd` is a mechanical reference catalog and is exempt from the ratio.
- The ratio is checked automatically by `tools/check_vignette_lengths.R`.
- A focused vignette deepens one topic and must not reproduce the complete foundations tutorial.

## 3. Focused vignettes

| File | Target | Primary responsibility |
|---|---:|---|
| `v01-data-geometry-crs-units.Rmd` | 50–60% | spatial inputs, support, CRS, units, duplicates and 2D geometry |
| `v02-esda-and-spatial-structure.Rmd` | 50–60% | histogram, QQ, Voronoi, trend, semivariance cloud |
| `v03-variography-basic-to-advanced.Rmd` | 50–60% | lag design, robust estimators, nested models and anisotropy |
| `v04-deterministic-and-classical-kriging.Rmd` | 50–60% | IDW, polynomial, RBF, SK/OK/UK/block |
| `v05-transformations-declustering-detrending.Rmd` | 50–60% | preprocessing order and reversibility |
| `v06-validation-comparison-neighborhoods.Rmd` | 50–60% | LOO, withheld validation, neighborhood and comparison |
| `v07-spatial-sampling-design.Rmd` | 50–60% | balanced probability designs, cLHS, annealing and next campaign |
| `v08-multivariate-indicator-probability-dk.Rmd` | 50–60% | cross-variograms, LMC, cokriging, IK, PK and DK |
| `v09-soil-geostatistics-3d.Rmd` | 50–60% | depth harmonization, 3D variography, voxel prediction and NetCDF |
| `v10-spatiotemporal-geostatistics.Rmd` | 50–60% | x-y-t and later x-y-z-t modeling |
| `v11-simulation-bootstrap-uncertainty.Rmd` | 50–60% | conditional simulation, bootstrap and uncertainty |
| `v12-bayesian-model-based-geostatistics.Rmd` | 50–60% | SPDE, HSGP/GP, priors and PPC |
| `v13-geo-machine-learning.Rmd` | 50–60% | QRF, spatial CV, residual kriging and AOA |
| `v14-automation-and-engine-comparison.Rmd` | 50–60% | auditable search, failures, ranking and Pareto screening |
| `v15-python-engines-and-interoperability.Rmd` | 50–60% | explicit optional Python environment and adapters |
| `v16-publication-and-reproducibility.Rmd` | 50–60% | tables, figures, reports, provenance and bundle |
| `v17-state-of-the-art-and-reference-audit.Rmd` | 50–60% | ecosystem positioning and double-checked references |
| `v18-complete-agronomic-workflows.Rmd` | 50–60% | complete soil, irrigation and 3D examples |
| `v98-api-example-catalog.Rmd` | exempt | three explicit vignette-level agronomic examples for every exported function |

## 4. Mandatory style

The pedagogical progression is:

**support/design → exploration → spatial structure → model → diagnostics → uncertainty → interpretation → limitations → output → reproducibility → next campaign**

The documentation must distinguish observed summaries from model estimates, synthetic teaching data from field evidence, calibration designs from probability samples, prediction uncertainty from parameter uncertainty, and workflow automation from empirical Bayesian kriging.

## 5. Build gate

The documentation gate checks:

- all exported functions appear in the API catalog;
- at least three agronomic examples are present for each exported function;
- focused-vignette length ratio is 0.50–0.60, except the catalog;
- all bibliographic records cited in a vignette are present in the verified reference database;
- no provisional markers (`TODO`, `TBD`, placeholder DOI) remain;
- heavy optional-engine outputs are either locally rendered or supplied as frozen auditable objects with generation scripts.
