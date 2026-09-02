# agriGeoStatFlow 0.6.0: API Example Catalog

## Purpose

This catalog is a release-completeness artifact. It gives **three
agronomic uses for every public function available through version
0.6.0**. Examples are intentionally compact and use frozen synthetic
teaching data or short constructed objects. The catalog is exempt from
the 50–60% focused-vignette length rule because its size is determined
by API coverage.

``` r

library(agriGeoStatFlow)
soil <- gs_data("agri_soil_grid", response = "pH", coords = c("x", "y"), crs = 31985)
yld  <- gs_data("agri_yield_field", response = "yield_t_ha", coords = c("x", "y"), crs = 31985)
sal  <- gs_data("agri_salinity_points", response = "EC_dS_m", coords = c("x", "y"), crs = 31985)
pest <- gs_data("agri_pest_points", response = "pest_count", coords = c("x", "y"), crs = 31985)
```

## 1. `gs_capabilities()`

**Soil laboratory computer:** inspect installed engines before a
teaching practical.

``` r

gs_capabilities(installed_only = TRUE)
```

**Yield-mapping workstation:** check only prediction support.

``` r

gs_capabilities(module = "prediction")
```

**Optional visualization audit:** identify whether the interactive ESDA
helper is available.

``` r

gs_capabilities(module = "interactive_esda")
```

## 2. `gs_blocks()`

**Course planning:** list the full conceptual progression.

``` r

gs_blocks()
```

**Soil spatial-statistics class:** find blocks mentioning spatial
structure.

``` r

gs_blocks("Variography|Spatial")
```

**Release review:** list modules available through 0.2.0.

``` r

gs_blocks(version = "0.2.0")
```

## 3. `gs_data()`

**Soil fertility:** load the packaged teaching CSV and create points.

``` r

soil <- gs_data("agri_soil_grid", "pH", coords = c("x", "y"), crs = 31985)
```

**Yield:** normalize an existing data frame.

``` r

yield_sf <- gs_data(my_yield_df, "yield_t_ha", coords = c("x", "y"), crs = 31985)
```

**Salinity:** preserve an existing `sf` object while checking a response
later.

``` r

salinity_sf <- gs_data(existing_salinity_sf)
```

## 4. `gs_validate_data()`

**Soil pH:** validate point geometry, CRS, coordinates, and response.

``` r

gs_validate_data(soil, "pH")
```

**Yield:** inspect diagnostics without stopping on every failure during
data cleaning.

``` r

gs_validate_data(yld, "yield_t_ha", strict = FALSE)
```

**Pest monitoring:** screen duplicated sample locations before
variography.

``` r

gs_validate_data(pest, "pest_count")
```

## 5. `gs_crs_check()`

**Soil field:** require projected metric geometry.

``` r

gs_crs_check(soil)
```

**GPS survey:** warn before using geographic coordinates.

``` r

gs_crs_check(gps_sf, action = "warn")
```

**Regional agricultural survey:** explicitly transform to the selected
projected CRS.

``` r

projected <- gs_crs_check(gps_sf, target_crs = 31985, action = "transform")
```

## 6. `geom_2d()`

**Tabular soil data:** declare x/y names.

``` r

g2_soil <- geom_2d(x = "x", y = "y", units = "m")
```

**Yield monitor points:** declare 2D metric geometry.

``` r

g2_yield <- geom_2d(units = "m")
```

**Pest trap network:** create the default 2D geometry contract.

``` r

g2_pest <- geom_2d()
```

## 7. `gs_spec()`

**Soil pH ordinary kriging:**

``` r

spec_ph <- gs_spec(soil, "pH", variogram = vgm_spec("Sph"), method = "ok")
```

**Yield IDW benchmark:**

``` r

spec_y_idw <- gs_spec(yld, "yield_t_ha", method = "idw", idp = 2)
```

**Salinity local OK:**

``` r

spec_sal <- gs_spec(sal, "EC_dS_m", variogram = vgm_spec("Exp"), neighborhood = nb(max_n = 16), method = "ok")
```

## 8. `vgm_spec()`

**Soil pH spherical model:**

``` r

vgm_spec("Sph")
```

**Yield exponential start values:**

``` r

vgm_spec("Exp", nugget = 0.2, psill = 1.2, range = 180)
```

**Directional salinity model:**

``` r

vgm_spec("Sph", anisotropy = aniso(rotation = 45, range_ratio = 0.6))
```

## 9. `nb()`

**Dense soil grid:**

``` r

nb(min_n = 4, max_n = 24, radius = 300)
```

**Sparse salinity survey:**

``` r

nb(min_n = 3, max_n = 12, radius = 500)
```

**Yield sensitivity specification:**

``` r

nb(max_n = 40)
```

## 10. `aniso()`

**Slope-oriented soil process:**

``` r

aniso(rotation = 30, range_ratio = 0.5)
```

**Irrigation-line direction:**

``` r

aniso(rotation = 90, range_ratio = 0.7)
```

**Isotropic reference:**

``` r

aniso(rotation = 0, range_ratio = 1)
```

## 11. `gs_esda()`

**Soil fertility overview:**

``` r

gs_esda(soil, "pH", views = c("hist", "qq", "trend", "cloud"))
```

**Yield exploratory workflow:**

``` r

gs_esda(yld, "yield_t_ha", views = c("hist", "trend", "cloud"))
```

**Pest monitoring:**

``` r

gs_esda(pest, "pest_count", views = c("hist", "qq", "voronoi"))
```

## 12. `gs_hist()`

**Soil pH distribution:**

``` r

gs_hist(soil, "pH", bins = 15)
```

**Yield distribution:**

``` r

gs_hist(yld, "yield_t_ha", bins = 20)
```

**Pest-density reconnaissance:**

``` r

gs_hist(pest, "pest_count", bins = 12)
```

## 13. `gs_qq()`

**Normal-reference soil pH:**

``` r

gs_qq(soil, "pH")
```

**Normal-reference yield:**

``` r

gs_qq(yld, "yield_t_ha", against = "normal")
```

**General QQ comparison:** compare pH with a standardized external
reference vector of matching intent.

``` r

gs_qq(soil, "pH", against = reference_ph)
```

## 14. `gs_voronoi()`

**Local pH variability:**

``` r

gs_voronoi(soil, "pH", stat = "sd")
```

**Yield local heterogeneity:**

``` r

gs_voronoi(yld, "yield_t_ha", stat = "iqr")
```

**Pest local entropy:**

``` r

gs_voronoi(pest, "pest_count", stat = "entropy")
```

## 15. `gs_trend()`

**Soil pH first-order trend:**

``` r

gs_trend(soil, "pH", order = 1)
```

**Yield quadratic trend check:**

``` r

gs_trend(yld, "yield_t_ha", order = 2)
```

**Salinity directional trend:**

``` r

gs_trend(sal, "EC_dS_m", directions = c("NS", "EW"))
```

## 16. `gs_vario_cloud()`

**Soil pairwise structure:**

``` r

gs_vario_cloud(soil, "pH")
```

**Directional yield pairs:**

``` r

gs_vario_cloud(yld, "yield_t_ha", direction = 90)
```

**Robust pest-pair diagnostic:**

``` r

gs_vario_cloud(pest, "pest_count", robust = TRUE)
```

## 17. `gs_variogram()`

**Soil pH classical estimator:**

``` r

emp_ph <- gs_variogram(soil, "pH", lag = 30, n_lags = 15)
```

**Yield directional variogram:**

``` r

emp_y <- gs_variogram(yld, "yield_t_ha", direction = c(0, 90))
```

**Salinity robust estimator:**

``` r

emp_sal <- gs_variogram(sal, "EC_dS_m", estimator = "cressie")
```

## 18. `gs_fit_variogram()`

**Soil spherical fit:**

``` r

vf_ph <- gs_fit_variogram(vgm_spec("Sph"), emp_ph)
```

**Yield exponential fit:**

``` r

vf_y <- gs_fit_variogram(vgm_spec("Exp"), emp_y)
```

**Salinity Gaussian sensitivity fit:**

``` r

vf_sal <- gs_fit_variogram(vgm_spec("Gau"), emp_sal, weights = "npairs")
```

## 19. `gs_fit()`

**Soil OK:**

``` r

fit_ph <- gs_fit(gs_spec(soil, "pH", variogram = vf_ph, method = "ok"))
```

**Yield IDW:**

``` r

fit_y_idw <- gs_fit(gs_spec(yld, "yield_t_ha", method = "idw", idp = 2))
```

**Salinity OK with local support:**

``` r

fit_sal <- gs_fit(gs_spec(sal, "EC_dS_m", variogram = vf_sal, neighborhood = nb(max_n = 16), method = "ok"))
```

## 20. `gs_predict()`

**Soil prediction grid:**

``` r

grid_ph <- gs_prediction_grid(soil, nx = 80, ny = 80)
pred_ph <- gs_predict(fit_ph, grid_ph)
```

**Soil kriging SE:**

``` r

se_ph <- gs_predict(fit_ph, grid_ph, type = "se")
```

**Salinity candidate sites:**

``` r

site_predictions <- gs_predict(fit_sal, candidate_sites_sf)
```

## 21. `gs_interpolate()`

**Rapid pH OK with automatic candidate variogram:**

``` r

fit_ph_auto <- gs_interpolate(soil, "pH", method = "ok", variogram = "auto")
```

**Yield IDW benchmark:**

``` r

fit_y_auto <- gs_interpolate(yld, "yield_t_ha", method = "idw", idp = 2)
```

**Salinity explicit variogram specification:**

``` r

fit_sal_exp <- gs_interpolate(sal, "EC_dS_m", method = "ok", variogram = vgm_spec("Exp"))
```

## 22. `gs_cv()`

**Soil OK LOOCV:**

``` r

cv_ph <- gs_cv(fit_ph)
```

**Yield IDW LOOCV:**

``` r

cv_y_idw <- gs_cv(fit_y_idw)
```

**Salinity OK LOOCV with selected metrics:**

``` r

cv_sal <- gs_cv(fit_sal, metrics = c("me", "rmse", "rms_std"))
```

## 23. `gs_compare()`

**OK versus IDW soil pH:**

``` r

fit_ph_idw <- gs_interpolate(soil, "pH", method = "idw")
gs_compare(OK = cv_ph, IDW = gs_cv(fit_ph_idw))
```

**Rank two OK structural candidates:**

``` r

gs_compare(Spherical = cv_sph, Exponential = cv_exp, criterion = "rmse", rank = TRUE)
```

**Compare yield and salinity candidate objects separately within their
own response analyses:**

``` r

yield_comparison <- gs_compare(IDW = cv_y_idw, OK = cv_y_ok)
```

## 24. `gs_diagnostics()`

**Soil fitted-model diagnostics:**

``` r

gs_diagnostics(fit_ph)
```

**Variogram fit diagnostics:**

``` r

gs_diagnostics(vf_ph)
```

**Salinity model diagnostics:**

``` r

gs_diagnostics(fit_sal)
```

## 25. `gs_prediction_grid()`

**Fixed cell size for soil mapping:**

``` r

grid_10 <- gs_prediction_grid(soil, resolution = 10)
```

**Fixed raster dimensions for yield:**

``` r

grid_y <- gs_prediction_grid(yld, nx = 120, ny = 80)
```

**Masked salinity prediction support:**

``` r

grid_sal <- gs_prediction_grid(sal, resolution = 20, mask = field_boundary_sf)
```

## 26. `transform_spec()`

**Soil pH Box-Cox specification:**

``` r

tr_ph <- transform_spec("boxcox")
```

**Log transformation for a positive nutrient concentration:**

``` r

tr_p <- transform_spec("log")
```

**Normal-score specification for a strongly skewed salinity teaching
example:**

``` r

tr_ec <- transform_spec("nst", options = nst_options(approx = "direct"))
```

## 27. `nst_options()`

**Direct empirical normal scores for soil phosphorus:**

``` r

nst_options(approx = "direct")
```

**Linear interpolation between empirical probabilities:**

``` r

nst_options(approx = "linear")
```

**Gaussian-kernel option for a smooth teaching transformation:**

``` r

nst_options(approx = "gaussian")
```

## 28. `gs_transform()`

**Transform soil pH and retain inversion state:**

``` r

soil_bc <- gs_transform(soil, pH, transform_spec("boxcox"))
```

**Back-transform the same observed values:**

``` r

soil_back <- gs_transform(
  soil_bc, pH,
  attr(soil_bc, "agrigeostat_transform"),
  inverse = TRUE
)
```

**Normal-score transform a positive salinity variable:**

``` r

sal_nst <- gs_transform(sal, EC_dS_m, transform_spec("nst"))
```

## 29. `decluster()`

**Declare 100-m cells for a preferential soil survey:**

``` r

dc100 <- decluster(cell = 100)
```

**Use finer cells in a dense yield-monitor sample:**

``` r

dc50 <- decluster(cell = 50)
```

**Rotate rectangular teaching cells when sampling orientation is
relevant:**

``` r

dc_rect <- decluster(cell = 80, aspect = 140/80, angle = 30)
```

## 30. `gs_decluster()`

**Compute soil-site weights:**

``` r

soil_dc <- gs_decluster(soil, pH, dc100)
```

**Inspect salinity weights under clustered sampling:**

``` r

sal_dc <- gs_decluster(sal, EC_dS_m, decluster(cell = 120))
```

**Compare weighted and unweighted descriptive means without deleting
observations:**

``` r

sum(soil_dc@weights * soil$pH)
mean(soil$pH)
```

## 31. `gs_detrend()`

**First-order yield trend:**

``` r

yld_tr1 <- gs_detrend(yld, yield_t_ha, order = 1)
```

**Quadratic soil trend before residual variography:**

``` r

soil_tr2 <- gs_detrend(soil, pH, order = 2)
```

**Third-order reconnaissance only when sampling support is adequate:**

``` r

sal_tr3 <- gs_detrend(sal, EC_dS_m, order = 3)
```

## 32. `meas_error()`

**Declare a laboratory analytical-error fraction:**

``` r

meas_error(fraction = 0.15)
```

**Declare an absolute error scale for an instrument example:**

``` r

meas_error(variance = 0.08^2)
```

**Explicitly state that no separate measurement-error component is being
modeled:**

``` r

meas_error(fraction = 0)
```

## 33. `gs_idw()`

**Soil pH baseline:**

``` r

grid_soil <- gs_prediction_grid(soil, resolution = 20)
idw_ph <- gs_idw(soil, pH, grid_soil, power = 2)
```

**Yield baseline with a steeper distance decay:**

``` r

grid_y <- gs_prediction_grid(yld, resolution = 20)
idw_y <- gs_idw(yld, yield_t_ha, grid_y, power = 3)
```

**Salinity baseline under a bounded neighborhood:**

``` r

idw_ec <- gs_idw(sal, EC_dS_m, gs_prediction_grid(sal, resolution = 25),
                 neighborhood = nb(radius = 300, max_n = 20))
```

## 34. `gs_polynomial()`

**Linear global fertility trend:**

``` r

poly1 <- gs_polynomial(soil, pH, grid_soil, order = 1)
```

**Quadratic yield trend:**

``` r

poly2 <- gs_polynomial(yld, yield_t_ha, grid_y, order = 2)
```

**Local quadratic surface for salinity reconnaissance:**

``` r

poly_local <- gs_polynomial(
  sal, EC_dS_m,
  gs_prediction_grid(sal, resolution = 25),
  order = 2, local = TRUE, span = 0.45
)
```

## 35. `gs_rbf()`

**Thin-plate spline soil surface:**

``` r

rbf_tps <- gs_rbf(soil, pH, grid_soil, kernel = "tps")
```

**Multiquadric yield surface:**

``` r

rbf_mq <- gs_rbf(yld, yield_t_ha, grid_y, kernel = "multiquadric", engine = "native")
```

**Spline-with-tension salinity surface:**

``` r

rbf_st <- gs_rbf(
  sal, EC_dS_m,
  gs_prediction_grid(sal, resolution = 25),
  kernel = "tension", engine = "native"
)
```

## 36. `gs_validate()`

**Spatial holdout validation for soil pH:**

``` r

fit_ph <- gs_spec(soil, "pH", method = "ok") |> gs_fit()
part_ph <- gs_subset(soil, p = 0.75, scheme = "spatial", seed = 260901)
val_ph <- gs_validate(fit_ph, part_ph)
```

**Random holdout sensitivity analysis:**

``` r

part_random <- gs_subset(soil, p = 0.75, scheme = "random", seed = 260901)
gs_validate(fit_ph, part_random)
```

**Independent external field campaign:**

``` r

# new_campaign_sf must contain pH and non-overlapping coordinates.
# gs_validate(fit_ph, new_campaign_sf)
```

## 37. `gs_subset()`

**Spatially separated soil split:**

``` r

gs_subset(soil, p = 0.75, scheme = "spatial", seed = 260901)
```

**Random salinity holdout:**

``` r

gs_subset(sal, p = 0.80, scheme = "random", seed = 260901)
```

**Group-preserving split for repeated plot identifiers:**

``` r

# gs_subset(repeated_plot_sf, p = 0.70, groups = "plot_id", seed = 260901)
```

## 38. `gs_engine_fit()`

**Inspect the native `gstat` ordinary-kriging fit:**

``` r

gs_engine_fit(fit_ph)
```

**Inspect a simple-kriging backend object:**

``` r

fit_sk <- gs_spec(soil, "pH", method = "sk", mean = mean(soil$pH)) |> gs_fit()
gs_engine_fit(fit_sk)
```

**Record an engine object for an audit without converting it:**

``` r

raw_engine <- gs_engine_fit(fit_ph)
class(raw_engine)
```

## Closing checklist

The 38-function 0.2.0 API is complete when each function has at least
three documented agronomic uses, a help page, unit tests for its input
contract, and numerical equivalence tests wherever it adapts a numerical
backend. This catalog addresses the example-coverage requirement; the
automated test and validation directories address the remaining release
contracts.

For the numerical core, `gstat` remains the authoritative backend
reference (Pebesma 2004). Space-time methods described in the `gstat`
literature (Gräler et al. 2016) are intentionally reserved for a later
`agriGeoStatFlow` release rather than being implied by the 0.2.0
examples.

## Version 0.3.0 additions

The examples below complete the three-example contract for functions
introduced in version 0.3.0. Optional-engine examples are guarded in
executable analyses with
[`requireNamespace()`](https://rdrr.io/r/base/ns-load.html).

## 39. `sampling_spec()`

**Spatially balanced soil survey:**

``` r

sampling_spec("balanced", n = 80, seed = 260901)
```

**cLHS digital-soil-mapping calibration campaign:**

``` r

sampling_spec("clhs", n = 120,
              covariates = c("elevation_m", "slope_deg", "ndvi", "twi"),
              seed = 260901)
```

**Hexagonal irrigation-sensor layout:**

``` r

sampling_spec("hexagonal", n = 60, seed = 260901)
```

## 40. `gs_inclusion_probs()`

**Prioritize wet topographic positions:**

``` r

cand <- gs_data("agri_sampling_covariates", coords=c("x","y"), crs=31985)
p_wet <- gs_inclusion_probs(cand, ~ twi, n=60)
```

**Balance elevation and vegetation information:**

``` r

p_env <- gs_inclusion_probs(cand, ~ elevation_m + ndvi, weights=c(1,2), n=80)
```

**Equal-probability finite population:**

``` r

p_eq <- gs_inclusion_probs(cand, n=50)
```

## 41. `gs_sample()`

**Spatially balanced fertility campaign:**

``` r

if (requireNamespace("BalancedSampling", quietly=TRUE))
  gs_sample(cand, n=60, method="balanced", probs=p_wet, seed=260901)
```

**cLHS soil-profile campaign:**

``` r

if (requireNamespace("clhs", quietly=TRUE))
  gs_sample(cand, n=80, method="clhs",
            covariates=c("elevation_m","slope_deg","ndvi","twi"), seed=260901)
```

**Regular sensor layout:**

``` r

gs_sample(cand, n=64, method="regular", seed=260901)
```

## 42. `gs_balance()`

**Diagnose a balanced soil sample:**

``` r

# gs_balance(design_bal)
```

**Compare local spacing of an irrigation-sensor design:**

``` r

# gs_balance(sensor_design, reference="srs")
```

**Audit spatial spread after field-site substitutions:**

``` r

# gs_balance(realized_design)
```

## 43. `gs_partition()`

**Compact local soil-model windows:**

``` r

gs_partition(soil, n_groups=6, min_n=8, seed=260901)
```

**Partition salinity monitoring locations:**

``` r

gs_partition(sal, n_groups=4, min_n=6, seed=260901)
```

**Organize candidate sites into field-crew zones:**

``` r

gs_partition(cand, n_groups=10, min_n=40, seed=260901)
```

## 44. `gs_next_campaign()`

**Add soil sites where OK uncertainty is high:**

``` r

# if (requireNamespace("BalancedSampling", quietly=TRUE))
#   gs_next_campaign(fit_ph, n=25, target="se", grid=candidate_points, seed=260901)
```

**Variance-targeted salinity infill with legacy protection:**

``` r

# gs_next_campaign(fit_ec, n=20, target="variance", grid=salinity_candidates,
#                  legacy=sal, protection_radius=100, seed=260901)
```

**Follow-up yield-soil sampling campaign:**

``` r

# gs_next_campaign(fit_yield, n=30, target="se", grid=field_candidates, seed=260901)
```

## 45. `gs_cross_variogram()`

**Soil pH and phosphorus cross-structure:**

``` r

gs_cross_variogram(soil, pH, "P_mg_dm3")
```

**pH with clay and organic matter:**

``` r

gs_cross_variogram(soil, pH, c("clay_g_kg","OM_g_kg"))
```

**Directional pH-phosphorus cross-variogram:**

``` r

gs_cross_variogram(soil, pH, "P_mg_dm3", direction=45)
```

## 46. `gs_lmc()`

**Spherical pH-phosphorus LMC:**

``` r

xv_ph_p <- gs_cross_variogram(soil, pH, "P_mg_dm3")
lmc_ph_p <- gs_lmc(xv_ph_p, models="Sph")
```

**Exponential pH-clay LMC:**

``` r

xv_ph_clay <- gs_cross_variogram(soil, pH, "clay_g_kg")
gs_lmc(xv_ph_clay, models="Exp")
```

**Three-variable soil LMC:**

``` r

xv_multi <- gs_cross_variogram(soil, pH, c("P_mg_dm3","OM_g_kg"))
gs_lmc(xv_multi, models="Sph")
```

## 47. `gs_interpolate_multi()`

**Cokrig pH using phosphorus:**

``` r

fit_cok_p <- gs_interpolate_multi(soil, pH, "P_mg_dm3")
```

**Cokrig pH using clay and organic matter:**

``` r

fit_cok_soil <- gs_interpolate_multi(soil, pH, c("clay_g_kg","OM_g_kg"))
```

**Use a pre-fitted LMC rather than automatic LMC construction:**

``` r

fit_cok_manual <- gs_interpolate_multi(soil, pH, "P_mg_dm3", variogram=lmc_ph_p)
```

## 48. `gs_indicator()`

**Two acidity thresholds:**

``` r

ik_ph <- gs_indicator(soil, pH, thresholds=c(5.5,6.0))
```

**High-phosphorus probability thresholds:**

``` r

ik_p <- gs_indicator(soil, P_mg_dm3, thresholds=c(15,20,25))
```

**Salinity threshold family:**

``` r

ik_ec <- gs_indicator(sal, EC_dS_m, thresholds=c(1.5,2.0,2.5))
```

## 49. `gs_probability()`

**Probability of soil acidity:**

``` r

pk_ph <- gs_probability(soil, pH, threshold=5.5)
```

**Probability of phosphorus below a management threshold:**

``` r

pk_p <- gs_probability(soil, P_mg_dm3, threshold=18)
```

**Probability of salinity below a crop-specific threshold:**

``` r

pk_ec <- gs_probability(sal, EC_dS_m, threshold=2.0)
```

## 50. `gs_disjunctive()`

The 0.3.0 function is release-gated. These examples show validation
calls, not certified production analyses.

**Acidity DK validation fixture:**

``` r

# gs_disjunctive(soil, pH, thresholds=c(5.5,6.0),
#                n_hermite=20, allow_experimental=TRUE)
```

**Phosphorus DK validation fixture:**

``` r

# gs_disjunctive(soil, P_mg_dm3, thresholds=c(15,25),
#                n_hermite=20, allow_experimental=TRUE)
```

**Salinity DK validation fixture:**

``` r

# gs_disjunctive(sal, EC_dS_m, thresholds=c(1.5,2.5),
#                n_hermite=20, allow_experimental=TRUE)
```

## 51. `gs_check_bivariate()`

**Screen pH normal-score nearest-neighbor pairs:**

``` r

gs_check_bivariate(soil, pairs="pH", simulations=999, seed=260901)
```

**Screen phosphorus before experimental DK:**

``` r

gs_check_bivariate(soil, pairs="P_mg_dm3", simulations=999, seed=260901)
```

**Screen salinity before experimental DK:**

``` r

gs_check_bivariate(sal, pairs="EC_dS_m", simulations=999, seed=260901)
```

## 52. `geom_3d()`

**Soil carbon by depth:**

``` r

g_soc <- geom_3d(depth_mid_cm, z_sign="down", z_units="cm")
```

**Salinity profile:**

``` r

g_ec <- geom_3d(depth_mid_cm, z_sign="down", z_units="cm")
```

**Penetrometer elevation:**

``` r

g_pr <- geom_3d(elevation_m, z_sign="up", z_units="m")
```

## 53. `dirs_3d()`

**Horizontal and vertical SOC continuity:**

``` r

d_soc <- dirs_3d(c(0,90), c(0,45))
```

**Irrigation salinity transects:**

``` r

d_ec <- dirs_3d(c(0,90), c(0,60))
```

**Compaction structure:**

``` r

d_pr <- dirs_3d(c(45,135), c(0,90))
```

## 54. `aniso_3d()`

**Strong soil vertical anisotropy:**

``` r

a_soc <- aniso_3d(ratio_h=.8, ratio_v=.08)
```

**Salinity:**

``` r

a_ec <- aniso_3d(azimuth=90, ratio_h=.6, ratio_v=.12)
```

**Root-zone resistance:**

``` r

a_pr <- aniso_3d(azimuth=45, ratio_h=.7, ratio_v=.2)
```

## 55. `depth_function()`

**SOC standard depths:**

``` r

df_soc <- depth_function(c(5,15,30,60,100), method="equal_area_spline")
```

**Layerwise salinity:**

``` r

df_ec <- depth_function(c(10,30,60,90), method="layerwise")
```

**No extrapolation for compaction:**

``` r

df_pr <- depth_function(c(5,15,25,35), extrapolate=FALSE)
```

## 56. `gs_depth_standardise()`

**SOC horizons:**

``` r

std_soc <- gs_depth_standardise(profiles, top_cm, bottom_cm, SOC_g_kg, c(5,15,30,60), profile_id, method="layerwise")
```

**EC horizons:**

``` r

std_ec <- gs_depth_standardise(profiles, top_cm, bottom_cm, EC_dS_m, c(5,30,60), profile_id, method="layerwise")
```

**Bulk density:**

``` r

std_bd <- gs_depth_standardise(profiles, top_cm, bottom_cm, bulk_density_Mg_m3, c(5,15,30), profile_id, method="layerwise")
```

## 57. `gs_validate_3d()`

**Validate SOC geometry:**

``` r

gs_validate_3d(profiles, g_soc)
```

**Validate EC geometry:**

``` r

gs_validate_3d(profiles, g_ec)
```

**Validate depth-function route:**

``` r

gs_validate_3d(profiles, df_soc)
```

## 58. `gs_voxel_grid()`

**SOC cube:**

``` r

vox_soc <- gs_voxel_grid(profiles, nx=40, ny=40, z=c(5,15,30,60,100), geometry=g_soc)
```

**EC cube:**

``` r

vox_ec <- gs_voxel_grid(profiles, nx=30, ny=30, z=c(10,30,60), geometry=g_ec)
```

**Fine root-zone cube:**

``` r

vox_root <- gs_voxel_grid(profiles, nx=50, ny=50, z=seq(5,50,5), geometry=g_soc)
```

## 59. `gs_slice()`

**Topsoil SOC:**

``` r

gs_slice(vox_soc_pred, depth=15)
```

**Subsoil salinity:**

``` r

gs_slice(vox_ec_pred, depth=60)
```

**Deep SOC:**

``` r

gs_slice(vox_soc_pred, depth=100)
```

## 60. `gs_section()`

**North-south SOC section:**

``` r

gs_section(vox_soc_pred, "NS")
```

**East-west salinity section:**

``` r

gs_section(vox_ec_pred, "EW")
```

**Section at a specific easting:**

``` r

gs_section(vox_soc_pred, "NS", at=500300)
```

## 61. `gs_write_ncdf()`

**SOC product:**

``` r

# gs_write_ncdf(vox_soc_pred, "soc_3d.nc")
```

**Salinity product:**

``` r

# gs_write_ncdf(vox_ec_pred, "ec_3d.nc")
```

**Overwrite an audited temporary file:**

``` r

# gs_write_ncdf(vox_soc_pred, tempfile(fileext=".nc"), overwrite=TRUE)
```

### Version 0.5.0: Spatiotemporal Geostatistics

## 62. `st_spec()`

1.  Declare weekly soil-moisture monitoring in days.
2.  Declare hourly greenhouse temperature monitoring.
3.  Declare weekly disease-surveillance visits without converting their
    unit silently.

## 63. `st_cov()`

1.  Specify a separable soil-moisture covariance.
2.  Specify a product-sum salinity covariance.
3.  Specify a metric soil-temperature covariance with reported
    space-time anisotropy.

## 64. `gs_variogram_st()`

1.  Estimate space-time dependence of soil moisture.
2.  Estimate space-time dependence of electrical conductivity.
3.  Estimate space-time dependence of crop-canopy temperature.

## 65. `gs_fit_st()`

1.  Fit a separable irrigation-monitoring model.
2.  Fit a sum-metric salinity-monitoring model.
3.  Compare fitted structures for repeated crop-health observations.

## 66. `gs_predict_st()`

1.  Predict soil moisture over field locations and dates.
2.  Map salinity standard error through a monitoring campaign.
3.  Predict crop-temperature conditions at withheld monitoring times.

## 67. `gs_temporal_grid()`

1.  Build a biweekly soil-moisture prediction cube.
2.  Build a weekly salinity map sequence.
3.  Build an hourly greenhouse monitoring grid when the observation
    support justifies it.

## 68. `spcv_blocks()`

**Soil carbon transfer:** hold out entire spatial blocks before
refitting.

``` r

spcv_blocks(k = 5, buffer = 50)
```

**Yield mapping:** use a declared 200 m block size.

``` r

spcv_blocks(size = 200, reps = 5)
```

**Salinity monitoring:** repeat blocked partitions to assess validation
instability.

``` r

spcv_blocks(k = 4, reps = 10)
```

## 69. `spcv_kmeans()`

**Irregular soil survey:** cluster sampling coordinates into five test
regions.

``` r

spcv_kmeans(k = 5, scale = TRUE)
```

**Orchard sampling:** repeat coordinate clusters under a fixed seed in
[`gs_cv()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md).

``` r

spcv_kmeans(k = 4, reps = 5)
```

**Pest scouting:** construct spatial clusters when rectangular blocks
fit the field poorly.

``` r

spcv_kmeans(k = 6)
```

## 70. `spcv_buffer()`

**Soil pH:** evaluate predictions with no training point within 100 m.

``` r

spcv_buffer(100)
```

**Yield:** test one location at a time with a 30 m exclusion radius.

``` r

spcv_buffer(30, leave_one = TRUE)
```

**Salinity:** evaluate a subset of buffered targets.

``` r

spcv_buffer(150, reps = 20, leave_one = FALSE)
```

## 71. `spcv_ltlo()`

**Irrigation sensors:** leave sensor and campaign groups out jointly.

``` r

spcv_ltlo("sensor_id", "campaign")
```

**Disease surveillance:** add temporal separation around held-out
visits.

``` r

spcv_ltlo("site", "visit", buffer_time = 7)
```

**Soil moisture:** combine location exclusion with a 100 m spatial
buffer.

``` r

spcv_ltlo("sensor_id", "campaign", buffer_space = 100)
```

## 72. `gs_simulate()`

**Soil phosphorus:** generate conditional realizations on a management
grid.

``` r

gs_simulate(fit_p, grid, nsim = 200, seed = 260901)
```

**Soil pH:** generate a restricted unconditional ensemble for a
parametric experiment.

``` r

gs_simulate(fit, soil, nsim = 200, conditional = FALSE, seed = 260901)
```

**Salinity:** produce conditional realizations for threshold-area
propagation.

``` r

gs_simulate(fit_ec, grid_ec, nsim = 100, seed = 260901)
```

## 73. `gs_bootstrap()`

**Soil carbon:** propagate covariance-refit variability.

``` r

gs_bootstrap(fit_c, grid, n = 500, scheme = "variogram", seed = 260901)
```

**Soil pH:** run a full parametric response-and-covariance refit
experiment.

``` r

gs_bootstrap(fit, grid, n = 500, scheme = "parametric", seed = 260901)
```

**Yield mapping:** assess prediction stability after deleting spatial
blocks.

``` r

gs_bootstrap(fit_y, grid_y, n = 50, scheme = "spatial_blocks", seed = 260901)
```

## 74. `gs_uncertainty()`

**Kriging SE:** retain the conditional standard-error source explicitly.

``` r

gs_uncertainty(fit, "se", newdata = grid)
```

**Conditional simulation interval:** summarize pointwise 90% quantiles.

``` r

gs_uncertainty(sim, "interval", level = 0.90)
```

**Simulation study coverage:** compare intervals with known generating
truth.

``` r

gs_uncertainty(boot, "coverage", level = 0.90, truth = truth)
```

### Version 0.7.0: Bayesian Model-Based Geostatistics

## 75. `prior_spec()`

**SOC spatial scale:** express a prior belief that practical spatial
range is near 800 m.

``` r

prior_spec(range=list(value=800,prob=.05),sigma=3,fixed=5)
```

**Disease surface:** use stronger regularization for a binary response.

``` r

prior_spec(range=600,sigma=1,fixed=2.5)
```

**Teaching analysis:** start from documented data-scaled reference
settings.

``` r

prior_spec(reference=TRUE)
```

## 76. `mesh_auto()`

1.  Propose a balanced mesh for SOC mapping.
2.  Use a conservative mesh for a sparse disease survey.
3.  Use a fast exploratory mesh before a full sensitivity analysis.

## 77. `gs_bayes()`

1.  Fit a Gaussian SOC surface with INLA-SPDE.
2.  Fit an HSGP canopy-temperature model with brms.
3.  Fit a repeated soil-moisture GP with spTimer after verifying a
    complete panel.

## 78. `gs_prior_predictive()`

1.  Check whether SOC priors generate agronomically plausible
    concentrations.
2.  Check canopy-temperature prior outcomes before observing the fitted
    posterior.
3.  Check disease-model priors for implausible near-certain prevalence.

## 79. `gs_posterior_predict()`

1.  Produce posterior predictive SOC intervals at unsampled points.
2.  Produce disease probability summaries over a management grid.
3.  Compare posterior uncertainty along a field transect.

## 80. `gs_pp_check()`

1.  Compare observed and replicated SOC distributions.
2.  Inspect residual spatial structure after Bayesian fitting.
3.  Check empirical coverage in a simulation experiment with known
    truth.

## 81. `gs_loo()`

1.  Compare compatible brms SOC formulas with PSIS-LOO.
2.  Compare HSGP basis choices when the likelihood and observations are
    identical.
3.  Flag influential sites through Pareto-k diagnostics before reporting
    a ranking.

## 82. `gs_bayes_diagnostics()`

1.  Check R-hat and ESS for a brms spatial model.
2.  Inspect WAIC/CPO diagnostics for INLA without inventing R-hat.
3.  Inspect effective sample size for a Gaussian spBayes model.

### Version 0.8.0: Geo-Machine Learning + Residual Kriging

## 83. `ml_ranger()`

**Yield QRF:** define 5th, 50th, and 95th conditional quantiles for
field-yield mapping.

``` r

ml_ranger(num_trees=1000L, quantiles=c(.05,.5,.95))
```

**SOC mapping:** reduce terminal-node size for a deliberately tested
fine-scale forest.

``` r

ml_ranger(mtry=4, min_node_size=3L, num_trees=1500L)
```

**Reproducible teaching fit:** force a single ranger thread and
permutation importance.

``` r

ml_ranger(num_threads=1L, importance="permutation")
```

## 84. `gs_ml()`

**Yield mapping:** fit a spatially validated QRF from NDVI, terrain,
salinity, texture, and moisture.

``` r

# gs_ml(d, yield_t_ha, predictors=preds, resampling=spcv_blocks(k=5), seed=260901)
```

**Soil carbon:** fit SOC from terrain and proximal/remote covariates
under coordinate-cluster validation.

``` r

# gs_ml(d, SOC_g_kg, predictors=preds, resampling=spcv_kmeans(k=5), seed=260902)
```

**Buffered transfer test:** fit a model whose validation excludes
neighboring training observations.

``` r

# gs_ml(d, yield_t_ha, predictors=preds, resampling=spcv_buffer(150), seed=260903)
```

## 85. `gs_ml_tune()`

**Yield tuning:** compare candidate `mtry` and terminal-node sizes under
blocked CV.

``` r

# gs_ml_tune(fit_ml, grid=expand.grid(mtry=2:4,min_node_size=c(3,5,10)))
```

**SOC tuning:** rank candidate forests by spatial-CV RMSE.

``` r

# gs_ml_tune(fit_soc, metric="rmse", seed=260904)
```

**Bias-sensitive screen:** inspect mean error while retaining the full
candidate table.

``` r

# gs_ml_tune(fit_ml, metric="me", seed=260905)
```

## 86. `gs_residual_kriging()`

**Yield residual structure:** krige out-of-fold residuals after a QRF
mean function.

``` r

# gs_residual_kriging(fit_ml, crossfit=TRUE)
```

**SOC hybrid mapping:** add residual ordinary kriging only after
inspecting cross-fitted spatial structure.

``` r

# gs_residual_kriging(fit_soc, variogram="auto", crossfit=TRUE)
```

**Sensitivity analysis:** deliberately compare the discouraged in-sample
residual route with the cross-fitted default.

``` r

# gs_residual_kriging(fit_ml, crossfit=FALSE)
```

## 87. `gs_aoa()`

**Yield transferability:** map DI/AOA across the intended prediction
covariates.

``` r

# gs_aoa(fit_ml, predictor_grid)
```

**SOC survey expansion:** identify landscape combinations not
represented in the calibration sample.

``` r

# gs_aoa(fit_soc, regional_covariates)
```

**Audited threshold sensitivity:** apply a declared DI threshold without
changing the underlying CAST calculation.

``` r

# gs_aoa(fit_ml, predictor_grid, threshold=0.8)
```

## 88. `gs_explain()`

**Permutation importance:** rank the predictors used by a yield QRF
while retaining the spatial-caution metadata.

``` r

# gs_explain(fit_ml, "permutation")
```

**NDVI partial dependence:** summarize the fitted mean-function
association across an NDVI grid.

``` r

# gs_explain(fit_ml, "pdp", variables="ndvi")
```

**Salinity ALE:** summarize local accumulated effects of electrical
conductivity without interpreting them causally.

``` r

# gs_explain(fit_ml, "ale", variables="EC_dS_m")
```

### Version 0.9.0: Automation + Engine Registry + Python Bridge

## 89. `auto_search()`

**Soil phosphorus model space:** compare log/no transform, three
variogram families and isotropy/anisotropy.

``` r

auto_search(transforms=c("none","log"), models=c("Sph","Exp","Mat"), anisotropy=c(FALSE,TRUE), methods="ok", max_candidates=20L)
```

**Yield directional screen:** compare spherical and exponential
covariance under isotropic and directional proposals.

``` r

auto_search(transforms="none", models=c("Sph","Exp"), anisotropy=c(FALSE,TRUE), methods="ok")
```

**Irrigation salinity teaching search:** bound a deliberately small
candidate set before fitting.

``` r

auto_search(transforms=c("none","log"), models="Exp", anisotropy=FALSE, methods=c("ok","idw"), max_candidates=10L)
```

## 90. `gs_auto()`

**Soil P blocked validation:** fit the declared candidate portfolio
under spatially separated folds.

``` r

# gs_auto(soil, P_mg_dm3, search=s, resampling=spcv_blocks(k=5), seed=260901)
```

**Yield anisotropy comparison:** retain all successful, pruned and
failed candidates rather than only the winner.

``` r

# gs_auto(yield_pts, yield_t_ha, search=s_yield, criterion="rmse", seed=260902)
```

**Salinity portfolio audit:** use a buffer to test transfer away from
nearby monitoring sites.

``` r

# gs_auto(salinity, EC_dS_m, search=s_ec, resampling=spcv_buffer(100), seed=260903)
```

## 91. `gs_rank_models()`

**Prediction-focused ranking:** emphasize RMSE while penalizing absolute
bias.

``` r

# gs_rank_models(auto, criteria=c("rmse","abs_me"), weights=c(.75,.25))
```

**Pareto screen:** identify candidates not dominated simultaneously on
RMSE and bias.

``` r

# gs_rank_models(auto, criteria=c("rmse","abs_me"), pareto=TRUE)
```

**Teaching tie audit:** demonstrate deterministic candidate-id ordering
under exact metric ties.

``` r

# gs_rank_models(compare, criteria="rmse", pareto=FALSE)
```

## 92. `geostat_engines()`

**3D soil planning:** identify engines whose registry advertises 3D
capability.

``` r

geostat_engines(capability="3d")
```

**Laboratory R inventory:** list currently available R engines without
attaching them.

``` r

geostat_engines(python=FALSE, available=TRUE)
```

**Python benchmark planning:** inspect optional Python geostatistical
packages only when requested.

``` r

geostat_engines(python=TRUE)
```

## 93. `gs_py_status()`

**GSTools benchmark:** record whether GSTools and its version are
available before a simulation comparison.

``` r

gs_py_status()
```

**PyKrige 3D comparison:** inspect a named project environment before
executing any adapter gate.

``` r

# gs_py_status("r-agrigeostatflow")
```

**Bayesian benchmark record:** preserve PyMC availability and
interpreter metadata before a cross-language study.

``` r

# subset(gs_py_status(), package=="pymc")
```

## 94. `gs_py_install()`

**Dedicated geostatistics environment:** create an opt-in virtualenv for
GSTools and PyKrige.

``` r

# gs_py_install("r-agrigeostatflow", packages=c("gstools","pykrige"))
```

**Simulation teaching environment:** add GStatSim and scikit-gstat
explicitly.

``` r

# gs_py_install("r-agrigeostatflow", packages=c("gstatsim","scikit-gstat"))
```

**Clean benchmark rebuild:** recreate a disposable environment before a
frozen adapter test.

``` r

# gs_py_install("r-agrigeostatflow-test", recreate=TRUE, packages=c("pykrige"))
```

## 95. `gs_provenance()`

**Soil phosphorus archive:** fingerprint the automated portfolio used
for the final map.

``` r

# gs_provenance(auto_p, "json")
```

**Field-season comparison:** compare provenance hashes from two annual
yield analyses.

``` r

# identical(gs_provenance(fit_2026)$sha256, gs_provenance(fit_2027)$sha256)
```

**Thesis software record:** export a concise text fingerprint for a
Bayesian or Geo-ML fitted object without embedding raw observations.

``` r

# gs_provenance(fit, "text")
```

## Version 1.0.0 communication and reproducibility

### `gs_table()`

``` r

# 1. Soil paper: preserve full-precision variogram parameters in a data frame.
gs_table(fitted_variogram, component = "model", format = "data.frame")

# 2. Spatial validation: create a Markdown metrics table for a thesis.
gs_table(cv, component = "metrics", format = "markdown", digits = 3)

# 3. Automated soil-mapping portfolio: export the candidate ledger to Word-oriented output.
gs_table(auto, component = "candidates", format = "flextable")
```

### `gs_plot()`

``` r

# 1. Soil fertility: empirical/fitted variogram figure.
gs_plot(fitted_variogram)

# 2. Yield mapping: observed-versus-predicted spatial-CV diagnostic.
gs_plot(cv, type = "observed_predicted")

# 3. Salinity mapping: export a publication raster at 600 dpi.
gs_plot(salinity_surface, file = "salinity.tiff", dpi = 600)
```

### `gs_report()`

``` r

# 1. Soil pH: methods/validation/limitations Markdown skeleton.
gs_report(fit, "soil_pH.md", title = "Soil pH spatial analysis")

# 2. Irrigation monitoring: Quarto source for a space-time analysis.
gs_report(st_fit, "irrigation.qmd", format = "qmd")

# 3. Precision agriculture: validation report with provenance fingerprint.
gs_report(cv, "yield_validation.md", include_provenance = TRUE)
```

### `gs_reproducibility_bundle()`

``` r

# 1. Publication supplement without confidential farm coordinates.
gs_reproducibility_bundle(cv, "public_bundle", include_data = FALSE)

# 2. Internal 3D SOC archive including data when governance permits it.
gs_reproducibility_bundle(voxel, "internal_3d_bundle", include_data = TRUE)

# 3. Sampling campaign decision archive with session metadata.
gs_reproducibility_bundle(design, "sampling_bundle", include_session = TRUE)
```

### `gs_tour()`

``` r

# 1. Introductory soil-fertility mapping class.
gs_tour("soil_mapping")

# 2. 3D soil-profile laboratory with a lightweight fixture summary.
gs_tour("3d_soil", run = TRUE, seed = 260901)

# 3. Spatial-sampling design class before students fit prediction models.
gs_tour("sampling")
```

Gräler, Benedikt, Edzer Pebesma, and Gerard Heuvelink. 2016.
“Spatio-Temporal Interpolation Using Gstat.” *The R Journal* 8 (1):
204–18. <https://doi.org/10.32614/RJ-2016-014>.

Pebesma, Edzer J. 2004. “Multivariable Geostatistics in s: The Gstat
Package.” *Computers & Geosciences* 30 (7): 683–91.
<https://doi.org/10.1016/j.cageo.2004.03.012>.
