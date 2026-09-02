# `agriGeoStatFlow`: Formal Implementation Specification 0.1.0 → 1.0.0
**Document type:** implementation specification / API contract  
**Package:** `agriGeoStatFlow`  
**Status:** implementation baseline before source construction  
**Language of package documentation:** English  
**Primary computational strategy:** R-first, optional-engine orchestration, Python explicit opt-in only  
**Core public API size fixed by this specification:** 100 exported functions  
**Vignette reference:** the supplied `mixedFlowR: From Experimental Design to Advanced Mixed-Model Workflows` integrative tutorial.
> This specification freezes names, responsibilities, data contracts, version ownership and validation gates. It does not claim runtime validation until the corresponding source version is built and checked locally with R.
## 1. Purpose and non-negotiable scientific rules

`agriGeoStatFlow` is an agronomy-first orchestration package for spatial sampling, exploratory spatial analysis,
variography, deterministic interpolation, classical kriging, 3D soil geostatistics, spatiotemporal modeling,
simulation, Bayesian model-based geostatistics, geo-machine learning, validation and the design of a subsequent
sampling campaign.

The package follows seven non-negotiable rules:

1. **Sampling support and geometry are declared before modeling.**
2. **CRS, horizontal units, vertical units and the sign convention of depth/elevation are never inferred silently.**
3. **The engine object is preserved unchanged inside the package fit object.**
4. **A common diagnostic contract does not imply that statistically different models are numerically equivalent.**
5. **Automation returns the complete candidate portfolio, failures and diagnostics; it does not create a black box.**
6. **Probability-sampling designs and calibration-oriented designs are different inferential objects.**
7. **No release is called scientifically validated until direct-engine numerical equivalence, simulation truth or
   calibration tests appropriate to that method have passed.**
## 2. Pedagogical documentation standard inherited from the supplied vignette

The supplied integrative vignette is the **canonical length and pedagogical reference**, not merely a formatting example.
Its key traits are retained: a short rationale, learning objectives, one package map, teaching datasets, progressive
basic-to-advanced sections, executable code, interpretation immediately after analysis calls, explicit statements about
what must not be inferred, integrated workflows, common mistakes, a compact function-selection guide, a reporting
checklist, a full API registry and one starter script.

### Length rule

- `v00-foundations-to-advanced-tutorial.Rmd` is the canonical **100% integrative vignette**.
- Every focused vignette must target **50–60% of the word count of v00**.
- The denominator is the Markdown prose + code-comment word count of the frozen v00 source used for that release.
- A build helper `tools/check_vignette_lengths.R` will calculate the ratio and fail the documentation gate below 0.50 or
  above 0.60, unless the file is explicitly classified as a short reference appendix.
- The focused vignettes deepen their own topic and do not duplicate the full foundations material.

### Mandatory teaching pattern for every analytical vignette

**scientific question → support/design check → method specification → fit → diagnostics → uncertainty → interpretation →
what not to infer → publication output → reproducibility record.**
## 3. Version roadmap and frozen scope
| Version | Theme | Exported functions introduced | Exit gate |
|---|---|---:|---|
| **0.1.0** | Foundations + ESDA + Variography | 25 | gstat 2D equivalence + ESDA/statistic contract + package skeleton passes static checks |
| **0.2.0** | Pre-processing + Deterministic + Classical Validation | 13 | transformation round-trips + deterministic-engine equivalence + subset validation |
| **0.3.0** | Sampling Design + Multivariate + Advanced Kriging | 13 | sampling reproducibility + LMC admissibility + advanced-kriging numerical gate |
| **0.4.0** | 3D Soil Geostatistics + Voxel Products | 10 | 3D gstat equivalence + z/unit round-trip + voxel/NetCDF integrity |
| **0.5.0** | Spatiotemporal Geostatistics | 6 | gstat ST examples reproduced + covariance/anisotropy unit tests |
| **0.6.0** | Spatial Resampling + Simulation + Uncertainty | 7 | simulation truth + bootstrap coverage scenarios + spatial-CV leakage tests |
| **0.7.0** | Bayesian Model-Based Geostatistics | 8 | Bayesian simulation calibration + convergence/PPC contract |
| **0.8.0** | Geo-Machine Learning + Residual Kriging | 6 | spatial resampling ML benchmark + AOA and residual-kriging tests |
| **0.9.0** | Automation + Engine Registry + Python Bridge | 7 | automation auditability + Python lazy-load/round-trip adapter tests |
| **1.0.0** | Consolidated Scientific Release + Communication | 5 | API freeze, all vignettes, cross-version checks, source tarball and cryptographic manifest |

## 4. Package-wide object model
| S7 class | Scientific responsibility | Principal constructors/producers |
|---|---|---|
| `GeometrySpec` | geometry mode, coordinate roles, units, z convention | `geom_2d(), geom_3d(), depth_function()` |
| `VariogramSpec` | canonical covariance/variogram family, parameters, anisotropy | `vgm_spec()` |
| `NeighborhoodSpec` | search geometry and neighbor constraints | `nb()` |
| `TransformSpec` | forward/inverse transformation and metadata | `transform_spec()` |
| `DeclusterSpec` | cell declustering geometry | `decluster()` |
| `MeasurementErrorSpec` | measurement-error contribution | `meas_error()` |
| `GeoStatSpec` | complete model specification | `gs_spec()` |
| `GeoStatESDA` | linked/static exploratory components | `gs_esda()` |
| `GeoStatTrend` | trend-analysis fit and projections | `gs_trend()` |
| `GeoStatVariogram` | empirical variogram/cross-variogram | `gs_variogram(), gs_cross_variogram()` |
| `GeoStatVariogramFit` | fitted canonical variogram + raw backend fit | `gs_fit_variogram()` |
| `GeoStatFit` | generic fitted model + raw engine object + provenance | `gs_fit(), gs_interpolate(), advanced fit verbs` |
| `GeoStatSurface` | 2D stars prediction product + surface type | `gs_predict()` |
| `GeoStatCV` | fold predictions + metrics + availability reasons | `gs_cv(), gs_validate()` |
| `GeoStatCompare` | comparable model/metric portfolio | `gs_compare(), gs_rank_models()` |
| `GeoStatDiagnostics` | diagnostic findings + plots/tables | `gs_diagnostics() and diagnostic helpers` |
| `GeoStatPartition` | train/test or compact spatial partitions | `gs_subset(), gs_partition()` |
| `SamplingSpec` | sampling design declaration + inferential mode | `sampling_spec()` |
| `GeoStatDesign` | sf sites + inclusion probabilities + provenance | `gs_sample(), gs_next_campaign()` |
| `GeoStatLMC` | linear model of coregionalization | `gs_lmc()` |
| `Direction3DSpec` | azimuth/dip/tolerance set | `dirs_3d()` |
| `Anisotropy3DSpec` | 3D orientation/ratios and roll safety state | `aniso_3d()` |
| `GeoStatVoxel` | stars x-y-z product + z-axis record | `gs_predict() over voxel grid` |
| `STSpec` | time axis and space-time geometry | `st_spec()` |
| `STCovSpec` | space-time covariance family | `st_cov()` |
| `SpatialCVSpec` | spatial/space-time resampling design | `spcv_*()` |
| `GeoStatSimulation` | simulation ensemble + seed/provenance | `gs_simulate(), predictive draws` |
| `GeoStatBootstrap` | bootstrap replicates/summaries | `gs_bootstrap()` |
| `GeoStatUncertainty` | typed uncertainty summary | `gs_uncertainty()` |
| `PriorSpec` | engine-neutral prior intent | `prior_spec()` |
| `MeshSpec` | SPDE mesh proposal and settings | `mesh_auto()` |
| `MLSpec` | machine-learning learner declaration | `ml_ranger()` |
| `GeoStatExplain` | interpretability output + spatial cautions | `gs_explain()` |
| `AutoSearchSpec` | candidate search space | `auto_search()` |
| `GeoStatAuto` | candidate fits + failures + CV portfolio | `gs_auto()` |

### Boundary classes

Public **data** remain standard ecosystem classes: `sf`, `stars`, `data.frame`/`tibble`, and, only through optional
converters, `terra` objects. `agriGeoStatFlow` classes represent specifications, fits, diagnostics and products.
`GeoStatSurface` and `GeoStatVoxel` are product wrappers whose authoritative numeric payload is a `stars` object; they
must not implement a competing raster data model.

### S7 package hooks

The implementation must use the contemporary S7 package pattern: exported class constructors, validators for
cross-property constraints, `S7_on_load()` inside `.onLoad()`, and `S7_on_build()` at top level of `zzz.R`.
S3 generics such as `predict()`, `summary()`, `print()` and `autoplot()` are registered without coercing engine objects.
## 5. Global error and warning taxonomy

All user-facing failures are structured with `rlang::abort()` and inherit from `agrigeostat_error`.

| Class | Meaning |
|---|---|
| `agrigeostat_error_data` | malformed response, coordinates, duplicates, missingness or support |
| `agrigeostat_error_crs` | absent/inappropriate CRS or failed transform |
| `agrigeostat_error_geometry` | incompatible 2D/3D/depth/time geometry |
| `agrigeostat_error_spec` | invalid combination of specification components |
| `agrigeostat_error_variogram` | empirical/model variogram failure |
| `agrigeostat_error_engine` | engine unavailable or capability mismatch |
| `agrigeostat_error_fit` | model fit failed |
| `agrigeostat_error_prediction` | prediction support/type failure |
| `agrigeostat_error_cv` | invalid validation scheme or fold |
| `agrigeostat_error_design` | sampling-design failure |
| `agrigeostat_error_3d` | z-axis/unit/voxel problem |
| `agrigeostat_error_st` | time/space-time covariance problem |
| `agrigeostat_error_simulation` | simulation/bootstrap problem |
| `agrigeostat_error_bayes` | Bayesian backend/prior/convergence problem |
| `agrigeostat_error_ml` | learner/resampling/predictor problem |
| `agrigeostat_error_python` | explicit Python environment/adapter problem |
| `agrigeostat_error_output` | reporting/export problem |
| `agrigeostat_error_numerical` | failed numerical admissibility/convergence check |

Warnings use parallel `agrigeostat_warning_*` classes. No warning is swallowed solely to keep an example quiet.
## 6. Package-level dependency policy

### Imports at the 1.0.0 target

`S7`, `sf`, `stars`, `units`, `gstat`, `rlang`, `vctrs`, `tibble`, `ggplot2`, `stats`, `utils`, `methods`,
`Matrix`, `digest`, `jsonlite`, `tools`.

### Suggests by capability

- ESDA/visual linking: `deldir`, `crosstalk`, `plotly`.
- Raster interoperability: `terra`.
- Deterministic splines: `fields`.
- Sampling: `BalancedSampling`, `spbal`, `Spbsampling`, `clhs`, `spsann`.
- Soil profiles/NetCDF: `aqp`, `ncdf4`.
- Spatial resampling: `sperrorest`, `CAST`.
- Bayesian: `INLA`, `sdmTMB`, `brms`, `posterior`, `loo`, `spBayes`, `spTimer`.
- Geo-ML: `ranger`, `mlr3`, `DALEX`, `ingredients`.
- Python: `reticulate`.
- Reporting: `flextable`, `rmarkdown`, `quarto`, `sessioninfo`.

`INLA` requires an `Additional_repositories` policy in `DESCRIPTION`. Optional Python libraries are never declared as
R dependencies; their exact versions are frozen in `inst/python/requirements-agrigeostatflow.txt`.
## 7. Frozen teaching datasets and fixtures

All teaching datasets are synthetic or derived from explicitly redistributable sources. Synthetic fixtures are labeled
as such in every help page and vignette. A single master seed `260901` is used to generate frozen teaching data; individual
simulation studies use their own recorded seeds.

| Dataset | Purpose |
|---|---|
| `agri_soil_grid` | 2D pH, P, K, organic matter and texture mapping |
| `agri_yield_field` | yield-monitor points, trend and anisotropy |
| `agri_salinity_points` | EC mapping, thresholds and declustering |
| `agri_sampling_covariates` | DEM/slope/NDVI/TWI sampling design |
| `agri_soil_profiles` | horizon data for depth standardization |
| `agri_3d_carbon` | standardized x-y-z SOC fixture |
| `agri_irrigation_st` | soil moisture/EC x-y-t monitoring |
| `agri_pest_points` | spatial counts/continuous density teaching data |
| `agri_mbg_binary` | non-Gaussian Bayesian prevalence example |
| `agri_remote_covariates` | geo-ML predictors and AOA |

Numerical tests also use minimal deterministic fixtures independent of teaching datasets so that documentation changes do
not invalidate mathematical contracts.
## 8. Complete exported-function registry
| # | Version | Module | Function | Primary source file |
|---:|---|---|---|---|
| 1 | 0.1.0 | Infrastructure | `gs_capabilities()` | `R/capabilities.R` |
| 2 | 0.1.0 | Infrastructure | `gs_blocks()` | `R/registry.R` |
| 3 | 0.1.0 | Data & geometry | `gs_data()` | `R/data.R` |
| 4 | 0.1.0 | Data & geometry | `gs_validate_data()` | `R/data-validation.R` |
| 5 | 0.1.0 | Data & geometry | `gs_crs_check()` | `R/crs.R` |
| 6 | 0.1.0 | Data & geometry | `geom_2d()` | `R/geometry.R` |
| 7 | 0.1.0 | Specification | `gs_spec()` | `R/spec.R` |
| 8 | 0.1.0 | Variography | `vgm_spec()` | `R/variogram-spec.R` |
| 9 | 0.1.0 | Neighborhood | `nb()` | `R/neighborhood.R` |
| 10 | 0.1.0 | Variography | `aniso()` | `R/anisotropy.R` |
| 11 | 0.1.0 | ESDA | `gs_esda()` | `R/esda.R` |
| 12 | 0.1.0 | ESDA | `gs_hist()` | `R/esda-hist.R` |
| 13 | 0.1.0 | ESDA | `gs_qq()` | `R/esda-qq.R` |
| 14 | 0.1.0 | ESDA | `gs_voronoi()` | `R/esda-voronoi.R` |
| 15 | 0.1.0 | ESDA | `gs_trend()` | `R/esda-trend.R` |
| 16 | 0.1.0 | ESDA | `gs_vario_cloud()` | `R/esda-vario-cloud.R` |
| 17 | 0.1.0 | Variography | `gs_variogram()` | `R/variogram.R` |
| 18 | 0.1.0 | Variography | `gs_fit_variogram()` | `R/variogram-fit.R` |
| 19 | 0.1.0 | Core fitting | `gs_fit()` | `R/fit.R` |
| 20 | 0.1.0 | Prediction | `gs_predict()` | `R/predict.R` |
| 21 | 0.1.0 | Core fitting | `gs_interpolate()` | `R/interpolate.R` |
| 22 | 0.1.0 | Validation | `gs_cv()` | `R/cv.R` |
| 23 | 0.1.0 | Validation | `gs_compare()` | `R/compare.R` |
| 24 | 0.1.0 | Diagnostics | `gs_diagnostics()` | `R/diagnostics.R` |
| 25 | 0.1.0 | Prediction | `gs_prediction_grid()` | `R/grid.R` |
| 26 | 0.2.0 | Pre-processing | `transform_spec()` | `R/transform-spec.R` |
| 27 | 0.2.0 | Pre-processing | `nst_options()` | `R/nst.R` |
| 28 | 0.2.0 | Pre-processing | `gs_transform()` | `R/transform.R` |
| 29 | 0.2.0 | Pre-processing | `decluster()` | `R/decluster.R` |
| 30 | 0.2.0 | Pre-processing | `gs_decluster()` | `R/decluster.R` |
| 31 | 0.2.0 | Pre-processing | `gs_detrend()` | `R/detrend.R` |
| 32 | 0.2.0 | Variography | `meas_error()` | `R/measurement-error.R` |
| 33 | 0.2.0 | Deterministic interpolation | `gs_idw()` | `R/idw.R` |
| 34 | 0.2.0 | Deterministic interpolation | `gs_polynomial()` | `R/polynomial.R` |
| 35 | 0.2.0 | Deterministic interpolation | `gs_rbf()` | `R/rbf.R` |
| 36 | 0.2.0 | Validation | `gs_validate()` | `R/validate.R` |
| 37 | 0.2.0 | Validation | `gs_subset()` | `R/subset.R` |
| 38 | 0.2.0 | Infrastructure | `gs_engine_fit()` | `R/engine-extract.R` |
| 39 | 0.3.0 | Sampling design | `sampling_spec()` | `R/sampling-spec.R` |
| 40 | 0.3.0 | Sampling design | `gs_inclusion_probs()` | `R/inclusion-probs.R` |
| 41 | 0.3.0 | Sampling design | `gs_sample()` | `R/sampling.R` |
| 42 | 0.3.0 | Sampling design | `gs_balance()` | `R/sampling-diagnostics.R` |
| 43 | 0.3.0 | Sampling design | `gs_partition()` | `R/partition.R` |
| 44 | 0.3.0 | Sampling design | `gs_next_campaign()` | `R/next-campaign.R` |
| 45 | 0.3.0 | Multivariate geostatistics | `gs_cross_variogram()` | `R/cross-variogram.R` |
| 46 | 0.3.0 | Multivariate geostatistics | `gs_lmc()` | `R/lmc.R` |
| 47 | 0.3.0 | Multivariate geostatistics | `gs_interpolate_multi()` | `R/cokriging.R` |
| 48 | 0.3.0 | Kriging family | `gs_indicator()` | `R/indicator.R` |
| 49 | 0.3.0 | Kriging family | `gs_probability()` | `R/probability-kriging.R` |
| 50 | 0.3.0 | Kriging family | `gs_disjunctive()` | `R/disjunctive.R` |
| 51 | 0.3.0 | Kriging family | `gs_check_bivariate()` | `R/disjunctive-diagnostics.R` |
| 52 | 0.4.0 | 3D geostatistics | `geom_3d()` | `R/geometry-3d.R` |
| 53 | 0.4.0 | 3D geostatistics | `dirs_3d()` | `R/directions-3d.R` |
| 54 | 0.4.0 | 3D geostatistics | `aniso_3d()` | `R/anisotropy-3d.R` |
| 55 | 0.4.0 | 3D geostatistics | `depth_function()` | `R/depth-function.R` |
| 56 | 0.4.0 | 3D geostatistics | `gs_depth_standardise()` | `R/depth-standardise.R` |
| 57 | 0.4.0 | 3D geostatistics | `gs_validate_3d()` | `R/validate-3d.R` |
| 58 | 0.4.0 | 3D geostatistics | `gs_voxel_grid()` | `R/voxel-grid.R` |
| 59 | 0.4.0 | 3D geostatistics | `gs_slice()` | `R/voxel-slice.R` |
| 60 | 0.4.0 | 3D geostatistics | `gs_section()` | `R/voxel-section.R` |
| 61 | 0.4.0 | 3D geostatistics | `gs_write_ncdf()` | `R/netcdf.R` |
| 62 | 0.5.0 | Spatiotemporal | `st_spec()` | `R/st-spec.R` |
| 63 | 0.5.0 | Spatiotemporal | `st_cov()` | `R/st-covariance.R` |
| 64 | 0.5.0 | Spatiotemporal | `gs_variogram_st()` | `R/variogram-st.R` |
| 65 | 0.5.0 | Spatiotemporal | `gs_fit_st()` | `R/fit-st.R` |
| 66 | 0.5.0 | Spatiotemporal | `gs_predict_st()` | `R/predict-st.R` |
| 67 | 0.5.0 | Spatiotemporal | `gs_temporal_grid()` | `R/temporal-grid.R` |
| 68 | 0.6.0 | Spatial resampling | `spcv_blocks()` | `R/spcv.R` |
| 69 | 0.6.0 | Spatial resampling | `spcv_kmeans()` | `R/spcv.R` |
| 70 | 0.6.0 | Spatial resampling | `spcv_buffer()` | `R/spcv.R` |
| 71 | 0.6.0 | Spatial resampling | `spcv_ltlo()` | `R/spcv.R` |
| 72 | 0.6.0 | Simulation & uncertainty | `gs_simulate()` | `R/simulate.R` |
| 73 | 0.6.0 | Simulation & uncertainty | `gs_bootstrap()` | `R/bootstrap.R` |
| 74 | 0.6.0 | Simulation & uncertainty | `gs_uncertainty()` | `R/uncertainty.R` |
| 75 | 0.7.0 | Bayesian | `prior_spec()` | `R/prior-spec.R` |
| 76 | 0.7.0 | Bayesian | `mesh_auto()` | `R/mesh.R` |
| 77 | 0.7.0 | Bayesian | `gs_bayes()` | `R/bayes.R` |
| 78 | 0.7.0 | Bayesian | `gs_prior_predictive()` | `R/bayes-prior-predictive.R` |
| 79 | 0.7.0 | Bayesian | `gs_posterior_predict()` | `R/bayes-predict.R` |
| 80 | 0.7.0 | Bayesian | `gs_pp_check()` | `R/bayes-diagnostics.R` |
| 81 | 0.7.0 | Bayesian | `gs_loo()` | `R/bayes-compare.R` |
| 82 | 0.7.0 | Bayesian | `gs_bayes_diagnostics()` | `R/bayes-diagnostics.R` |
| 83 | 0.8.0 | Geo-ML | `ml_ranger()` | `R/ml-spec.R` |
| 84 | 0.8.0 | Geo-ML | `gs_ml()` | `R/ml.R` |
| 85 | 0.8.0 | Geo-ML | `gs_ml_tune()` | `R/ml-tune.R` |
| 86 | 0.8.0 | Geo-ML | `gs_residual_kriging()` | `R/residual-kriging.R` |
| 87 | 0.8.0 | Geo-ML | `gs_aoa()` | `R/aoa.R` |
| 88 | 0.8.0 | Geo-ML | `gs_explain()` | `R/explain.R` |
| 89 | 0.9.0 | Automation | `auto_search()` | `R/auto-spec.R` |
| 90 | 0.9.0 | Automation | `gs_auto()` | `R/auto.R` |
| 91 | 0.9.0 | Automation | `gs_rank_models()` | `R/rank-models.R` |
| 92 | 0.9.0 | Engines | `geostat_engines()` | `R/engines.R` |
| 93 | 0.9.0 | Python bridge | `gs_py_status()` | `R/python.R` |
| 94 | 0.9.0 | Python bridge | `gs_py_install()` | `R/python.R` |
| 95 | 0.9.0 | Provenance | `gs_provenance()` | `R/provenance.R` |
| 96 | 1.0.0 | Communication | `gs_table()` | `R/table.R` |
| 97 | 1.0.0 | Communication | `gs_plot()` | `R/plot.R` |
| 98 | 1.0.0 | Communication | `gs_report()` | `R/report.R` |
| 99 | 1.0.0 | Reproducibility | `gs_reproducibility_bundle()` | `R/reproducibility.R` |
| 100 | 1.0.0 | Teaching | `gs_tour()` | `R/tour.R` |

# 9. Formal per-function implementation contracts
> Each record below contains the required signature, input classes, return contract, algorithm/backend, validations, errors, three agronomic examples, unit tests, numerical tests, source file, dependencies and introduction version.

## 1. `gs_capabilities()`: 0.1.0
**Module:** Infrastructure  
**Purpose:** Report available package modules, R engines, optional engines and Python readiness.  
**Signature:**
```r
gs_capabilities(module = NULL, engine = NULL, installed_only = FALSE)
```
**Accepted input classes.** No spatial class requirement unless a filter object is supplied.  
**Return.** `list/tibble`.  
**Algorithm / backend.** Read the immutable internal registry assembled at build time; never probe optional engines by attaching packages.  
**Validations.** Validate requested module/engine/version names against controlled vocabularies.  
**Errors / recovery.** `agrigeostat_error_registry`: unknown module/engine; recovery hint lists valid values.  
**Three agronomic examples.**
1. Check which engines are available before a soil-fertility mapping class.
2. List blocks used in a precision-agriculture teaching lab.
3. Filter functions introduced for a local Windows validation run.

**Unit tests.** Snapshot registry columns, stable ordering, filtering and no package attachment side effects.  
**Numerical tests.** N/A: deterministic registry contract; assert counts, versions and boolean flags exactly.  
**Source file.** `R/capabilities.R`  
**Imports.** S7, rlang, tibble, utils  
**Suggests / optional backend.** none  
**Introduced:** `0.1.0`.  

## 2. `gs_blocks()`: 0.1.0
**Module:** Infrastructure  
**Purpose:** Return the public learning/API block registry.  
**Signature:**
```r
gs_blocks(pattern = NULL, version = NULL)
```
**Accepted input classes.** No spatial class requirement unless a filter object is supplied.  
**Return.** `tibble`.  
**Algorithm / backend.** Read the immutable internal registry assembled at build time; never probe optional engines by attaching packages.  
**Validations.** Validate requested module/engine/version names against controlled vocabularies.  
**Errors / recovery.** `agrigeostat_error_registry`: unknown module/engine; recovery hint lists valid values.  
**Three agronomic examples.**
1. Check which engines are available before a soil-fertility mapping class.
2. List blocks used in a precision-agriculture teaching lab.
3. Filter functions introduced for a local Windows validation run.

**Unit tests.** Snapshot registry columns, stable ordering, filtering and no package attachment side effects.  
**Numerical tests.** N/A: deterministic registry contract; assert counts, versions and boolean flags exactly.  
**Source file.** `R/registry.R`  
**Imports.** S7, rlang, tibble, utils  
**Suggests / optional backend.** none  
**Introduced:** `0.1.0`.  

## 3. `gs_data()`: 0.1.0
**Module:** Data & geometry  
**Purpose:** Normalize supported spatial inputs without inventing a new public data container.  
**Signature:**
```r
gs_data(data, response = NULL, coords = NULL, crs = NULL, geometry = NULL, drop_na = FALSE)
```
**Accepted input classes.** `data.frame`/`tibble`, `sf`, `stars`; optional `terra::SpatVector`/`SpatRaster` only when terra is installed.  
**Return.** `sf/stars/tibble`.  
**Algorithm / backend.** Normalize boundary inputs to sf/stars while preserving original attributes, CRS, units and support metadata; GeometrySpec controls coordinate semantics.  
**Validations.** Finite coordinates, unique geometry where required, valid response type, CRS presence, units consistency, missingness and duplicate-location policy.  
**Errors / recovery.** `agrigeostat_error_data`, `agrigeostat_error_crs`, `agrigeostat_error_geometry` with offending rows/fields and corrective hints.  
**Three agronomic examples.**
1. Soil pH samples from a fertilization field.
2. Yield-monitor points from a combine harvester.
3. Soil-moisture sensor locations in an irrigated field.

**Unit tests.** Round-trip sf/stars attributes; missing/duplicate coordinate branches; CRS warning/error/transform policies.  
**Numerical tests.** Coordinate and unit round-trips exact to 1e-12 in projected coordinates; transformations checked against sf::st_transform reference.  
**Source file.** `R/data.R`  
**Imports.** sf, stars, units, S7, rlang, vctrs, tibble  
**Suggests / optional backend.** terra  
**Introduced:** `0.1.0`.  

## 4. `gs_validate_data()`: 0.1.0
**Module:** Data & geometry  
**Purpose:** Run structural, coordinate, response, duplicate-site and missingness checks.  
**Signature:**
```r
gs_validate_data(data, response = NULL, geometry = NULL, strict = TRUE)
```
**Accepted input classes.** `data.frame`/`tibble`, `sf`, `stars`; optional `terra::SpatVector`/`SpatRaster` only when terra is installed.  
**Return.** `GeoStatDiagnostics`.  
**Algorithm / backend.** Normalize boundary inputs to sf/stars while preserving original attributes, CRS, units and support metadata; GeometrySpec controls coordinate semantics.  
**Validations.** Finite coordinates, unique geometry where required, valid response type, CRS presence, units consistency, missingness and duplicate-location policy.  
**Errors / recovery.** `agrigeostat_error_data`, `agrigeostat_error_crs`, `agrigeostat_error_geometry` with offending rows/fields and corrective hints.  
**Three agronomic examples.**
1. Soil pH samples from a fertilization field.
2. Yield-monitor points from a combine harvester.
3. Soil-moisture sensor locations in an irrigated field.

**Unit tests.** Round-trip sf/stars attributes; missing/duplicate coordinate branches; CRS warning/error/transform policies.  
**Numerical tests.** Coordinate and unit round-trips exact to 1e-12 in projected coordinates; transformations checked against sf::st_transform reference.  
**Source file.** `R/data-validation.R`  
**Imports.** sf, stars, units, S7, rlang, vctrs, tibble  
**Suggests / optional backend.** terra  
**Introduced:** `0.1.0`.  

## 5. `gs_crs_check()`: 0.1.0
**Module:** Data & geometry  
**Purpose:** Validate CRS suitability for distance-based geostatistics.  
**Signature:**
```r
gs_crs_check(data, target_crs = NULL, require_projected = TRUE, action = c("error","warn","transform"))
```
**Accepted input classes.** `data.frame`/`tibble`, `sf`, `stars`; optional `terra::SpatVector`/`SpatRaster` only when terra is installed.  
**Return.** `sf/stars or diagnostics`.  
**Algorithm / backend.** Normalize boundary inputs to sf/stars while preserving original attributes, CRS, units and support metadata; GeometrySpec controls coordinate semantics.  
**Validations.** Finite coordinates, unique geometry where required, valid response type, CRS presence, units consistency, missingness and duplicate-location policy.  
**Errors / recovery.** `agrigeostat_error_data`, `agrigeostat_error_crs`, `agrigeostat_error_geometry` with offending rows/fields and corrective hints.  
**Three agronomic examples.**
1. Soil pH samples from a fertilization field.
2. Yield-monitor points from a combine harvester.
3. Soil-moisture sensor locations in an irrigated field.

**Unit tests.** Round-trip sf/stars attributes; missing/duplicate coordinate branches; CRS warning/error/transform policies.  
**Numerical tests.** Coordinate and unit round-trips exact to 1e-12 in projected coordinates; transformations checked against sf::st_transform reference.  
**Source file.** `R/crs.R`  
**Imports.** sf, stars, units, S7, rlang, vctrs, tibble  
**Suggests / optional backend.** terra  
**Introduced:** `0.1.0`.  

## 6. `geom_2d()`: 0.1.0
**Module:** Data & geometry  
**Purpose:** Declare the two-dimensional geometry contract.  
**Signature:**
```r
geom_2d(x = NULL, y = NULL, units = NULL)
```
**Accepted input classes.** `data.frame`/`tibble`, `sf`, `stars`; optional `terra::SpatVector`/`SpatRaster` only when terra is installed.  
**Return.** `GeometrySpec`.  
**Algorithm / backend.** Normalize boundary inputs to sf/stars while preserving original attributes, CRS, units and support metadata; GeometrySpec controls coordinate semantics.  
**Validations.** Finite coordinates, unique geometry where required, valid response type, CRS presence, units consistency, missingness and duplicate-location policy.  
**Errors / recovery.** `agrigeostat_error_data`, `agrigeostat_error_crs`, `agrigeostat_error_geometry` with offending rows/fields and corrective hints.  
**Three agronomic examples.**
1. Soil pH samples from a fertilization field.
2. Yield-monitor points from a combine harvester.
3. Soil-moisture sensor locations in an irrigated field.

**Unit tests.** Round-trip sf/stars attributes; missing/duplicate coordinate branches; CRS warning/error/transform policies.  
**Numerical tests.** Coordinate and unit round-trips exact to 1e-12 in projected coordinates; transformations checked against sf::st_transform reference.  
**Source file.** `R/geometry.R`  
**Imports.** sf, stars, units, S7, rlang, vctrs, tibble  
**Suggests / optional backend.** terra  
**Introduced:** `0.1.0`.  

## 7. `gs_spec()`: 0.1.0
**Module:** Specification  
**Purpose:** Create an immutable geostatistical model specification.  
**Signature:**
```r
gs_spec(data, response, covariates = NULL, geometry = geom_2d(), variogram = NULL, neighborhood = NULL, transform = NULL, engine = "gstat", ...)
```
**Accepted input classes.** Validated spatial data plus S7 component specs.  
**Return.** `GeoStatSpec`.  
**Algorithm / backend.** Construct validated immutable S7 specifications; no engine fit occurs during construction.  
**Validations.** Response/covariate existence; compatibility of geometry, variogram, transformation, neighborhood and engine capability.  
**Errors / recovery.** `agrigeostat_error_spec`: incompatible or incomplete specification; message identifies the conflicting properties.  
**Three agronomic examples.**
1. Specify ordinary kriging for soil phosphorus.
2. Specify universal kriging with terrain covariates for yield.
3. Specify a reusable geostatistical recipe for salinity monitoring.

**Unit tests.** Constructor validators, immutability-by-convention, serialization and controlled-vocabulary tests.  
**Numerical tests.** N/A except numeric property bounds; assert positive ranges, nonnegative sills and valid ratios exactly.  
**Source file.** `R/spec.R`  
**Imports.** S7, rlang, vctrs  
**Suggests / optional backend.** none  
**Introduced:** `0.1.0`.  

## 8. `vgm_spec()`: 0.1.0
**Module:** Variography  
**Purpose:** Declare canonical variogram model components independent of engine parameterization.  
**Signature:**
```r
vgm_spec(models = "Sph", nugget = NULL, psill = NULL, range = NULL, kappa = NULL, anisotropy = NULL, fit = TRUE)
```
**Accepted input classes.** Point `sf`/validated data, `GeometrySpec`, `VariogramSpec`, empirical variogram objects.  
**Return.** `VariogramSpec`.  
**Algorithm / backend.** Use gstat as canonical numerical backend for empirical and fitted variograms; translate to/from canonical nugget/partial-sill/range representation.  
**Validations.** Projected metric coordinates by default; positive lag width/ranges; valid model families; anisotropy ratios in (0,1] for 2D canonical form.  
**Errors / recovery.** `agrigeostat_error_variogram` or `agrigeostat_error_numerical`; messages retain engine convergence/fitting details.  
**Three agronomic examples.**
1. Directional variogram of soil organic matter.
2. Nested variogram for within-field phosphorus at two spatial scales.
3. Robust variogram for yield data containing local spikes.

**Unit tests.** Model registry, parameter translation, directional arguments, nested-model bookkeeping and print/tidy contracts.  
**Numerical tests.** Empirical semivariances vs direct gstat at 1e-10; fitted gstat predictions/parameters typically 1e-6 due optimizer; simple fixed starts 1e-8.  
**Source file.** `R/variogram-spec.R`  
**Imports.** gstat, sf, S7, stats, tibble, rlang  
**Suggests / optional backend.** none  
**Introduced:** `0.1.0`.  

## 9. `nb()`: 0.1.0
**Module:** Neighborhood  
**Purpose:** Declare the local search neighborhood.  
**Signature:**
```r
nb(shape = c("circle","ellipse"), radius = Inf, min_n = 1L, max_n = Inf, sectors = 1L, major = NULL, minor = NULL, angle = 0)
```
**Accepted input classes.** Numeric search geometry and neighbor limits.  
**Return.** `NeighborhoodSpec`.  
**Algorithm / backend.** Canonical neighborhood specification translated by each engine adapter.  
**Validations.** Positive radii/axes; integer min/max neighbors; sectors in supported set; min_n <= max_n.  
**Errors / recovery.** `agrigeostat_error_neighborhood` with invalid parameter and admissible range.  
**Three agronomic examples.**
1. Local kriging for soil K with 24 neighbors.
2. Elliptical anisotropic search for yield maps.
3. Sectorized search for salinity along irrigation rows.

**Unit tests.** Property validation and engine translation snapshots.  
**Numerical tests.** Reference neighbor sets on frozen coordinates must match direct gstat selection for supported cases.  
**Source file.** `R/neighborhood.R`  
**Imports.** S7, rlang  
**Suggests / optional backend.** none  
**Introduced:** `0.1.0`.  

## 10. `aniso()`: 0.1.0
**Module:** Variography  
**Purpose:** Declare 2D geometric anisotropy in canonical form.  
**Signature:**
```r
aniso(rotation = 0, range_ratio = 1)
```
**Accepted input classes.** Point `sf`/validated data, `GeometrySpec`, `VariogramSpec`, empirical variogram objects.  
**Return.** `AnisotropySpec`.  
**Algorithm / backend.** Use gstat as canonical numerical backend for empirical and fitted variograms; translate to/from canonical nugget/partial-sill/range representation.  
**Validations.** Projected metric coordinates by default; positive lag width/ranges; valid model families; anisotropy ratios in (0,1] for 2D canonical form.  
**Errors / recovery.** `agrigeostat_error_variogram` or `agrigeostat_error_numerical`; messages retain engine convergence/fitting details.  
**Three agronomic examples.**
1. Directional variogram of soil organic matter.
2. Nested variogram for within-field phosphorus at two spatial scales.
3. Robust variogram for yield data containing local spikes.

**Unit tests.** Model registry, parameter translation, directional arguments, nested-model bookkeeping and print/tidy contracts.  
**Numerical tests.** Empirical semivariances vs direct gstat at 1e-10; fitted gstat predictions/parameters typically 1e-6 due optimizer; simple fixed starts 1e-8.  
**Source file.** `R/anisotropy.R`  
**Imports.** gstat, sf, S7, stats, tibble, rlang  
**Suggests / optional backend.** none  
**Introduced:** `0.1.0`.  

## 11. `gs_esda()`: 0.1.0
**Module:** ESDA  
**Purpose:** Assemble the principal ESDA views under one workflow.  
**Signature:**
```r
gs_esda(data, response, views = c("hist","qq","voronoi","cloud"), linked = FALSE, ...)
```
**Accepted input classes.** Point-referenced `sf` or convertible data with numeric response.  
**Return.** `GeoStatESDA`.  
**Algorithm / backend.** Compute descriptive/linked exploratory objects without modifying the analysis data; optional linking uses crosstalk/plotly only when requested.  
**Validations.** Numeric response; sufficient non-missing observations; Voronoi requires non-coincident point coordinates.  
**Errors / recovery.** `agrigeostat_error_esda`: insufficient support, duplicate sites or unavailable optional interactive backend.  
**Three agronomic examples.**
1. Explore skewed available-P measurements.
2. Identify local high-EC clusters before salinity mapping.
3. Inspect a directional semivariance cloud for yield-monitor data.

**Unit tests.** Returned ggplot/data components, statistic definitions, duplicate handling and optional-backend graceful degradation.  
**Numerical tests.** Means/quantiles/SD/IQR compared with base R to 1e-12; pairwise semivariances compared with direct formulas to 1e-12.  
**Source file.** `R/esda.R`  
**Imports.** sf, ggplot2, stats, tibble, rlang  
**Suggests / optional backend.** deldir, crosstalk, plotly  
**Introduced:** `0.1.0`.  

## 12. `gs_hist()`: 0.1.0
**Module:** ESDA  
**Purpose:** Histogram plus descriptive spatial-data summary.  
**Signature:**
```r
gs_hist(data, response, bins = 30, weights = NULL, transform = "none")
```
**Accepted input classes.** Point-referenced `sf` or convertible data with numeric response.  
**Return.** `ggplot`.  
**Algorithm / backend.** Compute descriptive/linked exploratory objects without modifying the analysis data; optional linking uses crosstalk/plotly only when requested.  
**Validations.** Numeric response; sufficient non-missing observations; Voronoi requires non-coincident point coordinates.  
**Errors / recovery.** `agrigeostat_error_esda`: insufficient support, duplicate sites or unavailable optional interactive backend.  
**Three agronomic examples.**
1. Explore skewed available-P measurements.
2. Identify local high-EC clusters before salinity mapping.
3. Inspect a directional semivariance cloud for yield-monitor data.

**Unit tests.** Returned ggplot/data components, statistic definitions, duplicate handling and optional-backend graceful degradation.  
**Numerical tests.** Means/quantiles/SD/IQR compared with base R to 1e-12; pairwise semivariances compared with direct formulas to 1e-12.  
**Source file.** `R/esda-hist.R`  
**Imports.** sf, ggplot2, stats, tibble, rlang  
**Suggests / optional backend.** deldir, crosstalk, plotly  
**Introduced:** `0.1.0`.  

## 13. `gs_qq()`: 0.1.0
**Module:** ESDA  
**Purpose:** Normal or general quantile-quantile diagnostic.  
**Signature:**
```r
gs_qq(data, response, against = c("normal"), weights = NULL)
```
**Accepted input classes.** Point-referenced `sf` or convertible data with numeric response.  
**Return.** `ggplot`.  
**Algorithm / backend.** Compute descriptive/linked exploratory objects without modifying the analysis data; optional linking uses crosstalk/plotly only when requested.  
**Validations.** Numeric response; sufficient non-missing observations; Voronoi requires non-coincident point coordinates.  
**Errors / recovery.** `agrigeostat_error_esda`: insufficient support, duplicate sites or unavailable optional interactive backend.  
**Three agronomic examples.**
1. Explore skewed available-P measurements.
2. Identify local high-EC clusters before salinity mapping.
3. Inspect a directional semivariance cloud for yield-monitor data.

**Unit tests.** Returned ggplot/data components, statistic definitions, duplicate handling and optional-backend graceful degradation.  
**Numerical tests.** Means/quantiles/SD/IQR compared with base R to 1e-12; pairwise semivariances compared with direct formulas to 1e-12.  
**Source file.** `R/esda-qq.R`  
**Imports.** sf, ggplot2, stats, tibble, rlang  
**Suggests / optional backend.** deldir, crosstalk, plotly  
**Introduced:** `0.1.0`.  

## 14. `gs_voronoi()`: 0.1.0
**Module:** ESDA  
**Purpose:** Build Voronoi cells and local-statistic maps.  
**Signature:**
```r
gs_voronoi(data, response, stat = c("mean","median","mode","cluster","entropy","sd","iqr"), neighbors = 1L)
```
**Accepted input classes.** Point-referenced `sf` or convertible data with numeric response.  
**Return.** `sf + ggplot/GeoStatESDA`.  
**Algorithm / backend.** Compute descriptive/linked exploratory objects without modifying the analysis data; optional linking uses crosstalk/plotly only when requested.  
**Validations.** Numeric response; sufficient non-missing observations; Voronoi requires non-coincident point coordinates.  
**Errors / recovery.** `agrigeostat_error_esda`: insufficient support, duplicate sites or unavailable optional interactive backend.  
**Three agronomic examples.**
1. Explore skewed available-P measurements.
2. Identify local high-EC clusters before salinity mapping.
3. Inspect a directional semivariance cloud for yield-monitor data.

**Unit tests.** Returned ggplot/data components, statistic definitions, duplicate handling and optional-backend graceful degradation.  
**Numerical tests.** Means/quantiles/SD/IQR compared with base R to 1e-12; pairwise semivariances compared with direct formulas to 1e-12.  
**Source file.** `R/esda-voronoi.R`  
**Imports.** sf, ggplot2, stats, tibble, rlang  
**Suggests / optional backend.** deldir, crosstalk, plotly  
**Introduced:** `0.1.0`.  

## 15. `gs_trend()`: 0.1.0
**Module:** ESDA  
**Purpose:** Assess broad spatial trend by directional polynomial projections.  
**Signature:**
```r
gs_trend(data, response, order = 1L, directions = c("NS","EW"))
```
**Accepted input classes.** Point-referenced `sf` or convertible data with numeric response.  
**Return.** `GeoStatTrend`.  
**Algorithm / backend.** Compute descriptive/linked exploratory objects without modifying the analysis data; optional linking uses crosstalk/plotly only when requested.  
**Validations.** Numeric response; sufficient non-missing observations; Voronoi requires non-coincident point coordinates.  
**Errors / recovery.** `agrigeostat_error_esda`: insufficient support, duplicate sites or unavailable optional interactive backend.  
**Three agronomic examples.**
1. Explore skewed available-P measurements.
2. Identify local high-EC clusters before salinity mapping.
3. Inspect a directional semivariance cloud for yield-monitor data.

**Unit tests.** Returned ggplot/data components, statistic definitions, duplicate handling and optional-backend graceful degradation.  
**Numerical tests.** Means/quantiles/SD/IQR compared with base R to 1e-12; pairwise semivariances compared with direct formulas to 1e-12.  
**Source file.** `R/esda-trend.R`  
**Imports.** sf, ggplot2, stats, tibble, rlang  
**Suggests / optional backend.** deldir, crosstalk, plotly  
**Introduced:** `0.1.0`.  

## 16. `gs_vario_cloud()`: 0.1.0
**Module:** ESDA  
**Purpose:** Calculate pairwise semivariance cloud for outlier and anisotropy exploration.  
**Signature:**
```r
gs_vario_cloud(data, response, direction = NULL, cutoff = NULL, robust = FALSE)
```
**Accepted input classes.** Point-referenced `sf` or convertible data with numeric response.  
**Return.** `tibble/ggplot`.  
**Algorithm / backend.** Compute descriptive/linked exploratory objects without modifying the analysis data; optional linking uses crosstalk/plotly only when requested.  
**Validations.** Numeric response; sufficient non-missing observations; Voronoi requires non-coincident point coordinates.  
**Errors / recovery.** `agrigeostat_error_esda`: insufficient support, duplicate sites or unavailable optional interactive backend.  
**Three agronomic examples.**
1. Explore skewed available-P measurements.
2. Identify local high-EC clusters before salinity mapping.
3. Inspect a directional semivariance cloud for yield-monitor data.

**Unit tests.** Returned ggplot/data components, statistic definitions, duplicate handling and optional-backend graceful degradation.  
**Numerical tests.** Means/quantiles/SD/IQR compared with base R to 1e-12; pairwise semivariances compared with direct formulas to 1e-12.  
**Source file.** `R/esda-vario-cloud.R`  
**Imports.** sf, ggplot2, stats, tibble, rlang  
**Suggests / optional backend.** deldir, crosstalk, plotly  
**Introduced:** `0.1.0`.  

## 17. `gs_variogram()`: 0.1.0
**Module:** Variography  
**Purpose:** Estimate empirical 2D variograms with directional and robust options.  
**Signature:**
```r
gs_variogram(data, response, lag = NULL, n_lags = 15L, cutoff = NULL, direction = NULL, estimator = c("matheron","cressie"), geometry = NULL, residual_formula = NULL)
```
**Accepted input classes.** Point `sf`/validated data, `GeometrySpec`, `VariogramSpec`, empirical variogram objects.  
**Return.** `GeoStatVariogram`.  
**Algorithm / backend.** Use gstat as canonical numerical backend for empirical and fitted variograms; translate to/from canonical nugget/partial-sill/range representation.  
**Validations.** Projected metric coordinates by default; positive lag width/ranges; valid model families; anisotropy ratios in (0,1] for 2D canonical form.  
**Errors / recovery.** `agrigeostat_error_variogram` or `agrigeostat_error_numerical`; messages retain engine convergence/fitting details.  
**Three agronomic examples.**
1. Directional variogram of soil organic matter.
2. Nested variogram for within-field phosphorus at two spatial scales.
3. Robust variogram for yield data containing local spikes.

**Unit tests.** Model registry, parameter translation, directional arguments, nested-model bookkeeping and print/tidy contracts.  
**Numerical tests.** Empirical semivariances vs direct gstat at 1e-10; fitted gstat predictions/parameters typically 1e-6 due optimizer; simple fixed starts 1e-8.  
**Source file.** `R/variogram.R`  
**Imports.** gstat, sf, S7, stats, tibble, rlang  
**Suggests / optional backend.** none  
**Introduced:** `0.1.0`.  

## 18. `gs_fit_variogram()`: 0.1.0
**Module:** Variography  
**Purpose:** Fit one or nested variogram models and translate back to canonical parameters.  
**Signature:**
```r
gs_fit_variogram(spec, empirical, weights = c("cressie","npairs","equal"), engine = "gstat", start = NULL, bounds = NULL, ...)
```
**Accepted input classes.** Point `sf`/validated data, `GeometrySpec`, `VariogramSpec`, empirical variogram objects.  
**Return.** `GeoStatVariogramFit`.  
**Algorithm / backend.** Use gstat as canonical numerical backend for empirical and fitted variograms; translate to/from canonical nugget/partial-sill/range representation.  
**Validations.** Projected metric coordinates by default; positive lag width/ranges; valid model families; anisotropy ratios in (0,1] for 2D canonical form.  
**Errors / recovery.** `agrigeostat_error_variogram` or `agrigeostat_error_numerical`; messages retain engine convergence/fitting details.  
**Three agronomic examples.**
1. Directional variogram of soil organic matter.
2. Nested variogram for within-field phosphorus at two spatial scales.
3. Robust variogram for yield data containing local spikes.

**Unit tests.** Model registry, parameter translation, directional arguments, nested-model bookkeeping and print/tidy contracts.  
**Numerical tests.** Empirical semivariances vs direct gstat at 1e-10; fitted gstat predictions/parameters typically 1e-6 due optimizer; simple fixed starts 1e-8.  
**Source file.** `R/variogram-fit.R`  
**Imports.** gstat, sf, S7, stats, tibble, rlang  
**Suggests / optional backend.** none  
**Introduced:** `0.1.0`.  

## 19. `gs_fit()`: 0.1.0
**Module:** Core fitting  
**Purpose:** Fit a GeoStatSpec using the registered engine adapter.  
**Signature:**
```r
gs_fit(spec, data = NULL, engine = NULL, seed = NULL, ...)
```
**Accepted input classes.** `GeoStatSpec` and compatible sf/stars data.  
**Return.** `GeoStatFit`.  
**Algorithm / backend.** Dispatch through an engine registry; store raw engine fit unchanged inside GeoStatFit plus canonical spec and provenance.  
**Validations.** Engine availability and capability; complete fitted variogram when required; CRS and response checks inherited from spec.  
**Errors / recovery.** `agrigeostat_error_engine`, `agrigeostat_error_fit`; no silent engine substitution.  
**Three agronomic examples.**
1. Ordinary kriging of soil pH.
2. IDW baseline for leaf-N sampling.
3. Reusable fit for within-field yield prediction.

**Unit tests.** Dispatch, provenance, raw-fit preservation, update-free object semantics and unsupported-method errors.  
**Numerical tests.** For gstat-backed OK fixture, predictions and kriging variances equal direct gstat within 1e-8.  
**Source file.** `R/fit.R`  
**Imports.** gstat, S7, sf, stars, rlang  
**Suggests / optional backend.** none  
**Introduced:** `0.1.0`.  

## 20. `gs_predict()`: 0.1.0
**Module:** Prediction  
**Purpose:** Unified prediction interface over fit objects.  
**Signature:**
```r
gs_predict(object, newdata, type = c("prediction","se"), ..., chunk_size = NULL)
```
**Accepted input classes.** `GeoStatFit`; new locations as sf or grids as stars.  
**Return.** `GeoStatSurface/tibble`.  
**Algorithm / backend.** Adapter-specific prediction followed by canonical naming and product wrapping; chunking may partition only prediction support, never model state.  
**Validations.** CRS/geometry compatibility; requested output type supported by engine/method; no extrapolation across incompatible z/time conventions.  
**Errors / recovery.** `agrigeostat_error_prediction`, `agrigeostat_error_unsupported` with supported output types listed.  
**Three agronomic examples.**
1. Predict soil P on a 10-m grid.
2. Map kriging SE for variable-rate liming.
3. Predict values at planned soil-sampling sites.

**Unit tests.** Output class/names/CRS/units, chunk equivalence and unsupported type paths.  
**Numerical tests.** Chunked vs unchunked predictions equal within 1e-12 after ordering; gstat route within 1e-8 of direct predictions.  
**Source file.** `R/predict.R`  
**Imports.** stars, sf, S7, gstat, units, rlang  
**Suggests / optional backend.** terra  
**Introduced:** `0.1.0`.  

## 21. `gs_interpolate()`: 0.1.0
**Module:** Core fitting  
**Purpose:** Convenience one-call route for introductory interpolation.  
**Signature:**
```r
gs_interpolate(data, response, method = c("ok","idw"), variogram = "auto", engine = "gstat", geometry = NULL, neighborhood = NULL, ...)
```
**Accepted input classes.** `GeoStatSpec` and compatible sf/stars data.  
**Return.** `GeoStatFit`.  
**Algorithm / backend.** Dispatch through an engine registry; store raw engine fit unchanged inside GeoStatFit plus canonical spec and provenance.  
**Validations.** Engine availability and capability; complete fitted variogram when required; CRS and response checks inherited from spec.  
**Errors / recovery.** `agrigeostat_error_engine`, `agrigeostat_error_fit`; no silent engine substitution.  
**Three agronomic examples.**
1. Ordinary kriging of soil pH.
2. IDW baseline for leaf-N sampling.
3. Reusable fit for within-field yield prediction.

**Unit tests.** Dispatch, provenance, raw-fit preservation, update-free object semantics and unsupported-method errors.  
**Numerical tests.** For gstat-backed OK fixture, predictions and kriging variances equal direct gstat within 1e-8.  
**Source file.** `R/interpolate.R`  
**Imports.** gstat, S7, sf, stars, rlang  
**Suggests / optional backend.** none  
**Introduced:** `0.1.0`.  

## 22. `gs_cv()`: 0.1.0
**Module:** Validation  
**Purpose:** Return engine-independent cross-validation diagnostics.  
**Signature:**
```r
gs_cv(object, scheme = "loo", metrics = c("me","rmse","mean_se","rms_std"), seed = NULL, ...)
```
**Accepted input classes.** `GeoStatFit`, `GeoStatCV`, explicit test sets or partition objects.  
**Return.** `GeoStatCV`.  
**Algorithm / backend.** Compute common diagnostics from observed, predicted and predictive-SE columns; model ranking never replaces diagnostic inspection.  
**Validations.** Observed/predicted alignment, nonempty folds, no leakage under declared spatial scheme, SE availability flags.  
**Errors / recovery.** `agrigeostat_error_cv`, `agrigeostat_error_compare`; unavailable metrics return explicit NA-with-reason only where contract permits.  
**Three agronomic examples.**
1. LOO-CV for pH ordinary kriging.
2. Withheld spatial validation for soil-carbon maps.
3. Compare OK, IDW and later RF using common RMSE and bias.

**Unit tests.** Metric definitions, fold accounting, NA-with-reason behavior, ranking stability and print/autoplot contracts.  
**Numerical tests.** ME/RMSE/MAE from frozen vectors to 1e-12; gstat LOO predictions compared to krige.cv to 1e-8.  
**Source file.** `R/cv.R`  
**Imports.** S7, stats, tibble, ggplot2, rlang  
**Suggests / optional backend.** none  
**Introduced:** `0.1.0`.  

## 23. `gs_compare()`: 0.1.0
**Module:** Validation  
**Purpose:** Compare fitted models or CV objects under one diagnostic contract.  
**Signature:**
```r
gs_compare(..., criterion = NULL, rank = FALSE)
```
**Accepted input classes.** `GeoStatFit`, `GeoStatCV`, explicit test sets or partition objects.  
**Return.** `GeoStatCompare`.  
**Algorithm / backend.** Compute common diagnostics from observed, predicted and predictive-SE columns; model ranking never replaces diagnostic inspection.  
**Validations.** Observed/predicted alignment, nonempty folds, no leakage under declared spatial scheme, SE availability flags.  
**Errors / recovery.** `agrigeostat_error_cv`, `agrigeostat_error_compare`; unavailable metrics return explicit NA-with-reason only where contract permits.  
**Three agronomic examples.**
1. LOO-CV for pH ordinary kriging.
2. Withheld spatial validation for soil-carbon maps.
3. Compare OK, IDW and later RF using common RMSE and bias.

**Unit tests.** Metric definitions, fold accounting, NA-with-reason behavior, ranking stability and print/autoplot contracts.  
**Numerical tests.** ME/RMSE/MAE from frozen vectors to 1e-12; gstat LOO predictions compared to krige.cv to 1e-8.  
**Source file.** `R/compare.R`  
**Imports.** S7, stats, tibble, ggplot2, rlang  
**Suggests / optional backend.** none  
**Introduced:** `0.1.0`.  

## 24. `gs_diagnostics()`: 0.1.0
**Module:** Diagnostics  
**Purpose:** Run model-appropriate diagnostic checks without selecting a model automatically.  
**Signature:**
```r
gs_diagnostics(object, what = "all", ...)
```
**Accepted input classes.** Any supported GeoStat fit/product object.  
**Return.** `GeoStatDiagnostics`.  
**Algorithm / backend.** Run diagnostics appropriate to the object class and expose evidence, not automated pass/fail model selection.  
**Validations.** Object must expose required residual, covariance or uncertainty components.  
**Errors / recovery.** `agrigeostat_error_diagnostics`; unsupported diagnostic names list valid choices.  
**Three agronomic examples.**
1. Check standardized kriging errors for soil P.
2. Inspect residual spatial trend after UK.
3. Review warning flags before publishing an EC map.

**Unit tests.** Diagnostic availability matrix and no-selection side-effect tests.  
**Numerical tests.** Diagnostic statistics recomputed from stored residuals to 1e-12.  
**Source file.** `R/diagnostics.R`  
**Imports.** S7, ggplot2, stats, tibble  
**Suggests / optional backend.** none  
**Introduced:** `0.1.0`.  

## 25. `gs_prediction_grid()`: 0.1.0
**Module:** Prediction  
**Purpose:** Construct a 2D stars prediction grid from spatial support.  
**Signature:**
```r
gs_prediction_grid(data, resolution = NULL, nx = NULL, ny = NULL, mask = NULL, crs = NULL)
```
**Accepted input classes.** `GeoStatFit`; new locations as sf or grids as stars.  
**Return.** `stars`.  
**Algorithm / backend.** Adapter-specific prediction followed by canonical naming and product wrapping; chunking may partition only prediction support, never model state.  
**Validations.** CRS/geometry compatibility; requested output type supported by engine/method; no extrapolation across incompatible z/time conventions.  
**Errors / recovery.** `agrigeostat_error_prediction`, `agrigeostat_error_unsupported` with supported output types listed.  
**Three agronomic examples.**
1. Predict soil P on a 10-m grid.
2. Map kriging SE for variable-rate liming.
3. Predict values at planned soil-sampling sites.

**Unit tests.** Output class/names/CRS/units, chunk equivalence and unsupported type paths.  
**Numerical tests.** Chunked vs unchunked predictions equal within 1e-12 after ordering; gstat route within 1e-8 of direct predictions.  
**Source file.** `R/grid.R`  
**Imports.** stars, sf, S7, gstat, units, rlang  
**Suggests / optional backend.** terra  
**Introduced:** `0.1.0`.  

## 26. `transform_spec()`: 0.2.0
**Module:** Pre-processing  
**Purpose:** Declare a reversible response transformation.  
**Signature:**
```r
transform_spec(method = c("none","log","boxcox","arcsine","nst"), lambda = NULL, backtransform = c("naive","bias_corrected"))
```
**Accepted input classes.** Validated data and transformation/declustering specs.  
**Return.** `TransformSpec`.  
**Algorithm / backend.** Apply reversible transformations, cell declustering or deterministic trend removal with complete inverse/provenance record.  
**Validations.** Domain rules: log >0; arcsine proportions; NST needs enough unique values; Box-Cox positivity or declared shift; declustering cell >0.  
**Errors / recovery.** `agrigeostat_error_transform` / `agrigeostat_error_decluster`; never silently alter invalid values.  
**Three agronomic examples.**
1. Normal-score transform strongly skewed soil P.
2. Cell-decluster preferentially sampled salinity points.
3. Detrend elevation-driven yield before residual variography.

**Unit tests.** Forward/inverse transformation, weights sum/normalization, deterministic trend reconstruction.  
**Numerical tests.** Forward+inverse round-trip within 1e-10 where mathematically reversible; weighted mean vs direct formula 1e-12.  
**Source file.** `R/transform-spec.R`  
**Imports.** S7, stats, sf, tibble, rlang  
**Suggests / optional backend.** MASS  
**Introduced:** `0.2.0`.  

## 27. `nst_options()`: 0.2.0
**Module:** Pre-processing  
**Purpose:** Configure normal-score transformation behavior.  
**Signature:**
```r
nst_options(approx = c("direct","linear","gaussian"), tails = c("linear","none"), decluster_weights = NULL)
```
**Accepted input classes.** Validated data and transformation/declustering specs.  
**Return.** `list/TransformSpec component`.  
**Algorithm / backend.** Apply reversible transformations, cell declustering or deterministic trend removal with complete inverse/provenance record.  
**Validations.** Domain rules: log >0; arcsine proportions; NST needs enough unique values; Box-Cox positivity or declared shift; declustering cell >0.  
**Errors / recovery.** `agrigeostat_error_transform` / `agrigeostat_error_decluster`; never silently alter invalid values.  
**Three agronomic examples.**
1. Normal-score transform strongly skewed soil P.
2. Cell-decluster preferentially sampled salinity points.
3. Detrend elevation-driven yield before residual variography.

**Unit tests.** Forward/inverse transformation, weights sum/normalization, deterministic trend reconstruction.  
**Numerical tests.** Forward+inverse round-trip within 1e-10 where mathematically reversible; weighted mean vs direct formula 1e-12.  
**Source file.** `R/nst.R`  
**Imports.** S7, stats, sf, tibble, rlang  
**Suggests / optional backend.** MASS  
**Introduced:** `0.2.0`.  

## 28. `gs_transform()`: 0.2.0
**Module:** Pre-processing  
**Purpose:** Apply or invert a declared transformation with provenance.  
**Signature:**
```r
gs_transform(data, response, spec, inverse = FALSE)
```
**Accepted input classes.** Validated data and transformation/declustering specs.  
**Return.** `sf/tibble`.  
**Algorithm / backend.** Apply reversible transformations, cell declustering or deterministic trend removal with complete inverse/provenance record.  
**Validations.** Domain rules: log >0; arcsine proportions; NST needs enough unique values; Box-Cox positivity or declared shift; declustering cell >0.  
**Errors / recovery.** `agrigeostat_error_transform` / `agrigeostat_error_decluster`; never silently alter invalid values.  
**Three agronomic examples.**
1. Normal-score transform strongly skewed soil P.
2. Cell-decluster preferentially sampled salinity points.
3. Detrend elevation-driven yield before residual variography.

**Unit tests.** Forward/inverse transformation, weights sum/normalization, deterministic trend reconstruction.  
**Numerical tests.** Forward+inverse round-trip within 1e-10 where mathematically reversible; weighted mean vs direct formula 1e-12.  
**Source file.** `R/transform.R`  
**Imports.** S7, stats, sf, tibble, rlang  
**Suggests / optional backend.** MASS  
**Introduced:** `0.2.0`.  

## 29. `decluster()`: 0.2.0
**Module:** Pre-processing  
**Purpose:** Declare cell-declustering geometry.  
**Signature:**
```r
decluster(cell = NULL, aspect = 1, angle = 0, origin = NULL)
```
**Accepted input classes.** Validated data and transformation/declustering specs.  
**Return.** `DeclusterSpec`.  
**Algorithm / backend.** Apply reversible transformations, cell declustering or deterministic trend removal with complete inverse/provenance record.  
**Validations.** Domain rules: log >0; arcsine proportions; NST needs enough unique values; Box-Cox positivity or declared shift; declustering cell >0.  
**Errors / recovery.** `agrigeostat_error_transform` / `agrigeostat_error_decluster`; never silently alter invalid values.  
**Three agronomic examples.**
1. Normal-score transform strongly skewed soil P.
2. Cell-decluster preferentially sampled salinity points.
3. Detrend elevation-driven yield before residual variography.

**Unit tests.** Forward/inverse transformation, weights sum/normalization, deterministic trend reconstruction.  
**Numerical tests.** Forward+inverse round-trip within 1e-10 where mathematically reversible; weighted mean vs direct formula 1e-12.  
**Source file.** `R/decluster.R`  
**Imports.** S7, stats, sf, tibble, rlang  
**Suggests / optional backend.** MASS  
**Introduced:** `0.2.0`.  

## 30. `gs_decluster()`: 0.2.0
**Module:** Pre-processing  
**Purpose:** Compute declustering weights and weighted-mean diagnostics.  
**Signature:**
```r
gs_decluster(data, response, spec, diagnostic = TRUE)
```
**Accepted input classes.** Validated data and transformation/declustering specs.  
**Return.** `GeoStatDecluster`.  
**Algorithm / backend.** Apply reversible transformations, cell declustering or deterministic trend removal with complete inverse/provenance record.  
**Validations.** Domain rules: log >0; arcsine proportions; NST needs enough unique values; Box-Cox positivity or declared shift; declustering cell >0.  
**Errors / recovery.** `agrigeostat_error_transform` / `agrigeostat_error_decluster`; never silently alter invalid values.  
**Three agronomic examples.**
1. Normal-score transform strongly skewed soil P.
2. Cell-decluster preferentially sampled salinity points.
3. Detrend elevation-driven yield before residual variography.

**Unit tests.** Forward/inverse transformation, weights sum/normalization, deterministic trend reconstruction.  
**Numerical tests.** Forward+inverse round-trip within 1e-10 where mathematically reversible; weighted mean vs direct formula 1e-12.  
**Source file.** `R/decluster.R`  
**Imports.** S7, stats, sf, tibble, rlang  
**Suggests / optional backend.** MASS  
**Introduced:** `0.2.0`.  

## 31. `gs_detrend()`: 0.2.0
**Module:** Pre-processing  
**Purpose:** Fit and remove broad deterministic spatial trend for residual variography.  
**Signature:**
```r
gs_detrend(data, response, formula = NULL, order = 1L, keep_trend = TRUE)
```
**Accepted input classes.** Validated data and transformation/declustering specs.  
**Return.** `GeoStatDetrend`.  
**Algorithm / backend.** Apply reversible transformations, cell declustering or deterministic trend removal with complete inverse/provenance record.  
**Validations.** Domain rules: log >0; arcsine proportions; NST needs enough unique values; Box-Cox positivity or declared shift; declustering cell >0.  
**Errors / recovery.** `agrigeostat_error_transform` / `agrigeostat_error_decluster`; never silently alter invalid values.  
**Three agronomic examples.**
1. Normal-score transform strongly skewed soil P.
2. Cell-decluster preferentially sampled salinity points.
3. Detrend elevation-driven yield before residual variography.

**Unit tests.** Forward/inverse transformation, weights sum/normalization, deterministic trend reconstruction.  
**Numerical tests.** Forward+inverse round-trip within 1e-10 where mathematically reversible; weighted mean vs direct formula 1e-12.  
**Source file.** `R/detrend.R`  
**Imports.** S7, stats, sf, tibble, rlang  
**Suggests / optional backend.** MASS  
**Introduced:** `0.2.0`.  

## 32. `meas_error()`: 0.2.0
**Module:** Variography  
**Purpose:** Declare measurement-error contribution distinct from microscale nugget.  
**Signature:**
```r
meas_error(variance = NULL, fraction = NULL, known = FALSE)
```
**Accepted input classes.** Point `sf`/validated data, `GeometrySpec`, `VariogramSpec`, empirical variogram objects.  
**Return.** `MeasurementErrorSpec`.  
**Algorithm / backend.** Use gstat as canonical numerical backend for empirical and fitted variograms; translate to/from canonical nugget/partial-sill/range representation.  
**Validations.** Projected metric coordinates by default; positive lag width/ranges; valid model families; anisotropy ratios in (0,1] for 2D canonical form.  
**Errors / recovery.** `agrigeostat_error_variogram` or `agrigeostat_error_numerical`; messages retain engine convergence/fitting details.  
**Three agronomic examples.**
1. Directional variogram of soil organic matter.
2. Nested variogram for within-field phosphorus at two spatial scales.
3. Robust variogram for yield data containing local spikes.

**Unit tests.** Model registry, parameter translation, directional arguments, nested-model bookkeeping and print/tidy contracts.  
**Numerical tests.** Empirical semivariances vs direct gstat at 1e-10; fitted gstat predictions/parameters typically 1e-6 due optimizer; simple fixed starts 1e-8.  
**Source file.** `R/measurement-error.R`  
**Imports.** gstat, sf, S7, stats, tibble, rlang  
**Suggests / optional backend.** none  
**Introduced:** `0.2.0`.  

## 33. `gs_idw()`: 0.2.0
**Module:** Deterministic interpolation  
**Purpose:** Inverse-distance weighted interpolation.  
**Signature:**
```r
gs_idw(data, response, newdata, power = 2, neighborhood = nb(), engine = "gstat")
```
**Accepted input classes.** Point data and prediction grid/points.  
**Return.** `GeoStatSurface`.  
**Algorithm / backend.** Delegate IDW to gstat; polynomial through lm/local weighted regressions; RBF through fields where available with explicit kernel mapping.  
**Validations.** Sufficient unique points for polynomial degree; power >0; kernel supported; no singular design without structured error.  
**Errors / recovery.** `agrigeostat_error_interpolation`; singular polynomial or unavailable RBF backend is explicit.  
**Three agronomic examples.**
1. IDW quick-look map of soil pH.
2. Local polynomial surface of canopy temperature.
3. Thin-plate spline baseline for elevation-related field variation.

**Unit tests.** Argument translation, polynomial rank checks and surface metadata.  
**Numerical tests.** IDW equals gstat::idw within 1e-10; global polynomial equals stats::lm predict within 1e-12; RBF compared to fields within 1e-8.  
**Source file.** `R/idw.R`  
**Imports.** gstat, stats, sf, stars, S7  
**Suggests / optional backend.** fields  
**Introduced:** `0.2.0`.  

## 34. `gs_polynomial()`: 0.2.0
**Module:** Deterministic interpolation  
**Purpose:** Global or moving local polynomial interpolation.  
**Signature:**
```r
gs_polynomial(data, response, newdata, order = 1L, local = FALSE, span = NULL)
```
**Accepted input classes.** Point data and prediction grid/points.  
**Return.** `GeoStatSurface`.  
**Algorithm / backend.** Delegate IDW to gstat; polynomial through lm/local weighted regressions; RBF through fields where available with explicit kernel mapping.  
**Validations.** Sufficient unique points for polynomial degree; power >0; kernel supported; no singular design without structured error.  
**Errors / recovery.** `agrigeostat_error_interpolation`; singular polynomial or unavailable RBF backend is explicit.  
**Three agronomic examples.**
1. IDW quick-look map of soil pH.
2. Local polynomial surface of canopy temperature.
3. Thin-plate spline baseline for elevation-related field variation.

**Unit tests.** Argument translation, polynomial rank checks and surface metadata.  
**Numerical tests.** IDW equals gstat::idw within 1e-10; global polynomial equals stats::lm predict within 1e-12; RBF compared to fields within 1e-8.  
**Source file.** `R/polynomial.R`  
**Imports.** gstat, stats, sf, stars, S7  
**Suggests / optional backend.** fields  
**Introduced:** `0.2.0`.  

## 35. `gs_rbf()`: 0.2.0
**Module:** Deterministic interpolation  
**Purpose:** Radial-basis-function interpolation with five controlled kernels.  
**Signature:**
```r
gs_rbf(data, response, newdata, kernel = c("tps","crs","tension","multiquadric","inverse_multiquadric"), smooth = 0, engine = "fields")
```
**Accepted input classes.** Point data and prediction grid/points.  
**Return.** `GeoStatSurface`.  
**Algorithm / backend.** Delegate IDW to gstat; polynomial through lm/local weighted regressions; RBF through fields where available with explicit kernel mapping.  
**Validations.** Sufficient unique points for polynomial degree; power >0; kernel supported; no singular design without structured error.  
**Errors / recovery.** `agrigeostat_error_interpolation`; singular polynomial or unavailable RBF backend is explicit.  
**Three agronomic examples.**
1. IDW quick-look map of soil pH.
2. Local polynomial surface of canopy temperature.
3. Thin-plate spline baseline for elevation-related field variation.

**Unit tests.** Argument translation, polynomial rank checks and surface metadata.  
**Numerical tests.** IDW equals gstat::idw within 1e-10; global polynomial equals stats::lm predict within 1e-12; RBF compared to fields within 1e-8.  
**Source file.** `R/rbf.R`  
**Imports.** gstat, stats, sf, stars, S7  
**Suggests / optional backend.** fields  
**Introduced:** `0.2.0`.  

## 36. `gs_validate()`: 0.2.0
**Module:** Validation  
**Purpose:** Evaluate a fitted model on an explicit independent/withheld test set.  
**Signature:**
```r
gs_validate(object, test, metrics = c("me","rmse","mae"), ...)
```
**Accepted input classes.** `GeoStatFit`, `GeoStatCV`, explicit test sets or partition objects.  
**Return.** `GeoStatCV`.  
**Algorithm / backend.** Compute common diagnostics from observed, predicted and predictive-SE columns; model ranking never replaces diagnostic inspection.  
**Validations.** Observed/predicted alignment, nonempty folds, no leakage under declared spatial scheme, SE availability flags.  
**Errors / recovery.** `agrigeostat_error_cv`, `agrigeostat_error_compare`; unavailable metrics return explicit NA-with-reason only where contract permits.  
**Three agronomic examples.**
1. LOO-CV for pH ordinary kriging.
2. Withheld spatial validation for soil-carbon maps.
3. Compare OK, IDW and later RF using common RMSE and bias.

**Unit tests.** Metric definitions, fold accounting, NA-with-reason behavior, ranking stability and print/autoplot contracts.  
**Numerical tests.** ME/RMSE/MAE from frozen vectors to 1e-12; gstat LOO predictions compared to krige.cv to 1e-8.  
**Source file.** `R/validate.R`  
**Imports.** S7, stats, tibble, ggplot2, rlang  
**Suggests / optional backend.** none  
**Introduced:** `0.2.0`.  

## 37. `gs_subset()`: 0.2.0
**Module:** Validation  
**Purpose:** Generate reproducible training/test partitions.  
**Signature:**
```r
gs_subset(data, p = 0.7, scheme = c("random","spatial"), groups = NULL, seed = NULL)
```
**Accepted input classes.** `GeoStatFit`, `GeoStatCV`, explicit test sets or partition objects.  
**Return.** `GeoStatPartition`.  
**Algorithm / backend.** Compute common diagnostics from observed, predicted and predictive-SE columns; model ranking never replaces diagnostic inspection.  
**Validations.** Observed/predicted alignment, nonempty folds, no leakage under declared spatial scheme, SE availability flags.  
**Errors / recovery.** `agrigeostat_error_cv`, `agrigeostat_error_compare`; unavailable metrics return explicit NA-with-reason only where contract permits.  
**Three agronomic examples.**
1. LOO-CV for pH ordinary kriging.
2. Withheld spatial validation for soil-carbon maps.
3. Compare OK, IDW and later RF using common RMSE and bias.

**Unit tests.** Metric definitions, fold accounting, NA-with-reason behavior, ranking stability and print/autoplot contracts.  
**Numerical tests.** ME/RMSE/MAE from frozen vectors to 1e-12; gstat LOO predictions compared to krige.cv to 1e-8.  
**Source file.** `R/subset.R`  
**Imports.** S7, stats, tibble, ggplot2, rlang  
**Suggests / optional backend.** none  
**Introduced:** `0.2.0`.  

## 38. `gs_engine_fit()`: 0.2.0
**Module:** Infrastructure  
**Purpose:** Extract the unmodified underlying engine fit for expert inspection.  
**Signature:**
```r
gs_engine_fit(object)
```
**Accepted input classes.** No spatial class requirement unless a filter object is supplied.  
**Return.** `engine object`.  
**Algorithm / backend.** Read the immutable internal registry assembled at build time; never probe optional engines by attaching packages.  
**Validations.** Validate requested module/engine/version names against controlled vocabularies.  
**Errors / recovery.** `agrigeostat_error_registry`: unknown module/engine; recovery hint lists valid values.  
**Three agronomic examples.**
1. Check which engines are available before a soil-fertility mapping class.
2. List blocks used in a precision-agriculture teaching lab.
3. Filter functions introduced for a local Windows validation run.

**Unit tests.** Snapshot registry columns, stable ordering, filtering and no package attachment side effects.  
**Numerical tests.** N/A: deterministic registry contract; assert counts, versions and boolean flags exactly.  
**Source file.** `R/engine-extract.R`  
**Imports.** S7, rlang, tibble, utils  
**Suggests / optional backend.** none  
**Introduced:** `0.2.0`.  

## 39. `sampling_spec()`: 0.3.0
**Module:** Sampling design  
**Purpose:** Declare a sampling design with explicit inferential mode.  
**Signature:**
```r
sampling_spec(method, n = NULL, probs = NULL, covariates = NULL, legacy = NULL, cost = NULL, seed = NULL, ...)
```
**Accepted input classes.** Study region as sf/stars/candidate data plus probabilities/covariates/legacy sites.  
**Return.** `SamplingSpec`.  
**Algorithm / backend.** Dispatch geometric, balanced, cLHS or annealing designs to established R engines; GeosaDesign-equivalent stores inferential mode and provenance.  
**Validations.** n feasible; probabilities nonnegative and normalized; legacy sites inside support; cLHS covariates finite; cost nonnegative.  
**Errors / recovery.** `agrigeostat_error_design`; message distinguishes probability-design vs calibration-design incompatibilities.  
**Three agronomic examples.**
1. Design 120 soil-fertility points with unequal inclusion probability.
2. Add cLHS sites to an existing digital-soil-mapping campaign.
3. Place new moisture sensors in high-uncertainty irrigated zones.

**Unit tests.** Fixed-seed reproducibility, inferential-mode labels, probability metadata, legacy-site retention.  
**Numerical tests.** Inclusion probabilities sum to n within 1e-12; adapter outputs match direct backend under same seed where deterministic; balance index validated against package definitions.  
**Source file.** `R/sampling-spec.R`  
**Imports.** sf, stars, S7, units, rlang, tibble  
**Suggests / optional backend.** BalancedSampling, spbal, Spbsampling, clhs, spsann  
**Introduced:** `0.3.0`.  

## 40. `gs_inclusion_probs()`: 0.3.0
**Module:** Sampling design  
**Purpose:** Build an inclusion-probability surface/vector from ancillary information.  
**Signature:**
```r
gs_inclusion_probs(x, formula = NULL, weights = NULL, n = NULL, normalize = TRUE)
```
**Accepted input classes.** Study region as sf/stars/candidate data plus probabilities/covariates/legacy sites.  
**Return.** `stars/vector`.  
**Algorithm / backend.** Dispatch geometric, balanced, cLHS or annealing designs to established R engines; GeosaDesign-equivalent stores inferential mode and provenance.  
**Validations.** n feasible; probabilities nonnegative and normalized; legacy sites inside support; cLHS covariates finite; cost nonnegative.  
**Errors / recovery.** `agrigeostat_error_design`; message distinguishes probability-design vs calibration-design incompatibilities.  
**Three agronomic examples.**
1. Design 120 soil-fertility points with unequal inclusion probability.
2. Add cLHS sites to an existing digital-soil-mapping campaign.
3. Place new moisture sensors in high-uncertainty irrigated zones.

**Unit tests.** Fixed-seed reproducibility, inferential-mode labels, probability metadata, legacy-site retention.  
**Numerical tests.** Inclusion probabilities sum to n within 1e-12; adapter outputs match direct backend under same seed where deterministic; balance index validated against package definitions.  
**Source file.** `R/inclusion-probs.R`  
**Imports.** sf, stars, S7, units, rlang, tibble  
**Suggests / optional backend.** BalancedSampling, spbal, Spbsampling, clhs, spsann  
**Introduced:** `0.3.0`.  

## 41. `gs_sample()`: 0.3.0
**Module:** Sampling design  
**Purpose:** Generate probability or calibration-oriented spatial sample designs.  
**Signature:**
```r
gs_sample(x, n = NULL, method = c("random","regular","hexagonal","balanced","clhs","annealing"), probs = NULL, covariates = NULL, legacy = NULL, cost = NULL, seed = NULL, ...)
```
**Accepted input classes.** Study region as sf/stars/candidate data plus probabilities/covariates/legacy sites.  
**Return.** `GeoStatDesign`.  
**Algorithm / backend.** Dispatch geometric, balanced, cLHS or annealing designs to established R engines; GeosaDesign-equivalent stores inferential mode and provenance.  
**Validations.** n feasible; probabilities nonnegative and normalized; legacy sites inside support; cLHS covariates finite; cost nonnegative.  
**Errors / recovery.** `agrigeostat_error_design`; message distinguishes probability-design vs calibration-design incompatibilities.  
**Three agronomic examples.**
1. Design 120 soil-fertility points with unequal inclusion probability.
2. Add cLHS sites to an existing digital-soil-mapping campaign.
3. Place new moisture sensors in high-uncertainty irrigated zones.

**Unit tests.** Fixed-seed reproducibility, inferential-mode labels, probability metadata, legacy-site retention.  
**Numerical tests.** Inclusion probabilities sum to n within 1e-12; adapter outputs match direct backend under same seed where deterministic; balance index validated against package definitions.  
**Source file.** `R/sampling.R`  
**Imports.** sf, stars, S7, units, rlang, tibble  
**Suggests / optional backend.** BalancedSampling, spbal, Spbsampling, clhs, spsann  
**Introduced:** `0.3.0`.  

## 42. `gs_balance()`: 0.3.0
**Module:** Sampling design  
**Purpose:** Quantify spatial spread/balance relative to a reference design.  
**Signature:**
```r
gs_balance(design, reference = c("srs","random"), metrics = c("spread","balance"), nsim = 199, seed = NULL)
```
**Accepted input classes.** Study region as sf/stars/candidate data plus probabilities/covariates/legacy sites.  
**Return.** `GeoStatDiagnostics`.  
**Algorithm / backend.** Dispatch geometric, balanced, cLHS or annealing designs to established R engines; GeosaDesign-equivalent stores inferential mode and provenance.  
**Validations.** n feasible; probabilities nonnegative and normalized; legacy sites inside support; cLHS covariates finite; cost nonnegative.  
**Errors / recovery.** `agrigeostat_error_design`; message distinguishes probability-design vs calibration-design incompatibilities.  
**Three agronomic examples.**
1. Design 120 soil-fertility points with unequal inclusion probability.
2. Add cLHS sites to an existing digital-soil-mapping campaign.
3. Place new moisture sensors in high-uncertainty irrigated zones.

**Unit tests.** Fixed-seed reproducibility, inferential-mode labels, probability metadata, legacy-site retention.  
**Numerical tests.** Inclusion probabilities sum to n within 1e-12; adapter outputs match direct backend under same seed where deterministic; balance index validated against package definitions.  
**Source file.** `R/sampling-diagnostics.R`  
**Imports.** sf, stars, S7, units, rlang, tibble  
**Suggests / optional backend.** BalancedSampling, spbal, Spbsampling, clhs, spsann  
**Introduced:** `0.3.0`.  

## 43. `gs_partition()`: 0.3.0
**Module:** Sampling design  
**Purpose:** Create compact spatial partitions for local modeling or validation.  
**Signature:**
```r
gs_partition(data, n_groups, min_n = 1L, compact = TRUE, seed = NULL)
```
**Accepted input classes.** Study region as sf/stars/candidate data plus probabilities/covariates/legacy sites.  
**Return.** `GeoStatPartition`.  
**Algorithm / backend.** Dispatch geometric, balanced, cLHS or annealing designs to established R engines; GeosaDesign-equivalent stores inferential mode and provenance.  
**Validations.** n feasible; probabilities nonnegative and normalized; legacy sites inside support; cLHS covariates finite; cost nonnegative.  
**Errors / recovery.** `agrigeostat_error_design`; message distinguishes probability-design vs calibration-design incompatibilities.  
**Three agronomic examples.**
1. Design 120 soil-fertility points with unequal inclusion probability.
2. Add cLHS sites to an existing digital-soil-mapping campaign.
3. Place new moisture sensors in high-uncertainty irrigated zones.

**Unit tests.** Fixed-seed reproducibility, inferential-mode labels, probability metadata, legacy-site retention.  
**Numerical tests.** Inclusion probabilities sum to n within 1e-12; adapter outputs match direct backend under same seed where deterministic; balance index validated against package definitions.  
**Source file.** `R/partition.R`  
**Imports.** sf, stars, S7, units, rlang, tibble  
**Suggests / optional backend.** BalancedSampling, spbal, Spbsampling, clhs, spsann  
**Introduced:** `0.3.0`.  

## 44. `gs_next_campaign()`: 0.3.0
**Module:** Sampling design  
**Purpose:** Convert model uncertainty into a reproducible next-campaign design.  
**Signature:**
```r
gs_next_campaign(fit, n, method = "balanced", target = c("variance","se","entropy"), legacy = NULL, protection_radius = 0, seed = NULL, ...)
```
**Accepted input classes.** Study region as sf/stars/candidate data plus probabilities/covariates/legacy sites.  
**Return.** `GeoStatDesign`.  
**Algorithm / backend.** Dispatch geometric, balanced, cLHS or annealing designs to established R engines; GeosaDesign-equivalent stores inferential mode and provenance.  
**Validations.** n feasible; probabilities nonnegative and normalized; legacy sites inside support; cLHS covariates finite; cost nonnegative.  
**Errors / recovery.** `agrigeostat_error_design`; message distinguishes probability-design vs calibration-design incompatibilities.  
**Three agronomic examples.**
1. Design 120 soil-fertility points with unequal inclusion probability.
2. Add cLHS sites to an existing digital-soil-mapping campaign.
3. Place new moisture sensors in high-uncertainty irrigated zones.

**Unit tests.** Fixed-seed reproducibility, inferential-mode labels, probability metadata, legacy-site retention.  
**Numerical tests.** Inclusion probabilities sum to n within 1e-12; adapter outputs match direct backend under same seed where deterministic; balance index validated against package definitions.  
**Source file.** `R/next-campaign.R`  
**Imports.** sf, stars, S7, units, rlang, tibble  
**Suggests / optional backend.** BalancedSampling, spbal, Spbsampling, clhs, spsann  
**Introduced:** `0.3.0`.  

## 45. `gs_cross_variogram()`: 0.3.0
**Module:** Multivariate geostatistics  
**Purpose:** Estimate direct and cross-variograms for multivariate modeling.  
**Signature:**
```r
gs_cross_variogram(data, primary, secondary, lag = NULL, n_lags = 15L, direction = NULL, ...)
```
**Accepted input classes.** Point sf data with primary and one or more secondary numeric variables.  
**Return.** `GeoStatVariogram`.  
**Algorithm / backend.** Use gstat direct/cross variograms and LMC; enforce positive-semidefinite coregionalization before cokriging.  
**Validations.** Variable support, sufficient paired information, LMC admissibility and common CRS.  
**Errors / recovery.** `agrigeostat_error_multivariate` / `agrigeostat_error_lmc` with matrix/eigenvalue diagnostic.  
**Three agronomic examples.**
1. Cokrig soil organic carbon with clay content.
2. Use EC as a secondary variable for salinity mapping.
3. Jointly model P, K and organic matter direct/cross structure.

**Unit tests.** Variable order, cross-pair registry, LMC PSD checks and engine translation.  
**Numerical tests.** Direct/cross variograms and cokriging predictions vs gstat reference within 1e-8 on frozen fixture.  
**Source file.** `R/cross-variogram.R`  
**Imports.** gstat, sf, S7, Matrix, tibble  
**Suggests / optional backend.** none  
**Introduced:** `0.3.0`.  

## 46. `gs_lmc()`: 0.3.0
**Module:** Multivariate geostatistics  
**Purpose:** Fit a linear model of coregionalization with admissibility checks.  
**Signature:**
```r
gs_lmc(empirical, models = c("Sph"), fit_method = "gstat", constraints = "positive_semidefinite", ...)
```
**Accepted input classes.** Point sf data with primary and one or more secondary numeric variables.  
**Return.** `GeoStatLMC`.  
**Algorithm / backend.** Use gstat direct/cross variograms and LMC; enforce positive-semidefinite coregionalization before cokriging.  
**Validations.** Variable support, sufficient paired information, LMC admissibility and common CRS.  
**Errors / recovery.** `agrigeostat_error_multivariate` / `agrigeostat_error_lmc` with matrix/eigenvalue diagnostic.  
**Three agronomic examples.**
1. Cokrig soil organic carbon with clay content.
2. Use EC as a secondary variable for salinity mapping.
3. Jointly model P, K and organic matter direct/cross structure.

**Unit tests.** Variable order, cross-pair registry, LMC PSD checks and engine translation.  
**Numerical tests.** Direct/cross variograms and cokriging predictions vs gstat reference within 1e-8 on frozen fixture.  
**Source file.** `R/lmc.R`  
**Imports.** gstat, sf, S7, Matrix, tibble  
**Suggests / optional backend.** none  
**Introduced:** `0.3.0`.  

## 47. `gs_interpolate_multi()`: 0.3.0
**Module:** Multivariate geostatistics  
**Purpose:** Fit cokriging/multivariate geostatistical models under the common grammar.  
**Signature:**
```r
gs_interpolate_multi(data, primary, secondary, method = "cok", variogram = "auto.lmc", engine = "gstat", ...)
```
**Accepted input classes.** Point sf data with primary and one or more secondary numeric variables.  
**Return.** `GeoStatFit`.  
**Algorithm / backend.** Use gstat direct/cross variograms and LMC; enforce positive-semidefinite coregionalization before cokriging.  
**Validations.** Variable support, sufficient paired information, LMC admissibility and common CRS.  
**Errors / recovery.** `agrigeostat_error_multivariate` / `agrigeostat_error_lmc` with matrix/eigenvalue diagnostic.  
**Three agronomic examples.**
1. Cokrig soil organic carbon with clay content.
2. Use EC as a secondary variable for salinity mapping.
3. Jointly model P, K and organic matter direct/cross structure.

**Unit tests.** Variable order, cross-pair registry, LMC PSD checks and engine translation.  
**Numerical tests.** Direct/cross variograms and cokriging predictions vs gstat reference within 1e-8 on frozen fixture.  
**Source file.** `R/cokriging.R`  
**Imports.** gstat, sf, S7, Matrix, tibble  
**Suggests / optional backend.** none  
**Introduced:** `0.3.0`.  

## 48. `gs_indicator()`: 0.3.0
**Module:** Kriging family  
**Purpose:** Prepare and fit multi-threshold indicator kriging.  
**Signature:**
```r
gs_indicator(data, response, thresholds, ordered = TRUE, engine = "gstat", ...)
```
**Accepted input classes.** Point data, thresholds and fitted/automatic variogram components.  
**Return.** `GeoStatFit`.  
**Algorithm / backend.** Indicator/probability routes wrap gstat-compatible constructions; disjunctive kriging is native only after independent formula and simulation validation.  
**Validations.** Strictly ordered thresholds, valid indicator support, bivariate checks for DK, transform compatibility.  
**Errors / recovery.** `agrigeostat_error_kriging_family`; DK refuses unsupported assumptions instead of silently approximating.  
**Three agronomic examples.**
1. Probability soil P is below critical threshold.
2. Indicator map of saline vs non-saline zones.
3. Conditional exceedance probabilities for nitrate contamination.

**Unit tests.** Threshold encoding, monotonic probability post-processing, method-output compatibility.  
**Numerical tests.** Indicator/probability gstat routes within 1e-8; DK benchmark against published/independent reference implementation and Gaussian simulation truth before release.  
**Source file.** `R/indicator.R`  
**Imports.** gstat, S7, stats, sf, stars  
**Suggests / optional backend.** mvtnorm  
**Introduced:** `0.3.0`.  

## 49. `gs_probability()`: 0.3.0
**Module:** Kriging family  
**Purpose:** Fit probability-kriging workflow with explicit threshold semantics.  
**Signature:**
```r
gs_probability(data, response, threshold, engine = "gstat", ...)
```
**Accepted input classes.** Point data, thresholds and fitted/automatic variogram components.  
**Return.** `GeoStatFit`.  
**Algorithm / backend.** Indicator/probability routes wrap gstat-compatible constructions; disjunctive kriging is native only after independent formula and simulation validation.  
**Validations.** Strictly ordered thresholds, valid indicator support, bivariate checks for DK, transform compatibility.  
**Errors / recovery.** `agrigeostat_error_kriging_family`; DK refuses unsupported assumptions instead of silently approximating.  
**Three agronomic examples.**
1. Probability soil P is below critical threshold.
2. Indicator map of saline vs non-saline zones.
3. Conditional exceedance probabilities for nitrate contamination.

**Unit tests.** Threshold encoding, monotonic probability post-processing, method-output compatibility.  
**Numerical tests.** Indicator/probability gstat routes within 1e-8; DK benchmark against published/independent reference implementation and Gaussian simulation truth before release.  
**Source file.** `R/probability-kriging.R`  
**Imports.** gstat, S7, stats, sf, stars  
**Suggests / optional backend.** mvtnorm  
**Introduced:** `0.3.0`.  

## 50. `gs_disjunctive()`: 0.3.0
**Module:** Kriging family  
**Purpose:** Fit the native disjunctive-kriging gap implementation.  
**Signature:**
```r
gs_disjunctive(data, response, thresholds, n_hermite = 20L, check_bivariate = TRUE, ...)
```
**Accepted input classes.** Point data, thresholds and fitted/automatic variogram components.  
**Return.** `GeoStatFit`.  
**Algorithm / backend.** Indicator/probability routes wrap gstat-compatible constructions; disjunctive kriging is native only after independent formula and simulation validation.  
**Validations.** Strictly ordered thresholds, valid indicator support, bivariate checks for DK, transform compatibility.  
**Errors / recovery.** `agrigeostat_error_kriging_family`; DK refuses unsupported assumptions instead of silently approximating.  
**Three agronomic examples.**
1. Probability soil P is below critical threshold.
2. Indicator map of saline vs non-saline zones.
3. Conditional exceedance probabilities for nitrate contamination.

**Unit tests.** Threshold encoding, monotonic probability post-processing, method-output compatibility.  
**Numerical tests.** Indicator/probability gstat routes within 1e-8; DK benchmark against published/independent reference implementation and Gaussian simulation truth before release.  
**Source file.** `R/disjunctive.R`  
**Imports.** gstat, S7, stats, sf, stars  
**Suggests / optional backend.** mvtnorm  
**Introduced:** `0.3.0`.  

## 51. `gs_check_bivariate()`: 0.3.0
**Module:** Kriging family  
**Purpose:** Diagnose the bivariate-Gaussian assumption used by disjunctive kriging.  
**Signature:**
```r
gs_check_bivariate(object, pairs = NULL, simulations = 999L, seed = NULL)
```
**Accepted input classes.** Point data, thresholds and fitted/automatic variogram components.  
**Return.** `GeoStatDiagnostics`.  
**Algorithm / backend.** Indicator/probability routes wrap gstat-compatible constructions; disjunctive kriging is native only after independent formula and simulation validation.  
**Validations.** Strictly ordered thresholds, valid indicator support, bivariate checks for DK, transform compatibility.  
**Errors / recovery.** `agrigeostat_error_kriging_family`; DK refuses unsupported assumptions instead of silently approximating.  
**Three agronomic examples.**
1. Probability soil P is below critical threshold.
2. Indicator map of saline vs non-saline zones.
3. Conditional exceedance probabilities for nitrate contamination.

**Unit tests.** Threshold encoding, monotonic probability post-processing, method-output compatibility.  
**Numerical tests.** Indicator/probability gstat routes within 1e-8; DK benchmark against published/independent reference implementation and Gaussian simulation truth before release.  
**Source file.** `R/disjunctive-diagnostics.R`  
**Imports.** gstat, S7, stats, sf, stars  
**Suggests / optional backend.** mvtnorm  
**Introduced:** `0.3.0`.  

## 52. `geom_3d()`: 0.4.0
**Module:** 3D geostatistics  
**Purpose:** Declare vertical-axis convention and horizontal/vertical unit scaling.  
**Signature:**
```r
geom_3d(z, z_sign = c("down","up"), z_units = NULL, z_scale = NULL)
```
**Accepted input classes.** sf POINT Z or sf/data.frame plus explicit z column and GeometrySpec; voxel grids as stars x-y-z.  
**Return.** `GeometrySpec`.  
**Algorithm / backend.** Normalize z to horizontal units/sign, map directions to gstat alpha/beta and safe anisotropy parameters, predict chunked voxels and preserve inverse z convention.  
**Validations.** Explicit z sign/units mandatory; no silent cm-to-m mixing; roll nonzero blocked unless allow_roll=TRUE; monotone depth supports for spline route.  
**Errors / recovery.** `agrigeostat_error_3d`; messages state z convention and unit mismatch. Nonzero roll warning cites gstat/GSLIB documentation issue.  
**Three agronomic examples.**
1. 3D soil organic-carbon mapping to 1.5 m.
2. Vertical salinity mapping under drip irrigation.
3. 3D soil-compaction resistance by depth.

**Unit tests.** z sign/unit conversion, alpha/beta translation, safe anisotropy construction, voxel dimension metadata and NetCDF metadata.  
**Numerical tests.** Hand-written gstat 3D variograms/predictions equal wrapper within 1e-8; z-scale round-trip 1e-12; spline horizon-area conservation tolerance 1e-8.  
**Source file.** `R/geometry-3d.R`  
**Imports.** gstat, sf, stars, units, S7, stats  
**Suggests / optional backend.** aqp, ncdf4  
**Introduced:** `0.4.0`.  

## 53. `dirs_3d()`: 0.4.0
**Module:** 3D geostatistics  
**Purpose:** Declare 3D directional variogram sets.  
**Signature:**
```r
dirs_3d(azimuth, dip, tol_hor = NULL, tol_ver = NULL)
```
**Accepted input classes.** sf POINT Z or sf/data.frame plus explicit z column and GeometrySpec; voxel grids as stars x-y-z.  
**Return.** `Direction3DSpec`.  
**Algorithm / backend.** Normalize z to horizontal units/sign, map directions to gstat alpha/beta and safe anisotropy parameters, predict chunked voxels and preserve inverse z convention.  
**Validations.** Explicit z sign/units mandatory; no silent cm-to-m mixing; roll nonzero blocked unless allow_roll=TRUE; monotone depth supports for spline route.  
**Errors / recovery.** `agrigeostat_error_3d`; messages state z convention and unit mismatch. Nonzero roll warning cites gstat/GSLIB documentation issue.  
**Three agronomic examples.**
1. 3D soil organic-carbon mapping to 1.5 m.
2. Vertical salinity mapping under drip irrigation.
3. 3D soil-compaction resistance by depth.

**Unit tests.** z sign/unit conversion, alpha/beta translation, safe anisotropy construction, voxel dimension metadata and NetCDF metadata.  
**Numerical tests.** Hand-written gstat 3D variograms/predictions equal wrapper within 1e-8; z-scale round-trip 1e-12; spline horizon-area conservation tolerance 1e-8.  
**Source file.** `R/directions-3d.R`  
**Imports.** gstat, sf, stars, units, S7, stats  
**Suggests / optional backend.** aqp, ncdf4  
**Introduced:** `0.4.0`.  

## 54. `aniso_3d()`: 0.4.0
**Module:** 3D geostatistics  
**Purpose:** Declare safe 3D geometric anisotropy and explicitly gate nonzero roll.  
**Signature:**
```r
aniso_3d(azimuth = 0, dip = 0, roll = 0, ratio_h = 1, ratio_v = 1, allow_roll = FALSE)
```
**Accepted input classes.** sf POINT Z or sf/data.frame plus explicit z column and GeometrySpec; voxel grids as stars x-y-z.  
**Return.** `Anisotropy3DSpec`.  
**Algorithm / backend.** Normalize z to horizontal units/sign, map directions to gstat alpha/beta and safe anisotropy parameters, predict chunked voxels and preserve inverse z convention.  
**Validations.** Explicit z sign/units mandatory; no silent cm-to-m mixing; roll nonzero blocked unless allow_roll=TRUE; monotone depth supports for spline route.  
**Errors / recovery.** `agrigeostat_error_3d`; messages state z convention and unit mismatch. Nonzero roll warning cites gstat/GSLIB documentation issue.  
**Three agronomic examples.**
1. 3D soil organic-carbon mapping to 1.5 m.
2. Vertical salinity mapping under drip irrigation.
3. 3D soil-compaction resistance by depth.

**Unit tests.** z sign/unit conversion, alpha/beta translation, safe anisotropy construction, voxel dimension metadata and NetCDF metadata.  
**Numerical tests.** Hand-written gstat 3D variograms/predictions equal wrapper within 1e-8; z-scale round-trip 1e-12; spline horizon-area conservation tolerance 1e-8.  
**Source file.** `R/anisotropy-3d.R`  
**Imports.** gstat, sf, stars, units, S7, stats  
**Suggests / optional backend.** aqp, ncdf4  
**Introduced:** `0.4.0`.  

## 55. `depth_function()`: 0.4.0
**Module:** 3D geostatistics  
**Purpose:** Declare a 2.5D soil-depth standardization/prediction route.  
**Signature:**
```r
depth_function(depths, method = c("equal_area_spline","layerwise"), extrapolate = FALSE)
```
**Accepted input classes.** sf POINT Z or sf/data.frame plus explicit z column and GeometrySpec; voxel grids as stars x-y-z.  
**Return.** `GeometrySpec`.  
**Algorithm / backend.** Normalize z to horizontal units/sign, map directions to gstat alpha/beta and safe anisotropy parameters, predict chunked voxels and preserve inverse z convention.  
**Validations.** Explicit z sign/units mandatory; no silent cm-to-m mixing; roll nonzero blocked unless allow_roll=TRUE; monotone depth supports for spline route.  
**Errors / recovery.** `agrigeostat_error_3d`; messages state z convention and unit mismatch. Nonzero roll warning cites gstat/GSLIB documentation issue.  
**Three agronomic examples.**
1. 3D soil organic-carbon mapping to 1.5 m.
2. Vertical salinity mapping under drip irrigation.
3. 3D soil-compaction resistance by depth.

**Unit tests.** z sign/unit conversion, alpha/beta translation, safe anisotropy construction, voxel dimension metadata and NetCDF metadata.  
**Numerical tests.** Hand-written gstat 3D variograms/predictions equal wrapper within 1e-8; z-scale round-trip 1e-12; spline horizon-area conservation tolerance 1e-8.  
**Source file.** `R/depth-function.R`  
**Imports.** gstat, sf, stars, units, S7, stats  
**Suggests / optional backend.** aqp, ncdf4  
**Introduced:** `0.4.0`.  

## 56. `gs_depth_standardise()`: 0.4.0
**Module:** 3D geostatistics  
**Purpose:** Convert horizon observations to standard depth supports.  
**Signature:**
```r
gs_depth_standardise(data, top, bottom, response, depths, id, method = "equal_area_spline", ...)
```
**Accepted input classes.** sf POINT Z or sf/data.frame plus explicit z column and GeometrySpec; voxel grids as stars x-y-z.  
**Return.** `sf/tibble`.  
**Algorithm / backend.** Normalize z to horizontal units/sign, map directions to gstat alpha/beta and safe anisotropy parameters, predict chunked voxels and preserve inverse z convention.  
**Validations.** Explicit z sign/units mandatory; no silent cm-to-m mixing; roll nonzero blocked unless allow_roll=TRUE; monotone depth supports for spline route.  
**Errors / recovery.** `agrigeostat_error_3d`; messages state z convention and unit mismatch. Nonzero roll warning cites gstat/GSLIB documentation issue.  
**Three agronomic examples.**
1. 3D soil organic-carbon mapping to 1.5 m.
2. Vertical salinity mapping under drip irrigation.
3. 3D soil-compaction resistance by depth.

**Unit tests.** z sign/unit conversion, alpha/beta translation, safe anisotropy construction, voxel dimension metadata and NetCDF metadata.  
**Numerical tests.** Hand-written gstat 3D variograms/predictions equal wrapper within 1e-8; z-scale round-trip 1e-12; spline horizon-area conservation tolerance 1e-8.  
**Source file.** `R/depth-standardise.R`  
**Imports.** gstat, sf, stars, units, S7, stats  
**Suggests / optional backend.** aqp, ncdf4  
**Introduced:** `0.4.0`.  

## 57. `gs_validate_3d()`: 0.4.0
**Module:** 3D geostatistics  
**Purpose:** Audit z sign, z units, duplicated xyz positions and vertical support.  
**Signature:**
```r
gs_validate_3d(data, geometry, check_duplicates = TRUE, check_units = TRUE)
```
**Accepted input classes.** sf POINT Z or sf/data.frame plus explicit z column and GeometrySpec; voxel grids as stars x-y-z.  
**Return.** `GeoStatDiagnostics`.  
**Algorithm / backend.** Normalize z to horizontal units/sign, map directions to gstat alpha/beta and safe anisotropy parameters, predict chunked voxels and preserve inverse z convention.  
**Validations.** Explicit z sign/units mandatory; no silent cm-to-m mixing; roll nonzero blocked unless allow_roll=TRUE; monotone depth supports for spline route.  
**Errors / recovery.** `agrigeostat_error_3d`; messages state z convention and unit mismatch. Nonzero roll warning cites gstat/GSLIB documentation issue.  
**Three agronomic examples.**
1. 3D soil organic-carbon mapping to 1.5 m.
2. Vertical salinity mapping under drip irrigation.
3. 3D soil-compaction resistance by depth.

**Unit tests.** z sign/unit conversion, alpha/beta translation, safe anisotropy construction, voxel dimension metadata and NetCDF metadata.  
**Numerical tests.** Hand-written gstat 3D variograms/predictions equal wrapper within 1e-8; z-scale round-trip 1e-12; spline horizon-area conservation tolerance 1e-8.  
**Source file.** `R/validate-3d.R`  
**Imports.** gstat, sf, stars, units, S7, stats  
**Suggests / optional backend.** aqp, ncdf4  
**Introduced:** `0.4.0`.  

## 58. `gs_voxel_grid()`: 0.4.0
**Module:** 3D geostatistics  
**Purpose:** Construct a stars x-y-z prediction cube.  
**Signature:**
```r
gs_voxel_grid(data, resolution = NULL, nx = NULL, ny = NULL, z, mask = NULL, chunk = NULL)
```
**Accepted input classes.** sf POINT Z or sf/data.frame plus explicit z column and GeometrySpec; voxel grids as stars x-y-z.  
**Return.** `stars`.  
**Algorithm / backend.** Normalize z to horizontal units/sign, map directions to gstat alpha/beta and safe anisotropy parameters, predict chunked voxels and preserve inverse z convention.  
**Validations.** Explicit z sign/units mandatory; no silent cm-to-m mixing; roll nonzero blocked unless allow_roll=TRUE; monotone depth supports for spline route.  
**Errors / recovery.** `agrigeostat_error_3d`; messages state z convention and unit mismatch. Nonzero roll warning cites gstat/GSLIB documentation issue.  
**Three agronomic examples.**
1. 3D soil organic-carbon mapping to 1.5 m.
2. Vertical salinity mapping under drip irrigation.
3. 3D soil-compaction resistance by depth.

**Unit tests.** z sign/unit conversion, alpha/beta translation, safe anisotropy construction, voxel dimension metadata and NetCDF metadata.  
**Numerical tests.** Hand-written gstat 3D variograms/predictions equal wrapper within 1e-8; z-scale round-trip 1e-12; spline horizon-area conservation tolerance 1e-8.  
**Source file.** `R/voxel-grid.R`  
**Imports.** gstat, sf, stars, units, S7, stats  
**Suggests / optional backend.** aqp, ncdf4  
**Introduced:** `0.4.0`.  

## 59. `gs_slice()`: 0.4.0
**Module:** 3D geostatistics  
**Purpose:** Extract horizontal slices from voxel products.  
**Signature:**
```r
gs_slice(voxel, depth = NULL, elevation = NULL, tolerance = NULL)
```
**Accepted input classes.** sf POINT Z or sf/data.frame plus explicit z column and GeometrySpec; voxel grids as stars x-y-z.  
**Return.** `GeoStatSurface/stars`.  
**Algorithm / backend.** Normalize z to horizontal units/sign, map directions to gstat alpha/beta and safe anisotropy parameters, predict chunked voxels and preserve inverse z convention.  
**Validations.** Explicit z sign/units mandatory; no silent cm-to-m mixing; roll nonzero blocked unless allow_roll=TRUE; monotone depth supports for spline route.  
**Errors / recovery.** `agrigeostat_error_3d`; messages state z convention and unit mismatch. Nonzero roll warning cites gstat/GSLIB documentation issue.  
**Three agronomic examples.**
1. 3D soil organic-carbon mapping to 1.5 m.
2. Vertical salinity mapping under drip irrigation.
3. 3D soil-compaction resistance by depth.

**Unit tests.** z sign/unit conversion, alpha/beta translation, safe anisotropy construction, voxel dimension metadata and NetCDF metadata.  
**Numerical tests.** Hand-written gstat 3D variograms/predictions equal wrapper within 1e-8; z-scale round-trip 1e-12; spline horizon-area conservation tolerance 1e-8.  
**Source file.** `R/voxel-slice.R`  
**Imports.** gstat, sf, stars, units, S7, stats  
**Suggests / optional backend.** aqp, ncdf4  
**Introduced:** `0.4.0`.  

## 60. `gs_section()`: 0.4.0
**Module:** 3D geostatistics  
**Purpose:** Extract a vertical section/curtain from a voxel cube.  
**Signature:**
```r
gs_section(voxel, line = NULL, orientation = c("NS","EW"), at = NULL, width = 0)
```
**Accepted input classes.** sf POINT Z or sf/data.frame plus explicit z column and GeometrySpec; voxel grids as stars x-y-z.  
**Return.** `stars/tibble`.  
**Algorithm / backend.** Normalize z to horizontal units/sign, map directions to gstat alpha/beta and safe anisotropy parameters, predict chunked voxels and preserve inverse z convention.  
**Validations.** Explicit z sign/units mandatory; no silent cm-to-m mixing; roll nonzero blocked unless allow_roll=TRUE; monotone depth supports for spline route.  
**Errors / recovery.** `agrigeostat_error_3d`; messages state z convention and unit mismatch. Nonzero roll warning cites gstat/GSLIB documentation issue.  
**Three agronomic examples.**
1. 3D soil organic-carbon mapping to 1.5 m.
2. Vertical salinity mapping under drip irrigation.
3. 3D soil-compaction resistance by depth.

**Unit tests.** z sign/unit conversion, alpha/beta translation, safe anisotropy construction, voxel dimension metadata and NetCDF metadata.  
**Numerical tests.** Hand-written gstat 3D variograms/predictions equal wrapper within 1e-8; z-scale round-trip 1e-12; spline horizon-area conservation tolerance 1e-8.  
**Source file.** `R/voxel-section.R`  
**Imports.** gstat, sf, stars, units, S7, stats  
**Suggests / optional backend.** aqp, ncdf4  
**Introduced:** `0.4.0`.  

## 61. `gs_write_ncdf()`: 0.4.0
**Module:** 3D geostatistics  
**Purpose:** Write CF-aware NetCDF with preserved x-y-z units and provenance.  
**Signature:**
```r
gs_write_ncdf(voxel, path, variable = "prediction", compression = 4L, overwrite = FALSE)
```
**Accepted input classes.** sf POINT Z or sf/data.frame plus explicit z column and GeometrySpec; voxel grids as stars x-y-z.  
**Return.** `path invisibly`.  
**Algorithm / backend.** Normalize z to horizontal units/sign, map directions to gstat alpha/beta and safe anisotropy parameters, predict chunked voxels and preserve inverse z convention.  
**Validations.** Explicit z sign/units mandatory; no silent cm-to-m mixing; roll nonzero blocked unless allow_roll=TRUE; monotone depth supports for spline route.  
**Errors / recovery.** `agrigeostat_error_3d`; messages state z convention and unit mismatch. Nonzero roll warning cites gstat/GSLIB documentation issue.  
**Three agronomic examples.**
1. 3D soil organic-carbon mapping to 1.5 m.
2. Vertical salinity mapping under drip irrigation.
3. 3D soil-compaction resistance by depth.

**Unit tests.** z sign/unit conversion, alpha/beta translation, safe anisotropy construction, voxel dimension metadata and NetCDF metadata.  
**Numerical tests.** Hand-written gstat 3D variograms/predictions equal wrapper within 1e-8; z-scale round-trip 1e-12; spline horizon-area conservation tolerance 1e-8.  
**Source file.** `R/netcdf.R`  
**Imports.** gstat, sf, stars, units, S7, stats  
**Suggests / optional backend.** aqp, ncdf4  
**Introduced:** `0.4.0`.  

## 62. `st_spec()`: 0.5.0
**Module:** Spatiotemporal  
**Purpose:** Declare the temporal axis and space-time geometry.  
**Signature:**
```r
st_spec(time, units = NULL, regular = NULL, geometry = geom_2d())
```
**Accepted input classes.** sftime/sf+time/stars x-y-t; later x-y-z-t where backend permits.  
**Return.** `STSpec`.  
**Algorithm / backend.** Translate canonical STSpec/STCovSpec to gstat variogramST/vgmST/fit.StVariogram/krigeST semantics.  
**Validations.** Time class/units, spatial CRS, covariance-family required fields, positive st anisotropy, no duplicated space-time keys unless explicitly aggregated.  
**Errors / recovery.** `agrigeostat_error_st`; convergence diagnostics retained from optimization backend.  
**Three agronomic examples.**
1. Soil moisture across field and dates.
2. Electrical conductivity monitoring under irrigation.
3. Spatiotemporal pest-density interpolation.

**Unit tests.** Time-unit conversion, covariance-spec translation, grid dimensions and local-neighborhood handling.  
**Numerical tests.** Empirical ST variogram, fitted model and predictions vs direct gstat examples within 1e-7; metric anisotropy unit conversion 1e-10.  
**Source file.** `R/st-spec.R`  
**Imports.** gstat, sf, stars, S7, units, stats  
**Suggests / optional backend.** sftime, spacetime  
**Introduced:** `0.5.0`.  

## 63. `st_cov()`: 0.5.0
**Module:** Spatiotemporal  
**Purpose:** Canonical specification for supported gstat space-time covariance families.  
**Signature:**
```r
st_cov(model = c("separable","product_sum","metric","sum_metric","simple_sum_metric"), space, time = NULL, joint = NULL, sill = NULL, nugget = NULL, st_ani = NULL, k = NULL)
```
**Accepted input classes.** sftime/sf+time/stars x-y-t; later x-y-z-t where backend permits.  
**Return.** `STCovSpec`.  
**Algorithm / backend.** Translate canonical STSpec/STCovSpec to gstat variogramST/vgmST/fit.StVariogram/krigeST semantics.  
**Validations.** Time class/units, spatial CRS, covariance-family required fields, positive st anisotropy, no duplicated space-time keys unless explicitly aggregated.  
**Errors / recovery.** `agrigeostat_error_st`; convergence diagnostics retained from optimization backend.  
**Three agronomic examples.**
1. Soil moisture across field and dates.
2. Electrical conductivity monitoring under irrigation.
3. Spatiotemporal pest-density interpolation.

**Unit tests.** Time-unit conversion, covariance-spec translation, grid dimensions and local-neighborhood handling.  
**Numerical tests.** Empirical ST variogram, fitted model and predictions vs direct gstat examples within 1e-7; metric anisotropy unit conversion 1e-10.  
**Source file.** `R/st-covariance.R`  
**Imports.** gstat, sf, stars, S7, units, stats  
**Suggests / optional backend.** sftime, spacetime  
**Introduced:** `0.5.0`.  

## 64. `gs_variogram_st()`: 0.5.0
**Module:** Spatiotemporal  
**Purpose:** Estimate empirical space-time variogram surfaces.  
**Signature:**
```r
gs_variogram_st(data, response, st, spatial_lags = NULL, temporal_lags = NULL, cutoff = NULL, ...)
```
**Accepted input classes.** sftime/sf+time/stars x-y-t; later x-y-z-t where backend permits.  
**Return.** `GeoStatVariogramST`.  
**Algorithm / backend.** Translate canonical STSpec/STCovSpec to gstat variogramST/vgmST/fit.StVariogram/krigeST semantics.  
**Validations.** Time class/units, spatial CRS, covariance-family required fields, positive st anisotropy, no duplicated space-time keys unless explicitly aggregated.  
**Errors / recovery.** `agrigeostat_error_st`; convergence diagnostics retained from optimization backend.  
**Three agronomic examples.**
1. Soil moisture across field and dates.
2. Electrical conductivity monitoring under irrigation.
3. Spatiotemporal pest-density interpolation.

**Unit tests.** Time-unit conversion, covariance-spec translation, grid dimensions and local-neighborhood handling.  
**Numerical tests.** Empirical ST variogram, fitted model and predictions vs direct gstat examples within 1e-7; metric anisotropy unit conversion 1e-10.  
**Source file.** `R/variogram-st.R`  
**Imports.** gstat, sf, stars, S7, units, stats  
**Suggests / optional backend.** sftime, spacetime  
**Introduced:** `0.5.0`.  

## 65. `gs_fit_st()`: 0.5.0
**Module:** Spatiotemporal  
**Purpose:** Fit space-time covariance parameters through a registered engine.  
**Signature:**
```r
gs_fit_st(spec, empirical = NULL, engine = "gstat-st", fit_method = 6L, bounds = NULL, ...)
```
**Accepted input classes.** sftime/sf+time/stars x-y-t; later x-y-z-t where backend permits.  
**Return.** `GeoStatFit`.  
**Algorithm / backend.** Translate canonical STSpec/STCovSpec to gstat variogramST/vgmST/fit.StVariogram/krigeST semantics.  
**Validations.** Time class/units, spatial CRS, covariance-family required fields, positive st anisotropy, no duplicated space-time keys unless explicitly aggregated.  
**Errors / recovery.** `agrigeostat_error_st`; convergence diagnostics retained from optimization backend.  
**Three agronomic examples.**
1. Soil moisture across field and dates.
2. Electrical conductivity monitoring under irrigation.
3. Spatiotemporal pest-density interpolation.

**Unit tests.** Time-unit conversion, covariance-spec translation, grid dimensions and local-neighborhood handling.  
**Numerical tests.** Empirical ST variogram, fitted model and predictions vs direct gstat examples within 1e-7; metric anisotropy unit conversion 1e-10.  
**Source file.** `R/fit-st.R`  
**Imports.** gstat, sf, stars, S7, units, stats  
**Suggests / optional backend.** sftime, spacetime  
**Introduced:** `0.5.0`.  

## 66. `gs_predict_st()`: 0.5.0
**Module:** Spatiotemporal  
**Purpose:** Predict on x-y-t or x-y-z-t supports.  
**Signature:**
```r
gs_predict_st(object, newdata, type = c("prediction","se"), neighborhood = NULL, chunk_size = NULL, ...)
```
**Accepted input classes.** sftime/sf+time/stars x-y-t; later x-y-z-t where backend permits.  
**Return.** `stars/GeoStatSurface`.  
**Algorithm / backend.** Translate canonical STSpec/STCovSpec to gstat variogramST/vgmST/fit.StVariogram/krigeST semantics.  
**Validations.** Time class/units, spatial CRS, covariance-family required fields, positive st anisotropy, no duplicated space-time keys unless explicitly aggregated.  
**Errors / recovery.** `agrigeostat_error_st`; convergence diagnostics retained from optimization backend.  
**Three agronomic examples.**
1. Soil moisture across field and dates.
2. Electrical conductivity monitoring under irrigation.
3. Spatiotemporal pest-density interpolation.

**Unit tests.** Time-unit conversion, covariance-spec translation, grid dimensions and local-neighborhood handling.  
**Numerical tests.** Empirical ST variogram, fitted model and predictions vs direct gstat examples within 1e-7; metric anisotropy unit conversion 1e-10.  
**Source file.** `R/predict-st.R`  
**Imports.** gstat, sf, stars, S7, units, stats  
**Suggests / optional backend.** sftime, spacetime  
**Introduced:** `0.5.0`.  

## 67. `gs_temporal_grid()`: 0.5.0
**Module:** Spatiotemporal  
**Purpose:** Build a stars prediction grid with explicit time dimension.  
**Signature:**
```r
gs_temporal_grid(data, times, spatial_grid = NULL, geometry = NULL)
```
**Accepted input classes.** sftime/sf+time/stars x-y-t; later x-y-z-t where backend permits.  
**Return.** `stars`.  
**Algorithm / backend.** Translate canonical STSpec/STCovSpec to gstat variogramST/vgmST/fit.StVariogram/krigeST semantics.  
**Validations.** Time class/units, spatial CRS, covariance-family required fields, positive st anisotropy, no duplicated space-time keys unless explicitly aggregated.  
**Errors / recovery.** `agrigeostat_error_st`; convergence diagnostics retained from optimization backend.  
**Three agronomic examples.**
1. Soil moisture across field and dates.
2. Electrical conductivity monitoring under irrigation.
3. Spatiotemporal pest-density interpolation.

**Unit tests.** Time-unit conversion, covariance-spec translation, grid dimensions and local-neighborhood handling.  
**Numerical tests.** Empirical ST variogram, fitted model and predictions vs direct gstat examples within 1e-7; metric anisotropy unit conversion 1e-10.  
**Source file.** `R/temporal-grid.R`  
**Imports.** gstat, sf, stars, S7, units, stats  
**Suggests / optional backend.** sftime, spacetime  
**Introduced:** `0.5.0`.  

## 68. `spcv_blocks()`: 0.6.0
**Module:** Spatial resampling  
**Purpose:** Declare blocked spatial cross-validation.  
**Signature:**
```r
spcv_blocks(size = NULL, k = NULL, reps = 1L, buffer = 0)
```
**Accepted input classes.** Numeric spatial/space-time CV parameters consumed by gs_cv or ML/Bayesian modules.  
**Return.** `SpatialCVSpec`.  
**Algorithm / backend.** Create immutable resampling specifications; execution delegated to package code or established resampling backends.  
**Validations.** Positive sizes/radii; feasible k; no empty test fold; optional buffer must not remove all training data.  
**Errors / recovery.** `agrigeostat_error_resampling` with fold-size diagnostics.  
**Three agronomic examples.**
1. Block CV for soil carbon.
2. Buffered CV for yield mapping.
3. Leave-location-and-time-out CV for moisture sensors.

**Unit tests.** Fold non-overlap rules, seed reproducibility, buffer exclusion.  
**Numerical tests.** Frozen coordinate fixtures produce exactly expected fold memberships for deterministic seeds.  
**Source file.** `R/spcv.R`  
**Imports.** S7, sf, stats, rlang  
**Suggests / optional backend.** sperrorest, CAST  
**Introduced:** `0.6.0`.  

## 69. `spcv_kmeans()`: 0.6.0
**Module:** Spatial resampling  
**Purpose:** Declare coordinate-cluster spatial CV.  
**Signature:**
```r
spcv_kmeans(k = 5L, reps = 1L, scale = TRUE)
```
**Accepted input classes.** Numeric spatial/space-time CV parameters consumed by gs_cv or ML/Bayesian modules.  
**Return.** `SpatialCVSpec`.  
**Algorithm / backend.** Create immutable resampling specifications; execution delegated to package code or established resampling backends.  
**Validations.** Positive sizes/radii; feasible k; no empty test fold; optional buffer must not remove all training data.  
**Errors / recovery.** `agrigeostat_error_resampling` with fold-size diagnostics.  
**Three agronomic examples.**
1. Block CV for soil carbon.
2. Buffered CV for yield mapping.
3. Leave-location-and-time-out CV for moisture sensors.

**Unit tests.** Fold non-overlap rules, seed reproducibility, buffer exclusion.  
**Numerical tests.** Frozen coordinate fixtures produce exactly expected fold memberships for deterministic seeds.  
**Source file.** `R/spcv.R`  
**Imports.** S7, sf, stats, rlang  
**Suggests / optional backend.** sperrorest, CAST  
**Introduced:** `0.6.0`.  

## 70. `spcv_buffer()`: 0.6.0
**Module:** Spatial resampling  
**Purpose:** Declare buffered leave-location-out validation.  
**Signature:**
```r
spcv_buffer(radius, reps = NULL, leave_one = TRUE)
```
**Accepted input classes.** Numeric spatial/space-time CV parameters consumed by gs_cv or ML/Bayesian modules.  
**Return.** `SpatialCVSpec`.  
**Algorithm / backend.** Create immutable resampling specifications; execution delegated to package code or established resampling backends.  
**Validations.** Positive sizes/radii; feasible k; no empty test fold; optional buffer must not remove all training data.  
**Errors / recovery.** `agrigeostat_error_resampling` with fold-size diagnostics.  
**Three agronomic examples.**
1. Block CV for soil carbon.
2. Buffered CV for yield mapping.
3. Leave-location-and-time-out CV for moisture sensors.

**Unit tests.** Fold non-overlap rules, seed reproducibility, buffer exclusion.  
**Numerical tests.** Frozen coordinate fixtures produce exactly expected fold memberships for deterministic seeds.  
**Source file.** `R/spcv.R`  
**Imports.** S7, sf, stats, rlang  
**Suggests / optional backend.** sperrorest, CAST  
**Introduced:** `0.6.0`.  

## 71. `spcv_ltlo()`: 0.6.0
**Module:** Spatial resampling  
**Purpose:** Declare leave-time-location-out validation.  
**Signature:**
```r
spcv_ltlo(space_group = NULL, time_group = NULL, buffer_space = 0, buffer_time = 0)
```
**Accepted input classes.** Numeric spatial/space-time CV parameters consumed by gs_cv or ML/Bayesian modules.  
**Return.** `SpatialCVSpec`.  
**Algorithm / backend.** Create immutable resampling specifications; execution delegated to package code or established resampling backends.  
**Validations.** Positive sizes/radii; feasible k; no empty test fold; optional buffer must not remove all training data.  
**Errors / recovery.** `agrigeostat_error_resampling` with fold-size diagnostics.  
**Three agronomic examples.**
1. Block CV for soil carbon.
2. Buffered CV for yield mapping.
3. Leave-location-and-time-out CV for moisture sensors.

**Unit tests.** Fold non-overlap rules, seed reproducibility, buffer exclusion.  
**Numerical tests.** Frozen coordinate fixtures produce exactly expected fold memberships for deterministic seeds.  
**Source file.** `R/spcv.R`  
**Imports.** S7, sf, stats, rlang  
**Suggests / optional backend.** sperrorest, CAST  
**Introduced:** `0.6.0`.  

## 72. `gs_simulate()`: 0.6.0
**Module:** Simulation & uncertainty  
**Purpose:** Generate conditional or unconditional spatial/space-time simulations.  
**Signature:**
```r
gs_simulate(object, newdata, nsim = 100L, conditional = TRUE, engine = NULL, seed = NULL, ...)
```
**Accepted input classes.** Fitted geostatistical objects, prediction support and simulation/resampling settings.  
**Return.** `GeoStatSimulation`.  
**Algorithm / backend.** Use gstat conditional simulation by default; bootstrap refits canonical spec; uncertainty summaries never mix conditional SE with posterior/simulation intervals without labels.  
**Validations.** nsim/n positive; seed recorded; simulation-compatible engine; memory estimate for grids/voxels.  
**Errors / recovery.** `agrigeostat_error_simulation`, `agrigeostat_error_memory`; recommend chunking rather than silently reducing nsim.  
**Three agronomic examples.**
1. Conditional simulations of soil P for risk zoning.
2. Bootstrap interval map for soil carbon.
3. Uncertainty propagation for salinity threshold area.

**Unit tests.** Seed provenance, dimensions, simulation labels, quantile/coverage calculations.  
**Numerical tests.** Small conditional simulations compared to gstat under same engine/version seed; Monte Carlo moments checked against known Gaussian-field truth with simulation-error tolerance.  
**Source file.** `R/simulate.R`  
**Imports.** gstat, S7, stars, sf, stats, tibble  
**Suggests / optional backend.** sperrorest, CAST, future.apply  
**Introduced:** `0.6.0`.  

## 73. `gs_bootstrap()`: 0.6.0
**Module:** Simulation & uncertainty  
**Purpose:** Propagate model/variogram uncertainty through refit-and-predict resampling.  
**Signature:**
```r
gs_bootstrap(object, newdata = NULL, n = 999L, scheme = c("variogram","parametric","spatial_blocks"), level = 0.95, seed = NULL, ...)
```
**Accepted input classes.** Fitted geostatistical objects, prediction support and simulation/resampling settings.  
**Return.** `GeoStatBootstrap`.  
**Algorithm / backend.** Use gstat conditional simulation by default; bootstrap refits canonical spec; uncertainty summaries never mix conditional SE with posterior/simulation intervals without labels.  
**Validations.** nsim/n positive; seed recorded; simulation-compatible engine; memory estimate for grids/voxels.  
**Errors / recovery.** `agrigeostat_error_simulation`, `agrigeostat_error_memory`; recommend chunking rather than silently reducing nsim.  
**Three agronomic examples.**
1. Conditional simulations of soil P for risk zoning.
2. Bootstrap interval map for soil carbon.
3. Uncertainty propagation for salinity threshold area.

**Unit tests.** Seed provenance, dimensions, simulation labels, quantile/coverage calculations.  
**Numerical tests.** Small conditional simulations compared to gstat under same engine/version seed; Monte Carlo moments checked against known Gaussian-field truth with simulation-error tolerance.  
**Source file.** `R/bootstrap.R`  
**Imports.** gstat, S7, stars, sf, stats, tibble  
**Suggests / optional backend.** sperrorest, CAST, future.apply  
**Introduced:** `0.6.0`.  

## 74. `gs_uncertainty()`: 0.6.0
**Module:** Simulation & uncertainty  
**Purpose:** Standardize uncertainty summaries across frequentist, simulation and later Bayesian engines.  
**Signature:**
```r
gs_uncertainty(object, type = c("se","interval","simulation","coverage"), level = 0.95, ...)
```
**Accepted input classes.** Fitted geostatistical objects, prediction support and simulation/resampling settings.  
**Return.** `GeoStatUncertainty`.  
**Algorithm / backend.** Use gstat conditional simulation by default; bootstrap refits canonical spec; uncertainty summaries never mix conditional SE with posterior/simulation intervals without labels.  
**Validations.** nsim/n positive; seed recorded; simulation-compatible engine; memory estimate for grids/voxels.  
**Errors / recovery.** `agrigeostat_error_simulation`, `agrigeostat_error_memory`; recommend chunking rather than silently reducing nsim.  
**Three agronomic examples.**
1. Conditional simulations of soil P for risk zoning.
2. Bootstrap interval map for soil carbon.
3. Uncertainty propagation for salinity threshold area.

**Unit tests.** Seed provenance, dimensions, simulation labels, quantile/coverage calculations.  
**Numerical tests.** Small conditional simulations compared to gstat under same engine/version seed; Monte Carlo moments checked against known Gaussian-field truth with simulation-error tolerance.  
**Source file.** `R/uncertainty.R`  
**Imports.** gstat, S7, stars, sf, stats, tibble  
**Suggests / optional backend.** sperrorest, CAST, future.apply  
**Introduced:** `0.6.0`.  

## 75. `prior_spec()`: 0.7.0
**Module:** Bayesian  
**Purpose:** Declare engine-neutral prior intent and retain engine translation details.  
**Signature:**
```r
prior_spec(range = NULL, sigma = NULL, nugget = NULL, fixed = NULL, family = NULL, reference = FALSE)
```
**Accepted input classes.** sf/stars data, response/covariates, PriorSpec, optional MeshSpec.  
**Return.** `PriorSpec`.  
**Algorithm / backend.** Translate shared conceptual parameters to backend-specific syntax while preserving the raw fit; no claim of numerical equivalence across fundamentally different Bayesian formulations.  
**Validations.** Priors proper/compatible, mesh feasible, family/response support, engine installed, MCMC diagnostics where relevant.  
**Errors / recovery.** `agrigeostat_error_bayes`; backend installation hints and unsuppressed convergence diagnostics.  
**Three agronomic examples.**
1. INLA-SPDE soil-organic-carbon model with terrain covariates.
2. Bayesian prevalence surface for soil-borne disease.
3. HSGP spatial model for canopy temperature.

**Unit tests.** Prior translation snapshots, family mapping, mesh provenance and output contract.  
**Numerical tests.** Simulation-based calibration/recovery; coverage of credible intervals; MCMC R-hat/ESS thresholds. No false bitwise cross-engine equivalence test.  
**Source file.** `R/prior-spec.R`  
**Imports.** S7, sf, stars, stats, rlang  
**Suggests / optional backend.** INLA, sdmTMB, brms, posterior, loo, spBayes, spTimer  
**Introduced:** `0.7.0`.  

## 76. `mesh_auto()`: 0.7.0
**Module:** Bayesian  
**Purpose:** Construct and document an SPDE mesh proposal.  
**Signature:**
```r
mesh_auto(data, max_edge = NULL, cutoff = NULL, offset = NULL, crs = NULL, strategy = c("conservative","balanced","fast"))
```
**Accepted input classes.** sf/stars data, response/covariates, PriorSpec, optional MeshSpec.  
**Return.** `MeshSpec`.  
**Algorithm / backend.** Translate shared conceptual parameters to backend-specific syntax while preserving the raw fit; no claim of numerical equivalence across fundamentally different Bayesian formulations.  
**Validations.** Priors proper/compatible, mesh feasible, family/response support, engine installed, MCMC diagnostics where relevant.  
**Errors / recovery.** `agrigeostat_error_bayes`; backend installation hints and unsuppressed convergence diagnostics.  
**Three agronomic examples.**
1. INLA-SPDE soil-organic-carbon model with terrain covariates.
2. Bayesian prevalence surface for soil-borne disease.
3. HSGP spatial model for canopy temperature.

**Unit tests.** Prior translation snapshots, family mapping, mesh provenance and output contract.  
**Numerical tests.** Simulation-based calibration/recovery; coverage of credible intervals; MCMC R-hat/ESS thresholds. No false bitwise cross-engine equivalence test.  
**Source file.** `R/mesh.R`  
**Imports.** S7, sf, stars, stats, rlang  
**Suggests / optional backend.** INLA, sdmTMB, brms, posterior, loo, spBayes, spTimer  
**Introduced:** `0.7.0`.  

## 77. `gs_bayes()`: 0.7.0
**Module:** Bayesian  
**Purpose:** Fit model-based Bayesian geostatistics under one high-level contract.  
**Signature:**
```r
gs_bayes(data, response, covariates = NULL, geometry = geom_2d(), engine = c("inla-spde","sdmTMB","brms","spbayes","sptimer"), family = gaussian(), priors = prior_spec(reference = TRUE), mesh = NULL, seed = NULL, ...)
```
**Accepted input classes.** sf/stars data, response/covariates, PriorSpec, optional MeshSpec.  
**Return.** `GeoStatFit`.  
**Algorithm / backend.** Translate shared conceptual parameters to backend-specific syntax while preserving the raw fit; no claim of numerical equivalence across fundamentally different Bayesian formulations.  
**Validations.** Priors proper/compatible, mesh feasible, family/response support, engine installed, MCMC diagnostics where relevant.  
**Errors / recovery.** `agrigeostat_error_bayes`; backend installation hints and unsuppressed convergence diagnostics.  
**Three agronomic examples.**
1. INLA-SPDE soil-organic-carbon model with terrain covariates.
2. Bayesian prevalence surface for soil-borne disease.
3. HSGP spatial model for canopy temperature.

**Unit tests.** Prior translation snapshots, family mapping, mesh provenance and output contract.  
**Numerical tests.** Simulation-based calibration/recovery; coverage of credible intervals; MCMC R-hat/ESS thresholds. No false bitwise cross-engine equivalence test.  
**Source file.** `R/bayes.R`  
**Imports.** S7, sf, stars, stats, rlang  
**Suggests / optional backend.** INLA, sdmTMB, brms, posterior, loo, spBayes, spTimer  
**Introduced:** `0.7.0`.  

## 78. `gs_prior_predictive()`: 0.7.0
**Module:** Bayesian  
**Purpose:** Run prior predictive checks when the backend supports them.  
**Signature:**
```r
gs_prior_predictive(object_or_spec, draws = 500L, seed = NULL, ...)
```
**Accepted input classes.** sf/stars data, response/covariates, PriorSpec, optional MeshSpec.  
**Return.** `GeoStatSimulation`.  
**Algorithm / backend.** Translate shared conceptual parameters to backend-specific syntax while preserving the raw fit; no claim of numerical equivalence across fundamentally different Bayesian formulations.  
**Validations.** Priors proper/compatible, mesh feasible, family/response support, engine installed, MCMC diagnostics where relevant.  
**Errors / recovery.** `agrigeostat_error_bayes`; backend installation hints and unsuppressed convergence diagnostics.  
**Three agronomic examples.**
1. INLA-SPDE soil-organic-carbon model with terrain covariates.
2. Bayesian prevalence surface for soil-borne disease.
3. HSGP spatial model for canopy temperature.

**Unit tests.** Prior translation snapshots, family mapping, mesh provenance and output contract.  
**Numerical tests.** Simulation-based calibration/recovery; coverage of credible intervals; MCMC R-hat/ESS thresholds. No false bitwise cross-engine equivalence test.  
**Source file.** `R/bayes-prior-predictive.R`  
**Imports.** S7, sf, stars, stats, rlang  
**Suggests / optional backend.** INLA, sdmTMB, brms, posterior, loo, spBayes, spTimer  
**Introduced:** `0.7.0`.  

## 79. `gs_posterior_predict()`: 0.7.0
**Module:** Bayesian  
**Purpose:** Return posterior predictive summaries on a common product interface.  
**Signature:**
```r
gs_posterior_predict(object, newdata, draws = NULL, summary = c("mean","median","quantiles"), probs = c(.025,.5,.975), seed = NULL, ...)
```
**Accepted input classes.** sf/stars data, response/covariates, PriorSpec, optional MeshSpec.  
**Return.** `GeoStatSurface/GeoStatSimulation`.  
**Algorithm / backend.** Translate shared conceptual parameters to backend-specific syntax while preserving the raw fit; no claim of numerical equivalence across fundamentally different Bayesian formulations.  
**Validations.** Priors proper/compatible, mesh feasible, family/response support, engine installed, MCMC diagnostics where relevant.  
**Errors / recovery.** `agrigeostat_error_bayes`; backend installation hints and unsuppressed convergence diagnostics.  
**Three agronomic examples.**
1. INLA-SPDE soil-organic-carbon model with terrain covariates.
2. Bayesian prevalence surface for soil-borne disease.
3. HSGP spatial model for canopy temperature.

**Unit tests.** Prior translation snapshots, family mapping, mesh provenance and output contract.  
**Numerical tests.** Simulation-based calibration/recovery; coverage of credible intervals; MCMC R-hat/ESS thresholds. No false bitwise cross-engine equivalence test.  
**Source file.** `R/bayes-predict.R`  
**Imports.** S7, sf, stars, stats, rlang  
**Suggests / optional backend.** INLA, sdmTMB, brms, posterior, loo, spBayes, spTimer  
**Introduced:** `0.7.0`.  

## 80. `gs_pp_check()`: 0.7.0
**Module:** Bayesian  
**Purpose:** Posterior predictive diagnostic interface.  
**Signature:**
```r
gs_pp_check(object, type = c("distribution","residual","spatial","coverage"), ndraws = 100L, ...)
```
**Accepted input classes.** sf/stars data, response/covariates, PriorSpec, optional MeshSpec.  
**Return.** `GeoStatDiagnostics`.  
**Algorithm / backend.** Translate shared conceptual parameters to backend-specific syntax while preserving the raw fit; no claim of numerical equivalence across fundamentally different Bayesian formulations.  
**Validations.** Priors proper/compatible, mesh feasible, family/response support, engine installed, MCMC diagnostics where relevant.  
**Errors / recovery.** `agrigeostat_error_bayes`; backend installation hints and unsuppressed convergence diagnostics.  
**Three agronomic examples.**
1. INLA-SPDE soil-organic-carbon model with terrain covariates.
2. Bayesian prevalence surface for soil-borne disease.
3. HSGP spatial model for canopy temperature.

**Unit tests.** Prior translation snapshots, family mapping, mesh provenance and output contract.  
**Numerical tests.** Simulation-based calibration/recovery; coverage of credible intervals; MCMC R-hat/ESS thresholds. No false bitwise cross-engine equivalence test.  
**Source file.** `R/bayes-diagnostics.R`  
**Imports.** S7, sf, stars, stats, rlang  
**Suggests / optional backend.** INLA, sdmTMB, brms, posterior, loo, spBayes, spTimer  
**Introduced:** `0.7.0`.  

## 81. `gs_loo()`: 0.7.0
**Module:** Bayesian  
**Purpose:** Predictive model comparison for compatible Bayesian engines.  
**Signature:**
```r
gs_loo(..., moment_match = FALSE, reloo = FALSE)
```
**Accepted input classes.** sf/stars data, response/covariates, PriorSpec, optional MeshSpec.  
**Return.** `GeoStatCompare`.  
**Algorithm / backend.** Translate shared conceptual parameters to backend-specific syntax while preserving the raw fit; no claim of numerical equivalence across fundamentally different Bayesian formulations.  
**Validations.** Priors proper/compatible, mesh feasible, family/response support, engine installed, MCMC diagnostics where relevant.  
**Errors / recovery.** `agrigeostat_error_bayes`; backend installation hints and unsuppressed convergence diagnostics.  
**Three agronomic examples.**
1. INLA-SPDE soil-organic-carbon model with terrain covariates.
2. Bayesian prevalence surface for soil-borne disease.
3. HSGP spatial model for canopy temperature.

**Unit tests.** Prior translation snapshots, family mapping, mesh provenance and output contract.  
**Numerical tests.** Simulation-based calibration/recovery; coverage of credible intervals; MCMC R-hat/ESS thresholds. No false bitwise cross-engine equivalence test.  
**Source file.** `R/bayes-compare.R`  
**Imports.** S7, sf, stars, stats, rlang  
**Suggests / optional backend.** INLA, sdmTMB, brms, posterior, loo, spBayes, spTimer  
**Introduced:** `0.7.0`.  

## 82. `gs_bayes_diagnostics()`: 0.7.0
**Module:** Bayesian  
**Purpose:** Collect convergence and sampling diagnostics without suppressing engine warnings.  
**Signature:**
```r
gs_bayes_diagnostics(object, rhat = 1.01, ess_bulk = 400, ess_tail = 400, ...)
```
**Accepted input classes.** sf/stars data, response/covariates, PriorSpec, optional MeshSpec.  
**Return.** `GeoStatDiagnostics`.  
**Algorithm / backend.** Translate shared conceptual parameters to backend-specific syntax while preserving the raw fit; no claim of numerical equivalence across fundamentally different Bayesian formulations.  
**Validations.** Priors proper/compatible, mesh feasible, family/response support, engine installed, MCMC diagnostics where relevant.  
**Errors / recovery.** `agrigeostat_error_bayes`; backend installation hints and unsuppressed convergence diagnostics.  
**Three agronomic examples.**
1. INLA-SPDE soil-organic-carbon model with terrain covariates.
2. Bayesian prevalence surface for soil-borne disease.
3. HSGP spatial model for canopy temperature.

**Unit tests.** Prior translation snapshots, family mapping, mesh provenance and output contract.  
**Numerical tests.** Simulation-based calibration/recovery; coverage of credible intervals; MCMC R-hat/ESS thresholds. No false bitwise cross-engine equivalence test.  
**Source file.** `R/bayes-diagnostics.R`  
**Imports.** S7, sf, stars, stats, rlang  
**Suggests / optional backend.** INLA, sdmTMB, brms, posterior, loo, spBayes, spTimer  
**Introduced:** `0.7.0`.  

## 83. `ml_ranger()`: 0.8.0
**Module:** Geo-ML  
**Purpose:** Declare the default quantile-random-forest learner.  
**Signature:**
```r
ml_ranger(mtry = NULL, min_node_size = NULL, num_trees = 1000L, quantiles = c(.05,.5,.95), importance = "permutation")
```
**Accepted input classes.** Point/pixel covariates with spatial coordinates, MLSpec and spatial resampling spec.  
**Return.** `MLSpec`.  
**Algorithm / backend.** Fit ranger QRF by default, tune only under spatial resampling, optionally cross-fit residuals before kriging; AOA via CAST semantics.  
**Validations.** Predictor availability/types, no target leakage, spatial resampling present for tuning unless user explicitly overrides with warning.  
**Errors / recovery.** `agrigeostat_error_ml`; random CV request for spatial tuning triggers warning/opt-in.  
**Three agronomic examples.**
1. QRF map of soil organic carbon from terrain and imagery.
2. Regression kriging of yield using EC and elevation.
3. AOA map for digital soil prediction beyond sampled covariate space.

**Unit tests.** Learner spec, fold use, residual cross-fitting, prediction column names and AOA masks.  
**Numerical tests.** ranger predictions vs direct engine under same seed/version; spatial-fold metrics recomputed manually; residual-kriging identity tests.  
**Source file.** `R/ml-spec.R`  
**Imports.** S7, sf, stars, stats, tibble  
**Suggests / optional backend.** ranger, CAST, mlr3, DALEX, ingredients  
**Introduced:** `0.8.0`.  

## 84. `gs_ml()`: 0.8.0
**Module:** Geo-ML  
**Purpose:** Fit a spatially validated machine-learning mapping model.  
**Signature:**
```r
gs_ml(data, response, predictors, learner = ml_ranger(), resampling = spcv_blocks(k = 5), seed = NULL, ...)
```
**Accepted input classes.** Point/pixel covariates with spatial coordinates, MLSpec and spatial resampling spec.  
**Return.** `GeoStatFit`.  
**Algorithm / backend.** Fit ranger QRF by default, tune only under spatial resampling, optionally cross-fit residuals before kriging; AOA via CAST semantics.  
**Validations.** Predictor availability/types, no target leakage, spatial resampling present for tuning unless user explicitly overrides with warning.  
**Errors / recovery.** `agrigeostat_error_ml`; random CV request for spatial tuning triggers warning/opt-in.  
**Three agronomic examples.**
1. QRF map of soil organic carbon from terrain and imagery.
2. Regression kriging of yield using EC and elevation.
3. AOA map for digital soil prediction beyond sampled covariate space.

**Unit tests.** Learner spec, fold use, residual cross-fitting, prediction column names and AOA masks.  
**Numerical tests.** ranger predictions vs direct engine under same seed/version; spatial-fold metrics recomputed manually; residual-kriging identity tests.  
**Source file.** `R/ml.R`  
**Imports.** S7, sf, stars, stats, tibble  
**Suggests / optional backend.** ranger, CAST, mlr3, DALEX, ingredients  
**Introduced:** `0.8.0`.  

## 85. `gs_ml_tune()`: 0.8.0
**Module:** Geo-ML  
**Purpose:** Tune ML hyperparameters under spatial resampling rather than random CV.  
**Signature:**
```r
gs_ml_tune(object_or_spec, grid = NULL, metric = "rmse", resampling = NULL, seed = NULL, ...)
```
**Accepted input classes.** Point/pixel covariates with spatial coordinates, MLSpec and spatial resampling spec.  
**Return.** `GeoStatCompare`.  
**Algorithm / backend.** Fit ranger QRF by default, tune only under spatial resampling, optionally cross-fit residuals before kriging; AOA via CAST semantics.  
**Validations.** Predictor availability/types, no target leakage, spatial resampling present for tuning unless user explicitly overrides with warning.  
**Errors / recovery.** `agrigeostat_error_ml`; random CV request for spatial tuning triggers warning/opt-in.  
**Three agronomic examples.**
1. QRF map of soil organic carbon from terrain and imagery.
2. Regression kriging of yield using EC and elevation.
3. AOA map for digital soil prediction beyond sampled covariate space.

**Unit tests.** Learner spec, fold use, residual cross-fitting, prediction column names and AOA masks.  
**Numerical tests.** ranger predictions vs direct engine under same seed/version; spatial-fold metrics recomputed manually; residual-kriging identity tests.  
**Source file.** `R/ml-tune.R`  
**Imports.** S7, sf, stars, stats, tibble  
**Suggests / optional backend.** ranger, CAST, mlr3, DALEX, ingredients  
**Introduced:** `0.8.0`.  

## 86. `gs_residual_kriging()`: 0.8.0
**Module:** Geo-ML  
**Purpose:** Compose regression/ML prediction with kriging of cross-fitted residuals.  
**Signature:**
```r
gs_residual_kriging(ml_fit, variogram = "auto", engine = "gstat", crossfit = TRUE, ...)
```
**Accepted input classes.** Point/pixel covariates with spatial coordinates, MLSpec and spatial resampling spec.  
**Return.** `GeoStatFit`.  
**Algorithm / backend.** Fit ranger QRF by default, tune only under spatial resampling, optionally cross-fit residuals before kriging; AOA via CAST semantics.  
**Validations.** Predictor availability/types, no target leakage, spatial resampling present for tuning unless user explicitly overrides with warning.  
**Errors / recovery.** `agrigeostat_error_ml`; random CV request for spatial tuning triggers warning/opt-in.  
**Three agronomic examples.**
1. QRF map of soil organic carbon from terrain and imagery.
2. Regression kriging of yield using EC and elevation.
3. AOA map for digital soil prediction beyond sampled covariate space.

**Unit tests.** Learner spec, fold use, residual cross-fitting, prediction column names and AOA masks.  
**Numerical tests.** ranger predictions vs direct engine under same seed/version; spatial-fold metrics recomputed manually; residual-kriging identity tests.  
**Source file.** `R/residual-kriging.R`  
**Imports.** S7, sf, stars, stats, tibble  
**Suggests / optional backend.** ranger, CAST, mlr3, DALEX, ingredients  
**Introduced:** `0.8.0`.  

## 87. `gs_aoa()`: 0.8.0
**Module:** Geo-ML  
**Purpose:** Map area of applicability/dissimilarity for prediction covariates.  
**Signature:**
```r
gs_aoa(object, newdata, threshold = NULL, ...)
```
**Accepted input classes.** Point/pixel covariates with spatial coordinates, MLSpec and spatial resampling spec.  
**Return.** `GeoStatSurface`.  
**Algorithm / backend.** Fit ranger QRF by default, tune only under spatial resampling, optionally cross-fit residuals before kriging; AOA via CAST semantics.  
**Validations.** Predictor availability/types, no target leakage, spatial resampling present for tuning unless user explicitly overrides with warning.  
**Errors / recovery.** `agrigeostat_error_ml`; random CV request for spatial tuning triggers warning/opt-in.  
**Three agronomic examples.**
1. QRF map of soil organic carbon from terrain and imagery.
2. Regression kriging of yield using EC and elevation.
3. AOA map for digital soil prediction beyond sampled covariate space.

**Unit tests.** Learner spec, fold use, residual cross-fitting, prediction column names and AOA masks.  
**Numerical tests.** ranger predictions vs direct engine under same seed/version; spatial-fold metrics recomputed manually; residual-kriging identity tests.  
**Source file.** `R/aoa.R`  
**Imports.** S7, sf, stars, stats, tibble  
**Suggests / optional backend.** ranger, CAST, mlr3, DALEX, ingredients  
**Introduced:** `0.8.0`.  

## 88. `gs_explain()`: 0.8.0
**Module:** Geo-ML  
**Purpose:** Provide model interpretation with spatial caution labels.  
**Signature:**
```r
gs_explain(object, method = c("permutation","pdp","ale"), variables = NULL, ...)
```
**Accepted input classes.** Point/pixel covariates with spatial coordinates, MLSpec and spatial resampling spec.  
**Return.** `GeoStatExplain`.  
**Algorithm / backend.** Fit ranger QRF by default, tune only under spatial resampling, optionally cross-fit residuals before kriging; AOA via CAST semantics.  
**Validations.** Predictor availability/types, no target leakage, spatial resampling present for tuning unless user explicitly overrides with warning.  
**Errors / recovery.** `agrigeostat_error_ml`; random CV request for spatial tuning triggers warning/opt-in.  
**Three agronomic examples.**
1. QRF map of soil organic carbon from terrain and imagery.
2. Regression kriging of yield using EC and elevation.
3. AOA map for digital soil prediction beyond sampled covariate space.

**Unit tests.** Learner spec, fold use, residual cross-fitting, prediction column names and AOA masks.  
**Numerical tests.** ranger predictions vs direct engine under same seed/version; spatial-fold metrics recomputed manually; residual-kriging identity tests.  
**Source file.** `R/explain.R`  
**Imports.** S7, sf, stars, stats, tibble  
**Suggests / optional backend.** ranger, CAST, mlr3, DALEX, ingredients  
**Introduced:** `0.8.0`.  

## 89. `auto_search()`: 0.9.0
**Module:** Automation  
**Purpose:** Declare an auditable model-search space.  
**Signature:**
```r
auto_search(transforms = c("none","log","nst"), models = c("Sph","Exp","Mat"), anisotropy = c(FALSE,TRUE), methods = "ok", engines = "gstat", max_candidates = 100L)
```
**Accepted input classes.** AutoSearchSpec, data and common validation scheme.  
**Return.** `AutoSearchSpec`.  
**Algorithm / backend.** Enumerate declared candidate Cartesian product, prune invalid combinations before fit, fit all feasible candidates, retain all diagnostics and failures, then rank/Pareto-screen.  
**Validations.** Candidate count cap, identifiable criteria, reproducible seed, common resampling across candidates where possible.  
**Errors / recovery.** `agrigeostat_error_auto`; candidate failures recorded rather than aborting whole search unless all fail.  
**Three agronomic examples.**
1. Compare transform × variogram family for soil P.
2. Search anisotropic vs isotropic models for yield.
3. Automate 3D soil-carbon candidates after 0.4.0 without calling the result EBK.

**Unit tests.** Candidate enumeration/pruning, failure ledger, common-fold reuse and ranking.  
**Numerical tests.** Ranking recomputed from stored metrics; deterministic candidate table; top choice stable under exact metric ties using documented tie-break rule.  
**Source file.** `R/auto-spec.R`  
**Imports.** S7, tibble, stats, rlang  
**Suggests / optional backend.** none  
**Introduced:** `0.9.0`.  

## 90. `gs_auto()`: 0.9.0
**Module:** Automation  
**Purpose:** Fit every declared candidate, validate it, and return the full ranked portfolio.  
**Signature:**
```r
gs_auto(data, response, search = auto_search(), criterion = "rmse", resampling = "loo", geometry = geom_2d(), seed = NULL, ...)
```
**Accepted input classes.** AutoSearchSpec, data and common validation scheme.  
**Return.** `GeoStatCompare/GeoStatAuto`.  
**Algorithm / backend.** Enumerate declared candidate Cartesian product, prune invalid combinations before fit, fit all feasible candidates, retain all diagnostics and failures, then rank/Pareto-screen.  
**Validations.** Candidate count cap, identifiable criteria, reproducible seed, common resampling across candidates where possible.  
**Errors / recovery.** `agrigeostat_error_auto`; candidate failures recorded rather than aborting whole search unless all fail.  
**Three agronomic examples.**
1. Compare transform × variogram family for soil P.
2. Search anisotropic vs isotropic models for yield.
3. Automate 3D soil-carbon candidates after 0.4.0 without calling the result EBK.

**Unit tests.** Candidate enumeration/pruning, failure ledger, common-fold reuse and ranking.  
**Numerical tests.** Ranking recomputed from stored metrics; deterministic candidate table; top choice stable under exact metric ties using documented tie-break rule.  
**Source file.** `R/auto.R`  
**Imports.** S7, tibble, stats, rlang  
**Suggests / optional backend.** none  
**Introduced:** `0.9.0`.  

## 91. `gs_rank_models()`: 0.9.0
**Module:** Automation  
**Purpose:** Rank or Pareto-screen models without hiding individual diagnostics.  
**Signature:**
```r
gs_rank_models(compare, criteria = c("rmse","abs_me","rms_std"), weights = NULL, pareto = TRUE)
```
**Accepted input classes.** AutoSearchSpec, data and common validation scheme.  
**Return.** `GeoStatCompare`.  
**Algorithm / backend.** Enumerate declared candidate Cartesian product, prune invalid combinations before fit, fit all feasible candidates, retain all diagnostics and failures, then rank/Pareto-screen.  
**Validations.** Candidate count cap, identifiable criteria, reproducible seed, common resampling across candidates where possible.  
**Errors / recovery.** `agrigeostat_error_auto`; candidate failures recorded rather than aborting whole search unless all fail.  
**Three agronomic examples.**
1. Compare transform × variogram family for soil P.
2. Search anisotropic vs isotropic models for yield.
3. Automate 3D soil-carbon candidates after 0.4.0 without calling the result EBK.

**Unit tests.** Candidate enumeration/pruning, failure ledger, common-fold reuse and ranking.  
**Numerical tests.** Ranking recomputed from stored metrics; deterministic candidate table; top choice stable under exact metric ties using documented tie-break rule.  
**Source file.** `R/rank-models.R`  
**Imports.** S7, tibble, stats, rlang  
**Suggests / optional backend.** none  
**Introduced:** `0.9.0`.  

## 92. `geostat_engines()`: 0.9.0
**Module:** Engines  
**Purpose:** Return the engine registry and capability map.  
**Signature:**
```r
geostat_engines(capability = NULL, python = NULL, available = NULL)
```
**Accepted input classes.** Capability filters only.  
**Return.** `tibble`.  
**Algorithm / backend.** Return static engine registry plus runtime availability probes using requireNamespace, never attach engines.  
**Validations.** Known capabilities and engine ids.  
**Errors / recovery.** `agrigeostat_error_engine` only for invalid filters; unavailable engines are data, not errors.  
**Three agronomic examples.**
1. Find engines supporting 3D kriging.
2. List Bayesian engines installed on a lab PC.
3. Check which engines provide simulation.

**Unit tests.** Registry schema and availability detection.  
**Numerical tests.** N/A; deterministic registry test.  
**Source file.** `R/engines.R`  
**Imports.** tibble, rlang, utils  
**Suggests / optional backend.** all optional engines  
**Introduced:** `0.9.0`.  

## 93. `gs_py_status()`: 0.9.0
**Module:** Python bridge  
**Purpose:** Report reticulate, Python interpreter and optional geostatistical Python package status.  
**Signature:**
```r
gs_py_status(envname = NULL)
```
**Accepted input classes.** Environment name and optional package set; no Python objects enter public statistical API by default.  
**Return.** `tibble/list`.  
**Algorithm / backend.** reticulate lazy discovery/install helpers; Python is never imported at package load and never the silent default.  
**Validations.** Writable environment path, supported environment manager, compatible Python and package availability.  
**Errors / recovery.** `agrigeostat_error_python`; actionable install/status messages, no load-time crash.  
**Three agronomic examples.**
1. Install GSTools for optional large-grid simulation.
2. Check PyKrige availability for 3D comparison.
3. Record PyMC environment before a Bayesian benchmark.

**Unit tests.** No import on package load, status schema, recreated env behavior and failure messages.  
**Numerical tests.** Bridge prediction equivalence tests introduced only for each Python adapter; coordinate/value round-trip tolerance 1e-10, predictions typically 1e-6.  
**Source file.** `R/python.R`  
**Imports.** none  
**Suggests / optional backend.** reticulate  
**Introduced:** `0.9.0`.  

## 94. `gs_py_install()`: 0.9.0
**Module:** Python bridge  
**Purpose:** Create the opt-in Python environment without package-load side effects.  
**Signature:**
```r
gs_py_install(envname = "r-agrigeostatflow", method = c("virtualenv","conda"), packages = NULL, recreate = FALSE)
```
**Accepted input classes.** Environment name and optional package set; no Python objects enter public statistical API by default.  
**Return.** `invisible list`.  
**Algorithm / backend.** reticulate lazy discovery/install helpers; Python is never imported at package load and never the silent default.  
**Validations.** Writable environment path, supported environment manager, compatible Python and package availability.  
**Errors / recovery.** `agrigeostat_error_python`; actionable install/status messages, no load-time crash.  
**Three agronomic examples.**
1. Install GSTools for optional large-grid simulation.
2. Check PyKrige availability for 3D comparison.
3. Record PyMC environment before a Bayesian benchmark.

**Unit tests.** No import on package load, status schema, recreated env behavior and failure messages.  
**Numerical tests.** Bridge prediction equivalence tests introduced only for each Python adapter; coordinate/value round-trip tolerance 1e-10, predictions typically 1e-6.  
**Source file.** `R/python.R`  
**Imports.** none  
**Suggests / optional backend.** reticulate  
**Introduced:** `0.9.0`.  

## 95. `gs_provenance()`: 0.9.0
**Module:** Provenance  
**Purpose:** Extract complete model/data/engine/seed/version provenance.  
**Signature:**
```r
gs_provenance(object, format = c("list","json","text"))
```
**Accepted input classes.** Any package object.  
**Return.** `list/character`.  
**Algorithm / backend.** Collect immutable call/spec hash, data signature, CRS/units, seed, R/package/engine/Python versions and timestamps.  
**Validations.** Object provenance slot exists; JSON serialization valid.  
**Errors / recovery.** `agrigeostat_error_provenance` for malformed legacy objects.  
**Three agronomic examples.**
1. Archive a soil P kriging analysis.
2. Record engines used in a thesis chapter.
3. Compare software versions between field seasons.

**Unit tests.** Stable keys, JSON round-trip and no inclusion of raw data unless explicitly requested.  
**Numerical tests.** SHA-256 hashes reproduce exactly for unchanged serialized metadata.  
**Source file.** `R/provenance.R`  
**Imports.** S7, jsonlite, digest, utils  
**Suggests / optional backend.** sessioninfo  
**Introduced:** `0.9.0`.  

## 96. `gs_table()`: 1.0.0
**Module:** Communication  
**Purpose:** Produce publication-ready tables without altering authoritative numeric objects.  
**Signature:**
```r
gs_table(object, component = NULL, format = c("data.frame","markdown","html","flextable"), digits = 3, ...)
```
**Accepted input classes.** Package fit/CV/product/diagnostic objects.  
**Return.** `data.frame/character/flextable`.  
**Algorithm / backend.** Render authoritative numeric objects; formatting never changes stored estimates. Plot export uses vector formats when requested and 600-dpi raster default for publication export.  
**Validations.** Supported component/type/format; destination writable; no hidden recomputation requiring unavailable engine.  
**Errors / recovery.** `agrigeostat_error_output`; message identifies missing component/backend.  
**Three agronomic examples.**
1. Create a variogram-parameter table for a soil paper.
2. Export a 600-dpi uncertainty map.
3. Generate a methods/results skeleton for a field-mapping report.

**Unit tests.** Formatting snapshots, digits presentation only, file creation and provenance citation blocks.  
**Numerical tests.** Rendered table data extracted before formatting must be identical to source numeric columns.  
**Source file.** `R/table.R`  
**Imports.** S7, ggplot2, tibble, utils  
**Suggests / optional backend.** flextable, rmarkdown, quarto  
**Introduced:** `1.0.0`.  

## 97. `gs_plot()`: 1.0.0
**Module:** Communication  
**Purpose:** Publication-oriented plotting and export wrapper over autoplot methods.  
**Signature:**
```r
gs_plot(object, type = NULL, file = NULL, width = 7, height = 5, dpi = 600, ...)
```
**Accepted input classes.** Package fit/CV/product/diagnostic objects.  
**Return.** `ggplot/path`.  
**Algorithm / backend.** Render authoritative numeric objects; formatting never changes stored estimates. Plot export uses vector formats when requested and 600-dpi raster default for publication export.  
**Validations.** Supported component/type/format; destination writable; no hidden recomputation requiring unavailable engine.  
**Errors / recovery.** `agrigeostat_error_output`; message identifies missing component/backend.  
**Three agronomic examples.**
1. Create a variogram-parameter table for a soil paper.
2. Export a 600-dpi uncertainty map.
3. Generate a methods/results skeleton for a field-mapping report.

**Unit tests.** Formatting snapshots, digits presentation only, file creation and provenance citation blocks.  
**Numerical tests.** Rendered table data extracted before formatting must be identical to source numeric columns.  
**Source file.** `R/plot.R`  
**Imports.** S7, ggplot2, tibble, utils  
**Suggests / optional backend.** flextable, rmarkdown, quarto  
**Introduced:** `1.0.0`.  

## 98. `gs_report()`: 1.0.0
**Module:** Communication  
**Purpose:** Generate an auditable report skeleton with methods, diagnostics, outputs and limitations.  
**Signature:**
```r
gs_report(object, file, title = "agriGeoStatFlow analysis", format = c("md","qmd"), include_provenance = TRUE, ...)
```
**Accepted input classes.** Package fit/CV/product/diagnostic objects.  
**Return.** `path`.  
**Algorithm / backend.** Render authoritative numeric objects; formatting never changes stored estimates. Plot export uses vector formats when requested and 600-dpi raster default for publication export.  
**Validations.** Supported component/type/format; destination writable; no hidden recomputation requiring unavailable engine.  
**Errors / recovery.** `agrigeostat_error_output`; message identifies missing component/backend.  
**Three agronomic examples.**
1. Create a variogram-parameter table for a soil paper.
2. Export a 600-dpi uncertainty map.
3. Generate a methods/results skeleton for a field-mapping report.

**Unit tests.** Formatting snapshots, digits presentation only, file creation and provenance citation blocks.  
**Numerical tests.** Rendered table data extracted before formatting must be identical to source numeric columns.  
**Source file.** `R/report.R`  
**Imports.** S7, ggplot2, tibble, utils  
**Suggests / optional backend.** flextable, rmarkdown, quarto  
**Introduced:** `1.0.0`.  

## 99. `gs_reproducibility_bundle()`: 1.0.0
**Module:** Reproducibility  
**Purpose:** Freeze analysis metadata, selected outputs, session information and cryptographic hashes.  
**Signature:**
```r
gs_reproducibility_bundle(object, path, include_data = FALSE, include_predictions = TRUE, include_session = TRUE, checksum = "sha256")
```
**Accepted input classes.** Package object plus output directory.  
**Return.** `path`.  
**Algorithm / backend.** Create manifest, provenance, optional predictions, session metadata and SHA-256 checksums without silently embedding confidential raw data.  
**Validations.** Writable path, include_data explicit, no missing referenced artifacts.  
**Errors / recovery.** `agrigeostat_error_bundle`; partial bundle removed or marked failed atomically.  
**Three agronomic examples.**
1. Freeze final soil-fertility analysis for publication.
2. Archive a sampling-design campaign decision.
3. Create a reproducibility supplement for 3D SOC mapping.

**Unit tests.** Manifest completeness, deterministic hashes and explicit raw-data inclusion policy.  
**Numerical tests.** SHA-256 checksums exactly reproducible for unchanged files.  
**Source file.** `R/reproducibility.R`  
**Imports.** digest, jsonlite, utils, tools  
**Suggests / optional backend.** sessioninfo  
**Introduced:** `1.0.0`.  

## 100. `gs_tour()`: 1.0.0
**Module:** Teaching  
**Purpose:** Return a guided learning sequence and optionally a lightweight reproducible artifact.  
**Signature:**
```r
gs_tour(topic = c("soil_mapping","sampling","3d_soil","spatiotemporal","bayesian","geo_ml"), run = FALSE, seed = 260901)
```
**Accepted input classes.** Controlled topic name and optional execution flag.  
**Return.** `list`.  
**Algorithm / backend.** Return a sequence of documented steps using frozen teaching datasets; heavy analyses are not run by default.  
**Validations.** Known topic; run=TRUE only executes lightweight examples.  
**Errors / recovery.** `agrigeostat_error_tour` with valid topic list.  
**Three agronomic examples.**
1. Guided soil-fertility mapping class.
2. 3D soil-profile tutorial.
3. Spatial-sampling design laboratory.

**Unit tests.** Topic registry, step order, no heavy optional backend call by default.  
**Numerical tests.** Frozen lightweight artifact values checked against stored fixture summaries.  
**Source file.** `R/tour.R`  
**Imports.** tibble, utils  
**Suggests / optional backend.** none  
**Introduced:** `1.0.0`.  

# 10. Numerical validation hierarchy

The package uses different validation logic for different mathematical objects.

### Level N1: algebraic identity

Pure transformations, metrics, grid construction and diagnostic formulas are compared with hand calculations to
`1e-12` where floating-point operations permit.

### Level N2: direct-engine equivalence

For thin adapters, `agriGeoStatFlow` must reproduce the direct engine call. Default tolerances are:

- gstat empirical variogram: `1e-10`;
- ordinary/simple/universal kriging predictions and kriging variance: `1e-8`;
- optimizer-dependent fitted variogram parameters: usually `1e-6`, with tighter fixtures when starts are fixed;
- space-time gstat predictions: `1e-7`;
- 3D gstat prediction/variography: `1e-8`.

The exact tolerance is recorded beside every golden fixture and cannot be loosened merely to make CI pass.

### Level N3: stochastic truth

Simulation and bootstrap methods are tested on frozen processes with known parameters. Acceptance uses Monte Carlo
standard errors, empirical coverage and parameter recovery rather than bitwise equality across package versions.

### Level N4: Bayesian calibration

Bayesian engines require simulation-based calibration or repeated known-truth recovery, posterior predictive checks,
coverage, and backend-specific convergence criteria. For MCMC engines the default release diagnostics include
R-hat < 1.01 and minimum bulk/tail ESS thresholds, while INLA-style engines use their own deterministic diagnostic path.

### Level N5: cross-language adapters

Python adapters must first pass data round-trip tests, then direct Python-engine equivalence. The R/Python bridge is
tested only when the explicitly pinned environment is present; its absence never fails base package loading.
# 11. Test file architecture

```text
tests/testthat/
├── test-classes.R
├── test-data-geometry.R
├── test-esda.R
├── test-variogram-equivalence.R
├── test-fit-gstat-equivalence.R
├── test-predict-gstat-equivalence.R
├── test-cv-contract.R
├── test-transform-roundtrip.R
├── test-deterministic-interpolation.R
├── test-sampling-designs.R
├── test-lmc-cokriging.R
├── test-indicator-probability-dk.R
├── test-3d-units-directions.R
├── test-3d-gstat-equivalence.R
├── test-voxel-netcdf.R
├── test-spatiotemporal-gstat.R
├── test-spatial-resampling.R
├── test-simulation-truth.R
├── test-bootstrap-coverage.R
├── test-bayesian-calibration.R
├── test-geo-ml-spatial-cv.R
├── test-residual-kriging.R
├── test-automation-audit.R
├── test-python-lazy-load.R
├── test-python-roundtrip.R
├── test-provenance.R
├── test-output-no-numeric-change.R
└── test-reproducibility-bundle.R
```

Plot snapshots use `vdiffr` only for stable publication-layer graphics. Numerical truth is never asserted from a figure snapshot.
# 12. Vignette architecture
| File | Length target | Primary responsibility |
|---|---:|---|
| `v00-foundations-to-advanced-tutorial.Rmd` | 100% | Complete sampling→ESDA→variogram→fit→validate→predict→uncertainty→next-campaign mental model. |
| `v01-data-geometry-crs-units.Rmd` | 50–60% | Input classes, CRS, units, support, duplicate sites, 2D geometry. |
| `v02-esda-and-spatial-structure.Rmd` | 50–60% | Histogram, QQ, Voronoi, trend and variogram cloud. |
| `v03-variography-basic-to-advanced.Rmd` | 50–60% | Lag design, robust estimators, nested models, anisotropy and fitting. |
| `v04-deterministic-and-classical-kriging.Rmd` | 50–60% | IDW/polynomial/RBF plus SK/OK/UK/block workflow. |
| `v05-transformations-declustering-detrending.Rmd` | 50–60% | Transformation ordering, weights and residual variography. |
| `v06-validation-comparison-neighborhoods.Rmd` | 50–60% | LOO, subset validation, metrics and model comparison. |
| `v07-spatial-sampling-design.Rmd` | 50–60% | Probability vs calibration designs, balanced sampling, cLHS, annealing. |
| `v08-multivariate-indicator-probability-dk.Rmd` | 50–60% | Cross-variograms, LMC, cokriging, thresholds and DK safeguards. |
| `v09-soil-geostatistics-3d.Rmd` | 50–60% | Depth harmonization, 3D variography, anisotropy, voxels, NetCDF. |
| `v10-spatiotemporal-geostatistics.Rmd` | 50–60% | ST covariance families, fitting, prediction and monitoring. |
| `v11-simulation-bootstrap-uncertainty.Rmd` | 50–60% | Conditional simulation, bootstrap, uncertainty interpretation. |
| `v12-bayesian-model-based-geostatistics.Rmd` | 50–60% | SPDE/HSGP/GP routes, priors, PPC and predictive validation. |
| `v13-geo-machine-learning.Rmd` | 50–60% | QRF, spatial resampling, residual kriging, AOA. |
| `v14-automation-and-engine-comparison.Rmd` | 50–60% | Auditable model search, candidate failures, ranking/Pareto views. |
| `v15-python-engines-and-interoperability.Rmd` | 50–60% | Explicit optional Python setup and adapter validation. |
| `v16-publication-and-reproducibility.Rmd` | 50–60% | Tables, figures, provenance, report skeleton and bundle. |
| `v17-state-of-the-art-and-reference-audit.Rmd` | 50–60% | Current ecosystem positioning and twice-verified bibliography. |
| `v18-complete-agronomic-workflows.Rmd` | 50–60% | Soil fertility, irrigation monitoring and 3D SOC end-to-end cases. |
| `v98-api-example-catalog.Rmd` | reference exception | Three explicit vignette-level agronomic calls for every exported function; exempt from 50–60% ratio because it is an API catalog. |

### Central vignette required terminal sections

The central vignette must end with:

1. two complete integrated workflows;
2. common mistakes and corresponding functions;
3. compact function-selection guide;
4. minimum geostatistical reporting checklist;
5. suggested vignette sequence;
6. complete exported-function registry generated from `NAMESPACE`;
7. one starter script using only the 0.1.0 core unless optional capabilities are explicitly checked.
# 13. Reference metadata audit rule

No DOI, author list, title, journal, year, volume, issue or pages enters a vignette/reference file from memory alone.
Every bibliographic record must be checked against **two independent metadata surfaces**, normally:

1. the publisher/journal page or official package citation;
2. a second authoritative index, repository, journal issue, CRAN citation page or institutional research portal.

Disagreement is logged and the record remains `PENDING` until resolved. A DOI resolving to a page is not enough if the
displayed title/authors disagree with the draft record.

The following foundational references have already passed the double-check gate for this implementation specification:
| Reference | DOI | Verification A | Verification B | Status |
|---|---|---|---|---|
| Pebesma, E.J. (2004). Multivariable geostatistics in S: the gstat package. Computers & Geosciences 30, 683–691. | `10.1016/j.cageo.2004.03.012` | Elsevier/ScienceDirect article metadata | gstat official Authors & Citation / CRAN citation metadata | **VERIFIED** |
| Gräler, B., Pebesma, E., Heuvelink, G. (2016). Spatio-Temporal Interpolation using gstat. The R Journal 8(1), 204–218. | `10.32614/RJ-2016-014` | The R Journal article + issue metadata | gstat official Authors & Citation | **VERIFIED** |
| Lindgren, F., Rue, H., Lindström, J. (2011). An explicit link between Gaussian fields and Gaussian Markov random fields: the SPDE approach. JRSS B 73(4), 423–498. | `10.1111/j.1467-9868.2011.00777.x` | Wiley Online Library | Oxford Academic issue/article metadata | **VERIFIED** |
| Minasny, B., McBratney, A.B. (2006). A conditioned Latin hypercube method for sampling in the presence of ancillary information. Computers & Geosciences 32(9), 1378–1388. | `10.1016/j.cageo.2005.12.009` | Elsevier/ScienceDirect | CRAN clhs documentation/package metadata | **VERIFIED** |
| Stevens, D.L. Jr., Olsen, A.R. (2004). Spatially Balanced Sampling of Natural Resources. JASA 99, 262–278. | `10.1198/016214504000000250` | Taylor & Francis JASA article metadata | spbal article/CRAN literature chain | **VERIFIED** |
| Pantalone, F., Benedetti, R., Piersimoni, F. (2022). Spbsampling: An R Package for Spatially Balanced Sampling. Journal of Statistical Software 103(c02). | `10.18637/jss.v103.c02` | Journal of Statistical Software | CRAN Spbsampling package metadata | **VERIFIED** |
| Bishop, T.F.A., McBratney, A.B., Laslett, G.M. (1999). Modelling soil attribute depth functions with equal-area quadratic smoothing splines. Geoderma 91(1–2), 27–45. | `10.1016/S0016-7061(99)00003-8` | Elsevier/ScienceDirect | OpenAIRE metadata and CRAN soilassessment reference metadata | **VERIFIED** |
| Chen, C., Hu, K., Li, H., Yun, A., Li, B. (2015). Three-Dimensional Mapping of Soil Organic Carbon by Combining Kriging Method with Profile Depth Function. PLoS ONE 10(6): e0129038. | `10.1371/journal.pone.0129038` | PLOS ONE | PubMed Central | **VERIFIED** |
| Helfenstein, A., Mulder, V.L., Heuvelink, G.B.M., Hack-ten Broeke, M.J.D. (2024). Three-dimensional space and time mapping reveals soil organic matter decreases across anthropogenic landscapes in the Netherlands. Communications Earth & Environment 5:130. | `10.1038/s43247-024-01293-y` | Springer Nature article metadata | Wageningen University & Research portal | **VERIFIED** |

### Bibliography files

The package repository will maintain:

- `inst/references/agriGeoStatFlow_verified.bib`
- `inst/references/agriGeoStatFlow_verified.ris`
- `validation/REFERENCE_AUDIT.md`

The audit records access date, two metadata sources, DOI normalization, conflict notes and the package version in which
the reference is cited.
# 14. Critical scientific corrections to the original RFC before implementation

1. `gs_auto()` is described as an **auditable automated model-search workflow**, not as empirical Bayesian kriging.
   Similarity of user experience does not establish methodological equivalence to EBK.
2. Any claim that the native `gs_disjunctive()` route is the first maintained open-source implementation is prohibited
   until a dedicated software/literature search demonstrates that claim.
3. 3D anisotropy uses `roll = 0` as the safe default. gstat documents historical GSLIB third-angle ambiguity; nonzero
   roll therefore requires explicit opt-in, dedicated fixtures and a warning.
4. `ratio_h` and `ratio_v` are documented unambiguously as **minor/major range ratios in (0,1]** in the canonical
   package representation. Adapter code is responsible for translating engine-specific conventions.
5. `GeoStatSurface` and `GeoStatVoxel` wrap `stars`; they are products, not replacement raster data models.
6. cLHS/annealing are labeled calibration/coverage designs. Balanced probability designs carry the information needed
   for design-based inference where the backend/design permits it.
7. 3D soil workflows do not assume that naive full-3D ordinary kriging is always appropriate. Depth-function/2.5D and
   full-3D routes are competing scientific strategies evaluated with validation.
# 15. Source tree at the 1.0.0 target

```text
agriGeoStatFlow/
├── DESCRIPTION
├── NAMESPACE
├── LICENSE
├── NEWS.md
├── README.md
├── CITATION
├── R/
│   ├── classes.R
│   ├── capabilities.R
│   ├── registry.R
│   ├── data.R
│   ├── data-validation.R
│   ├── crs.R
│   ├── geometry.R
│   ├── spec.R
│   ├── variogram*.R
│   ├── neighborhood.R
│   ├── anisotropy*.R
│   ├── esda*.R
│   ├── fit.R
│   ├── predict*.R
│   ├── interpolate.R
│   ├── cv.R
│   ├── compare.R
│   ├── diagnostics.R
│   ├── transform*.R
│   ├── decluster.R
│   ├── detrend.R
│   ├── deterministic*.R
│   ├── sampling*.R
│   ├── cokriging.R
│   ├── indicator.R
│   ├── probability-kriging.R
│   ├── disjunctive*.R
│   ├── geometry-3d.R
│   ├── depth*.R
│   ├── voxel*.R
│   ├── netcdf.R
│   ├── st*.R
│   ├── spcv.R
│   ├── simulate.R
│   ├── bootstrap.R
│   ├── uncertainty.R
│   ├── bayes*.R
│   ├── ml*.R
│   ├── auto*.R
│   ├── engines.R
│   ├── python.R
│   ├── provenance.R
│   ├── table.R
│   ├── plot.R
│   ├── report.R
│   ├── reproducibility.R
│   ├── tour.R
│   ├── conditions.R
│   └── zzz.R
├── data/
├── inst/extdata/
├── inst/python/
├── inst/references/
├── tests/testthat/
├── vignettes/
├── tools/
├── validation/
└── _pkgdown.yml
```
# 16. Per-version implementation gates

## 0.1.0: Foundations + ESDA + Variography
**Exports introduced:** `gs_capabilities()`, `gs_blocks()`, `gs_data()`, `gs_validate_data()`, `gs_crs_check()`, `geom_2d()`, `gs_spec()`, `vgm_spec()`, `nb()`, `aniso()`, `gs_esda()`, `gs_hist()`, `gs_qq()`, `gs_voronoi()`, `gs_trend()`, `gs_vario_cloud()`, `gs_variogram()`, `gs_fit_variogram()`, `gs_fit()`, `gs_predict()`, `gs_interpolate()`, `gs_cv()`, `gs_compare()`, `gs_diagnostics()`, `gs_prediction_grid()`.

**Release gate:** gstat 2D equivalence + ESDA/statistic contract + package skeleton passes static checks.

**First construction priority.** Implement S7 classes, error taxonomy, data/CRS/geometry normalization, registry,
gstat adapter, empirical/fitted variogram, ordinary kriging prediction, IDW convenience path, LOO CV and the initial
ESDA views. No Python, Bayesian, 3D or sampling backend is required for the first source snapshot.

## 0.2.0: Pre-processing + Deterministic + Classical Validation
**Exports introduced:** `transform_spec()`, `nst_options()`, `gs_transform()`, `decluster()`, `gs_decluster()`, `gs_detrend()`, `meas_error()`, `gs_idw()`, `gs_polynomial()`, `gs_rbf()`, `gs_validate()`, `gs_subset()`, `gs_engine_fit()`.

**Release gate:** transformation round-trips + deterministic-engine equivalence + subset validation.

## 0.3.0: Sampling Design + Multivariate + Advanced Kriging
**Exports introduced:** `sampling_spec()`, `gs_inclusion_probs()`, `gs_sample()`, `gs_balance()`, `gs_partition()`, `gs_next_campaign()`, `gs_cross_variogram()`, `gs_lmc()`, `gs_interpolate_multi()`, `gs_indicator()`, `gs_probability()`, `gs_disjunctive()`, `gs_check_bivariate()`.

**Release gate:** sampling reproducibility + LMC admissibility + advanced-kriging numerical gate.

## 0.4.0: 3D Soil Geostatistics + Voxel Products
**Exports introduced:** `geom_3d()`, `dirs_3d()`, `aniso_3d()`, `depth_function()`, `gs_depth_standardise()`, `gs_validate_3d()`, `gs_voxel_grid()`, `gs_slice()`, `gs_section()`, `gs_write_ncdf()`.

**Release gate:** 3D gstat equivalence + z/unit round-trip + voxel/NetCDF integrity.
**Special gate:** no release until the 3D unit/sign conventions reproduce hand-written gstat calls and NetCDF round-trips preserve x/y/z units.

## 0.5.0: Spatiotemporal Geostatistics
**Exports introduced:** `st_spec()`, `st_cov()`, `gs_variogram_st()`, `gs_fit_st()`, `gs_predict_st()`, `gs_temporal_grid()`.

**Release gate:** gstat ST examples reproduced + covariance/anisotropy unit tests.

## 0.6.0: Spatial Resampling + Simulation + Uncertainty
**Exports introduced:** `spcv_blocks()`, `spcv_kmeans()`, `spcv_buffer()`, `spcv_ltlo()`, `gs_simulate()`, `gs_bootstrap()`, `gs_uncertainty()`.

**Release gate:** simulation truth + bootstrap coverage scenarios + spatial-CV leakage tests.

## 0.7.0: Bayesian Model-Based Geostatistics
**Exports introduced:** `prior_spec()`, `mesh_auto()`, `gs_bayes()`, `gs_prior_predictive()`, `gs_posterior_predict()`, `gs_pp_check()`, `gs_loo()`, `gs_bayes_diagnostics()`.

**Release gate:** Bayesian simulation calibration + convergence/PPC contract.
**Special gate:** Bayesian examples are excluded from CRAN timing-critical examples and use precomputed auditable teaching objects where runtime is excessive.

## 0.8.0: Geo-Machine Learning + Residual Kriging
**Exports introduced:** `ml_ranger()`, `gs_ml()`, `gs_ml_tune()`, `gs_residual_kriging()`, `gs_aoa()`, `gs_explain()`.

**Release gate:** spatial resampling ML benchmark + AOA and residual-kriging tests.

## 0.9.0: Automation + Engine Registry + Python Bridge
**Exports introduced:** `auto_search()`, `gs_auto()`, `gs_rank_models()`, `geostat_engines()`, `gs_py_status()`, `gs_py_install()`, `gs_provenance()`.

**Release gate:** automation auditability + Python lazy-load/round-trip adapter tests.
**Special gate:** loading `library(agriGeoStatFlow)` on a machine without Python must remain completely functional for R-native capabilities.

## 1.0.0: Consolidated Scientific Release + Communication
**Exports introduced:** `gs_table()`, `gs_plot()`, `gs_report()`, `gs_reproducibility_bundle()`, `gs_tour()`.

**Release gate:** API freeze, all vignettes, cross-version checks, source tarball and cryptographic manifest.
# 17. Static and local validation deliverables

Every frozen version must contain:

- `validation/STATIC_VALIDATION_<version>.md`
- `validation/NUMERICAL_VALIDATION_<version>.md`
- `validation/REFERENCE_AUDIT_<version>.md`
- `validation/VIGNETTE_LENGTH_AUDIT_<version>.md`
- `validation/WINDOWS_LOCAL_VALIDATION_<version>.md`
- `FREEZE_MANIFEST_<version>.md`
- `SHA256SUMS_<version>.txt`

The construction environment may perform static validation without R. That result must be labeled **static only**.
The release gate requires local `R CMD build`, `R CMD check --as-cran`, targeted numerical scripts, vignette rendering and
reference-audit checks on the user's R installation.
# 18. 0.1.0 implementation order

The first source version should be built in this order:

1. package skeleton, DESCRIPTION, license, authorship, roxygen2 and testthat;
2. S7 classes + validators + `zzz.R` hooks;
3. structured conditions/errors;
4. `gs_capabilities()` / `gs_blocks()` registry;
5. data, CRS, 2D geometry and grid normalization;
6. variogram and neighborhood specs;
7. ESDA descriptive core;
8. `gs_variogram()` + `gs_fit_variogram()` gstat adapter;
9. `gs_spec()` + `gs_fit()` + `gs_predict()`;
10. introductory `gs_interpolate(method="ok")`;
11. `gs_cv()` + `gs_compare()` + `gs_diagnostics()`;
12. numerical equivalence tests against direct gstat;
13. frozen 0.1.0 teaching datasets;
14. roxygen examples: at least three agronomic examples for every exported function;
15. central vignette skeleton and the focused 0.1.0 vignettes;
16. static validation, local-validation instructions and cryptographic freeze.

Only after the 0.1.0 numerical gate is green should 0.2.0 source construction begin.
# 19. Definition of done for the formal specification

This specification is considered complete enough to start coding when:

- all 100 public function names are frozen;
- every public function has a signature, inputs, return, algorithm/backend, validations, structured errors, three
  agronomic examples, unit test class, numerical test class, source file, dependencies and introduction version;
- the 0.1.0 core can be implemented without depending on future modules;
- all future advanced modules have explicit validation gates;
- the central vignette and 50–60% focused-vignette rule are encoded as build policy;
- foundational references used by this document have passed the two-source metadata check.

Those conditions are satisfied by this document. The next engineering artifact is the actual `0.1.0` source tree.
