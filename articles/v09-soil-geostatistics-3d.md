# agriGeoStatFlow 0.4.0: Soil Geostatistics in Three Dimensions

## 1. Why a 3D soil workflow needs an explicit geometry contract

Soil observations are commonly reported by horizons rather than at
points with a single vertical coordinate. A profile may contain
measurements for 0-10, 10-30, 30-60 and deeper intervals, while another
profile may use different boundaries. Horizontal coordinates may be
expressed in metres, but horizon depths may be stored in centimetres. In
addition, soil science normally treats depth as positive downward,
whereas three-dimensional Cartesian geometry treats the positive
vertical direction as upward.

Those details are not bookkeeping. If a 120 cm depth is passed to a
three-dimensional covariance model as though it were 120 m, the fitted
vertical range is scientifically meaningless. If depth-positive-down is
mixed with elevation-positive-up, dip angles and anisotropy directions
can be reversed. `agriGeoStatFlow` 0.4.0 therefore requires an explicit
`GeometrySpec` before full 3D fitting.

The governing rule is:

**declare the support and vertical convention before estimating spatial
structure.**

The package offers two complementary routes. A **2.5D route** first
harmonizes horizon values to common depth intervals and then models
those supports. A **full 3D route** treats x, y and z jointly after
converting z to a common metric and sign convention. The literature
contains examples of both strategies. Equal-area quadratic smoothing
splines preserve horizon-average information while producing continuous
depth functions (Bishop et al. 1999), while profile-depth-function
approaches can be combined with kriging to represent horizontal and
vertical variation (Chen et al. 2015). Modern soil monitoring also
increasingly treats depth as a first-class spatial dimension
(Helfenstein et al. 2024).

## 2. Learning objectives

After this vignette, the reader should be able to:

1.  identify whether a soil dataset contains horizon support or
    point-like depth support;
2.  declare depth-positive-down or elevation-positive-up explicitly;
3.  convert vertical units to the horizontal coordinate scale without
    changing the user-facing data silently;
4.  harmonize irregular soil horizons to standard depth intervals;
5.  estimate directional 3D variograms using azimuth and dip;
6.  specify geometric anisotropy in three dimensions;
7.  fit and validate a 3D ordinary-kriging model with the `gstat`
    backend;
8.  construct a voxel prediction grid and interpret its memory
    implications;
9.  extract horizontal slices and vertical sections without confusing
    visualization with independent evidence;
10. export a voxel product to NetCDF with vertical metadata;
11. compare 2.5D and full-3D workflows as scientific alternatives rather
    than assuming one is universally superior;
12. report the vertical support, scaling and anisotropy assumptions
    required to reproduce the analysis.

## 3. Teaching data

Version 0.4.0 adds the frozen synthetic dataset `agri_soil_profiles`. It
contains 36 profiles and six horizons per profile, for 216 horizon
records. The master seed is `260901`. The values are generated for
teaching and validation and are not field evidence.

``` r

profiles <- gs_data(
  "agri_soil_profiles",
  coords = c("x", "y"),
  crs = 31985
)

head(profiles)
```

Important columns include:

| Column                | Meaning                                     |
|-----------------------|---------------------------------------------|
| `profile_id`          | persistent soil-profile identifier          |
| `top_cm`, `bottom_cm` | horizon limits in cm                        |
| `depth_mid_cm`        | horizon midpoint in cm                      |
| `SOC_g_kg`            | synthetic soil organic carbon concentration |
| `EC_dS_m`             | synthetic electrical conductivity           |
| `clay_g_kg`           | synthetic clay concentration                |
| `bulk_density_g_cm3`  | synthetic bulk density                      |
| `pH`                  | synthetic pH                                |

The repeated x-y coordinates are expected because each profile
contributes several depths. What is not acceptable is a duplicated x-y-z
record for the same vertical support unless the analyst has a declared
replicate model.

## 4. Decide first: horizon support or point depth?

A horizon mean represents an interval, not an infinitesimal depth point.
Treating every horizon mean as if it were measured exactly at its
midpoint can be a useful approximation for exploratory full-3D work, but
it changes the support of the observation. The package therefore keeps
depth harmonization explicit.

If the scientific target is a set of standard layers such as 0-5, 5-15,
15-30, 30-60, 60-100 and 100-200 cm, begin with a depth-function
specification:

``` r

df_spec <- depth_function(
  depths = c(0, 5, 15, 30, 60, 100, 200),
  method = "equal_area_spline",
  extrapolate = FALSE
)
```

If each record can defensibly be represented by a vertical coordinate,
declare full 3D geometry:

``` r

g3 <- geom_3d(
  z = depth_mid_cm,
  z_sign = "down",
  z_units = "cm"
)
```

Because the horizontal CRS is metric,
[`geom_3d()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
records the conversion from cm to m. The original depth column remains
in centimetres in the user object; the conversion is applied at the
engine boundary and recorded in provenance.

## 5. Harmonize horizons to common depth intervals

### 5.1 Layerwise overlap-weighted route

The layerwise method is deterministic. It calculates the overlap between
each observed horizon and each requested standard interval and computes
an overlap-weighted value where support exists.

``` r

soc_layer <- gs_depth_standardise(
  profiles,
  top = top_cm,
  bottom = bottom_cm,
  response = SOC_g_kg,
  depths = c(0, 5, 15, 30, 60, 100, 200),
  id = profile_id,
  method = "layerwise"
)
```

This method does not invent a continuous depth function. It is
appropriate when the purpose is to aggregate existing horizon support
into a common set of depth layers and the horizon boundaries provide
adequate coverage.

### 5.2 Equal-area mass-preserving spline route

When `mpspline2` is installed, the equal-area route implements the
mass-preserving spline family associated with Bishop, McBratney and
Laslett (Bishop et al. 1999). The fitted curve is constrained so the
mean over a horizon remains consistent with the observed bulk-horizon
value.

``` r

if (requireNamespace("mpspline2", quietly = TRUE)) {
  soc_spline <- gs_depth_standardise(
    profiles,
    top = top_cm,
    bottom = bottom_cm,
    response = SOC_g_kg,
    depths = c(0, 5, 15, 30, 60, 100, 200),
    id = profile_id,
    method = "equal_area_spline",
    lam = 0.1
  )
}
```

The package does not silently substitute the layerwise algorithm when
`mpspline2` is unavailable. An unavailable scientific backend is
reported as an explicit engine error.

### 5.3 What to check

Before using standardized layers, inspect at least:

- whether the requested depth range lies inside the observed profile
  range;
- whether horizons overlap or contain gaps;
- whether units are consistent across profiles;
- whether spline predictions remain scientifically plausible for bounded
  variables;
- whether the target variable is an intensive concentration, a
  volumetric property, or a stock quantity requiring bulk density and
  thickness.

Standardizing SOC concentration is not the same as calculating SOC
stock. A stock requires the appropriate mass-per-area calculation,
including bulk density, layer thickness and any correction required by
the scientific protocol.

## 6. Validate the 3D geometry before variography

``` r

g3 <- geom_3d(
  z = depth_mid_cm,
  z_sign = "down",
  z_units = "cm"
)

check3 <- gs_validate_3d(
  profiles,
  geometry = g3
)

check3@checks
```

The validation checks projected CRS, finite vertical coordinates,
explicit units and duplicated xyz combinations. Geographic longitude and
latitude are rejected for full 3D Euclidean modelling because degrees
and vertical metric units cannot be combined into a meaningful
three-dimensional distance without an explicit transformation.

Internally, a depth of 30 cm is represented as `z = -0.30` m when the
horizontal CRS is in metres. That transformation preserves distance
while aligning the coordinate system with positive-up Cartesian
geometry. It is stored in the `GeometrySpec` so prediction grids can be
converted back to the user’s positive-down convention.

## 7. Directional 3D variography

A single omnidirectional variogram can hide the dominant feature of many
soil datasets: horizontal correlation often extends much farther than
vertical correlation. The 0.4.0 direction contract follows the `gstat`
definitions of azimuth and dip.

``` r

dirs <- dirs_3d(
  azimuth = c(0, 90),
  dip = c(0, -45, 45),
  tol_hor = 22.5,
  tol_ver = 22.5
)
```

[`dirs_3d()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
expands the azimuth-by-dip combinations and returns a `Direction3DSpec`.
Horizontal azimuth uses degrees clockwise from North. Dip is expressed
relative to the horizontal plane. The package passes those values to the
`alpha`, `beta`, `tol.hor` and `tol.ver` arguments of
[`gstat::variogram()`](https://r-spatial.github.io/gstat/reference/variogram.html).

``` r

emp3 <- gs_variogram(
  profiles,
  SOC_g_kg,
  geometry = g3,
  direction = dirs,
  n_lags = 12
)

emp3@data
```

A directional panel should be interpreted through the number of pairs as
well as the apparent shape. Deep soil profiles may provide many vertical
pairs but relatively few pairs at particular combinations of horizontal
lag, azimuth and dip. A visually smooth curve based on sparse bins is
not stronger evidence than a noisier curve supported by many pairs.

## 8. Three-dimensional anisotropy

The `gstat` convention uses five anisotropy values in three dimensions:
principal azimuth, dip, third rotation angle and two minor-to-major
range ratios. `agriGeoStatFlow` exposes those quantities through
[`aniso_3d()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md).

``` r

a3 <- aniso_3d(
  azimuth = 0,
  dip = 0,
  roll = 0,
  ratio_h = 0.70,
  ratio_v = 0.10
)
```

Here `ratio_v = 0.10` means that the relevant minor range is ten percent
of the major range. Ratios are therefore constrained to `(0, 1]`; a
value greater than one is rejected rather than silently inverted.

The third angle is treated conservatively:

``` r

# Blocked by default
aniso_3d(roll = 20)

# Explicit expert opt-in
aniso_3d(roll = 20, allow_roll = TRUE)
```

The reason is not that a third rotation is mathematically illegitimate.
The current `gstat` documentation explicitly notes the history of the
GSLIB third-angle convention and cautions about its interpretation. In
most soil-profile teaching examples a zero roll is sufficient, so the
package makes that route the safe default.

## 9. Fit a full 3D model

A transparent teaching fit can use a fixed variogram model rather than
automatic fitting, which makes backend equivalence easy to test.

``` r

v3 <- vgm_spec(
  models = "Sph",
  nugget = 0.20,
  psill = 2.0,
  range = 350,
  anisotropy = aniso_3d(
    azimuth = 0,
    dip = 0,
    ratio_h = 0.8,
    ratio_v = 0.08
  ),
  fit = FALSE
)

spec3 <- gs_spec(
  profiles,
  SOC_g_kg,
  geometry = g3,
  variogram = v3,
  method = "ok"
)

fit3 <- gs_fit(spec3)
```

In a real analysis, the chosen range and anisotropy require empirical
support. A horizontal range of hundreds of metres and a vertical range
of decimetres can occur in soil applications, but no default ratio is
biologically universal. The scale depends on soil-forming processes,
management, landscape and sampling design.

## 10. Build a voxel prediction grid

A voxel product is an x-y-z array. Its size increases multiplicatively
with each dimension, so a seemingly modest 2D grid can become expensive
when dozens of depth layers are added.

``` r

vox_grid <- gs_voxel_grid(
  fit3,
  nx = 60,
  ny = 50,
  z = seq(5, 150, by = 5),
  chunk = 10000
)
```

The z values are expressed in the user convention, here centimetres of
depth positive downward. The prediction adapter converts each voxel
centre to the internal positive-up metric coordinate only when
communicating with the engine.

``` r

vox <- gs_predict(
  fit3,
  vox_grid,
  type = "prediction"
)

vox_se <- gs_predict(
  fit3,
  vox_grid,
  type = "se"
)
```

The authoritative numeric payload of `GeoStatVoxel` is a `stars` cube.
The S7 wrapper records product type, geometry contract and provenance;
it does not create a competing raster data model.

## 11. Horizontal slices

A slice extracts one depth from the cube:

``` r

s30 <- gs_slice(
  vox,
  depth = 30
)
```

If the requested depth is not exactly one of the voxel coordinates, the
nearest layer is chosen. `tolerance` can be supplied when the analyst
prefers failure rather than a potentially large nearest-layer
difference.

``` r

s30 <- gs_slice(
  vox,
  depth = 30,
  tolerance = 2.5
)
```

A sequence of slices can show whether spatial patterns persist or
reorganize with depth. These visual comparisons should not be confused
with independent statistical evidence because the layers arise from one
fitted covariance model and share information.

## 12. Vertical sections

A north-south section is useful for viewing the vertical pattern across
one field coordinate:

``` r

sec_ns <- gs_section(
  vox,
  orientation = "NS",
  at = 250600
)
```

An east-west section is analogous:

``` r

sec_ew <- gs_section(
  vox,
  orientation = "EW",
  at = 9220500
)
```

A user-supplied `sf` line may also define the section. The returned
table includes the selected x-y-z positions and prediction values, which
makes it possible to build a custom scientific figure without losing the
underlying numeric data.

Sections are especially useful for identifying whether the fitted model
creates implausibly abrupt vertical transitions or excessively smooth
horizontal continuity. They are diagnostics of the product, not a
substitute for cross-validation.

## 13. NetCDF export

A `GeoStatVoxel` can be exported when `ncdf4` is installed:

``` r

if (requireNamespace("ncdf4", quietly = TRUE)) {
  gs_write_ncdf(
    vox,
    "soc_3d.nc",
    variable = "prediction",
    compression = 4,
    overwrite = TRUE
  )
}
```

The export writes x, y and z dimensions, the user’s vertical units, a
`positive` attribute describing whether z is depth or elevation, CRS WKT
where available, the scale used to reconcile vertical and horizontal
units and the package release provenance. The local validation gate
reads the file back with `ncdf4` and verifies those metadata rather than
checking only that a file was created.

## 14. Compare 2.5D and full 3D routes

The two routes answer related but not identical modelling questions.

A 2.5D workflow may proceed as:

``` r

std <- gs_depth_standardise(
  profiles,
  top_cm,
  bottom_cm,
  SOC_g_kg,
  depths = c(0, 5, 15, 30, 60, 100, 150),
  id = profile_id,
  method = "layerwise"
)
```

Each standard layer can then be analysed as a 2D spatial field, and the
layer predictions can be stacked for visualization. This route makes the
depth support very transparent and avoids imposing one 3D stationary
covariance model across all depths.

A full 3D route treats vertical separation directly in the covariance
geometry and may borrow information between neighboring depths. It is
attractive when a common 3D covariance structure is scientifically
plausible and the sample supports estimation of the vertical range.

The correct comparison is not “which method is newer?”. Compare
predictive error under a validation scheme that respects profiles,
vertical calibration, plausibility of vertical gradients, uncertainty
calibration and scientific interpretation. A leave-profile-out or
leave-depth-support-out experiment can be more informative than ordinary
pointwise LOOCV when several observations come from the same physical
profile.

## 15. Scientific interpretation of vertical anisotropy

Suppose the fitted horizontal range is 300 m and the vertical ratio is
0.01. The corresponding vertical range on the common metric scale is
approximately 3 m. That statement is meaningful only after confirming
that the vertical coordinate has been converted to metres and the
anisotropy parameter is interpreted in the same convention as the
backend.

Strong anisotropy does not by itself imply a physical barrier. It may
arise from pedogenic layering, management, parent material, hydrology,
sampling support or a mean depth trend that should have been represented
separately. Before interpreting covariance parameters mechanistically,
inspect the mean profile with depth and ask whether stationarity is
plausible. Chen et al. (Chen et al. 2015), for example, explicitly
modelled a depth function in conjunction with spatial interpolation
rather than assuming that the vertical mean was constant.

## 16. What not to infer

Do not infer that:

- a smooth voxel cube reveals unmeasured pedogenic horizons;
- a fitted vertical range is a causal rooting depth;
- standardizing horizons removes all support differences;
- more voxel layers create more information;
- lower kriging standard error proves absence of model misspecification;
- a visually attractive vertical section validates stationarity;
- a single anisotropy ratio is appropriate for every soil variable;
- an exact NetCDF export certifies the scientific model.

The product is conditional on the data, geometry contract, covariance
assumptions, transformation choices and neighborhood rules used to
construct it.

## 17. A complete 0.4.0 soil workflow

``` r

library(agriGeoStatFlow)

# 1. Frozen horizon data.
profiles <- gs_data(
  "agri_soil_profiles",
  coords = c("x", "y"),
  crs = 31985
)

# 2. Declare depth-positive-down in centimetres.
g3 <- geom_3d(
  z = depth_mid_cm,
  z_sign = "down",
  z_units = "cm"
)

# 3. Audit the 3D support.
gs_validate_3d(profiles, g3)

# 4. Inspect horizontal and inclined directions.
d <- dirs_3d(
  azimuth = c(0, 90),
  dip = c(0, 45),
  tol_hor = 22.5,
  tol_ver = 22.5
)

emp <- gs_variogram(
  profiles,
  SOC_g_kg,
  geometry = g3,
  direction = d,
  n_lags = 12
)

# 5. Specify a testable 3D covariance model.
v <- vgm_spec(
  "Sph",
  nugget = 0.2,
  psill = 2,
  range = 350,
  anisotropy = aniso_3d(
    azimuth = 0,
    dip = 0,
    ratio_h = 0.8,
    ratio_v = 0.08
  ),
  fit = FALSE
)

# 6. Fit.
fit <- gs_spec(
  profiles,
  SOC_g_kg,
  geometry = g3,
  variogram = v,
  method = "ok"
) |>
  gs_fit()

# 7. Voxel support.
grid3 <- gs_voxel_grid(
  fit,
  nx = 60,
  ny = 50,
  z = seq(5, 150, 5),
  chunk = 10000
)

# 8. Prediction and uncertainty.
vox <- gs_predict(fit, grid3)
vox_se <- gs_predict(fit, grid3, type = "se")

# 9. Interpretable views.
surface30 <- gs_slice(vox, depth = 30)
section <- gs_section(vox, orientation = "NS", at = 250600)

# 10. Portable volume product.
if (requireNamespace("ncdf4", quietly = TRUE)) {
  gs_write_ncdf(vox, "soc_3d.nc", overwrite = TRUE)
}
```

## 18. Minimum reporting checklist for 3D soil models

Before publication or technical reporting, record:

profile and horizon sampling design;

top and bottom depth convention;

whether values were horizon means or point-depth observations;

depth standardization method and requested supports;

CRS and horizontal units;

z sign, z units and scale to horizontal coordinates;

directional variogram azimuth, dip and tolerances;

variogram family, nugget, sill and major range;

3D anisotropy angles and both minor-to-major ratios;

whether nonzero roll was used and why;

prediction neighborhood and block support, if applicable;

validation scheme and whether profiles were kept together;

voxel x-y resolution and z spacing;

prediction and uncertainty units;

NetCDF vertical metadata;

software versions and seeds;

limitations of extrapolation below the observed profile depth.

## 19. Reproducibility and local validation

Version 0.4.0 contains static and numerical gates specifically for
three-dimensional work. The numerical gate compares wrapper directional
variograms and point predictions with direct `gstat` calls after manual
z conversion. It also checks that depth-positive-down in centimetres
round-trips through the package geometry contract and that a NetCDF
product preserves dimension values and vertical metadata.

Because optional backends are deliberately soft dependencies, the
validation matrix distinguishes core 3D tests from spline and NetCDF
tests. Absence of `mpspline2` or `ncdf4` should skip those optional
checks with an explicit reason; it must not alter the behavior of the
core package.

## 19.1 Validation designs for profile data

Pointwise leave-one-out validation can be optimistic when several depths
from the same profile remain in the training data. If the practical task
is to predict an entirely unsampled profile, all horizons belonging to a
validation profile should be withheld together. This tests horizontal
transfer to new locations while also requiring the model to reconstruct
the vertical pattern from neighboring profiles. If the practical task is
instead to interpolate an unmeasured layer within an already sampled
profile, a leave-depth-support-out design asks a different question. The
validation design should therefore mirror the prediction task.

For full 3D models, inspect error by depth as well as overall RMSE. A
model can have an acceptable pooled error while systematically
overpredicting deep layers and underpredicting surface layers. Report
mean error, RMSE and, where standard errors are available, standardized
residual behavior separately for major depth zones. When the response
changes strongly with depth, a depth-dependent mean function or a 2.5D
route may be more defensible than forcing the covariance model to absorb
the mean gradient.

## 19.2 Concentration, density and stock are different targets

Soil organic carbon concentration, carbon density and carbon stock
cannot be interchanged. Mapping `SOC_g_kg` produces a concentration
field. A carbon-stock calculation additionally requires bulk density and
depth support, and may require coarse-fragment corrections. If bulk
density is itself predicted, its uncertainty contributes to stock
uncertainty. The package does not convert a concentration voxel to a
stock voxel automatically because the required mass-balance assumptions
depend on the study protocol.

A similar distinction applies to electrical conductivity and water
content. A concentration-like property may be mapped at depth, but an
integrated root-zone quantity requires a thickness-weighted calculation
over the relevant interval. Such derived quantities should be calculated
from the voxel product with units retained and should report whether
values are predictions at voxel centres or averages over blocks.

## 19.3 Choosing voxel resolution

Voxel resolution should reflect data support and intended use, not
display aesthetics. Halving x and y cell size multiplies the number of
horizontal cells by about four; halving z spacing doubles the number of
vertical layers. Together, those changes can increase the prediction
burden by roughly eight times. Very fine voxels also create a false
impression of information density when the sampling network is sparse.

Choose x-y resolution in relation to sampling density, horizontal
correlation range and downstream decision scale. Choose z spacing in
relation to horizon thickness, vertical correlation range and the
agronomic process of interest. A 1 cm output grid is not justified
simply because a spline can return 1 cm values. The effective vertical
information remains constrained by the original horizon supports and the
model assumptions.

## 19.4 Comparing directional structure

A useful diagnostic sequence begins with horizontal directions at dip
zero, then adds inclined and near-vertical directions. Horizontal
azimuth differences can reveal field-scale directional continuity
associated with slope, management or drainage. Vertical directions
primarily inform the rate at which similarity decays with depth. If
vertical bins contain much shorter physical lags than horizontal bins,
compare ranges only after confirming that both axes use the same
internal metric.

Directional variograms can also reveal that a single geometric
anisotropy is insufficient. For example, the sill may differ with
direction or the vertical structure may show nested scales not
reproduced by a simple rotated ellipsoid. In that case, do not force a
five-parameter anisotropy merely because the function exists. Consider
detrending, nested models, depth-specific modelling or a more
appropriate later engine.

## 20. Final perspective

Three-dimensional soil geostatistics is not simply ordinary kriging with
one extra coordinate column. A scientifically defensible workflow must
reconcile horizon support, depth trend, vertical units, sign convention,
directional covariance, anisotropy and volumetric prediction products.
`agriGeoStatFlow` 0.4.0 makes those assumptions visible in the API so
they can be inspected, tested and reported.

For a first analysis, the recommended sequence is:

**horizon audit -\> depth support -\> geometry contract -\> directional
variography -\> anisotropy -\> fit -\> validation -\> voxel prediction
-\> slices/sections -\> export.**

For advanced work, compare full 3D modelling against depth-function or
layerwise alternatives and let predictive validation, scientific
plausibility and the intended agronomic decision determine which
representation is useful.

## 19.5 Connection to the next release

The x-y-z cube established here is also the geometric foundation for
later x-y-z-time monitoring. Version 0.5.0 will add an explicit time
contract rather than encoding time as another unlabelled numeric
coordinate. This separation keeps vertical units, temporal units and
their distinct covariance meanings visible.

The final release record should preserve these choices together with the
fitted model and product metadata.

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

For the concepts in `v09-soil-geostatistics-3d`, the practical extension
is to ask which parts belong to the mean structure and which parts
remain as residual dependence. A broad seasonal trend can be represented
in the mean while a space-time covariance still describes local
persistence around that trend. Likewise, an apparent spatial pattern can
change over time. Separate those scientific roles before increasing
covariance complexity.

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

### Connection to version 0.6.0: 3D products and the 0.6.0 simulation gate

Conditional Gaussian simulation can use a fitted 3D `gstat` model when
the backend supports the requested point or voxel support, but the new
dense unconditional simulator remains restricted to isotropic 2D
covariance. That restriction prevents vertical anisotropy from being
ignored during parametric bootstrap experiments. For soil carbon stocks
or salinity volumes, a set of conditional realizations can be
scientifically useful for propagating spatial uncertainty, but voxel
size, depth convention and memory requirements must remain explicit.
Version 0.6.0 estimates raw matrix memory before simulation and refuses
oversized requests instead of silently reducing the number of
realizations.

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

Full 3D soil geostatistics remains outside the public automated-search
gate in 0.9.0. The automated workflow is restricted to the validated 2D
R-native route and does not flatten x-y-z coordinates, infer a vertical
scale, or reuse a 2D validation score for a voxel model. This preserves
the explicit vertical-unit and depth-sign contracts developed in this
vignette.

The engine registry is still useful for interoperability planning. It
identifies engines such as `gstat`, GSTools and PyKrige with 3D
capabilities, but cross-engine comparison must harmonize anisotropy
conventions, covariance parameters, coordinate order and vertical
scaling before numerical differences are interpreted.

A 3D workflow should archive
[`gs_provenance()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
together with the voxel geometry and NetCDF product. The hash supports
change detection, while the actual voxel file remains the authoritative
prediction artifact.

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

Bishop, T. F. A., A. B. McBratney, and G. M. Laslett. 1999. “Modelling
Soil Attribute Depth Functions with Equal-Area Quadratic Smoothing
Splines.” *Geoderma* 91 (1-2): 27–45.
<https://doi.org/10.1016/S0016-7061(99)00003-8>.

Chen, Chong, Kelin Hu, Hong Li, Anping Yun, and Baoguo Li. 2015.
“Three-Dimensional Mapping of Soil Organic Carbon by Combining Kriging
Method with Profile Depth Function.” *PLOS ONE* 10 (6): e0129038.
<https://doi.org/10.1371/journal.pone.0129038>.

Helfenstein, Anatol, Vera L. Mulder, Gerard B. M. Heuvelink, and Mirjam
J. D. Hack-ten Broeke. 2024. “Three-Dimensional Space and Time Mapping
Reveals Soil Organic Matter Decreases Across Anthropogenic Landscapes in
the Netherlands.” *Communications Earth & Environment* 5: 130.
<https://doi.org/10.1038/s43247-024-01293-y>.
