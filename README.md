# agriGeoStatFlow

**Unified Geostatistical Workflows for Agronomy**

Version 1.3.0 (2026-12-24). Public API frozen in 1.x: 139 exports (100 functions + 39 S7 classes). MIT license.

agriGeoStatFlow is an agronomy-first workflow layer over delegated geostatistical kernels (gstat for classical kriging): specification-then-fit grammar, spatial validation faithful to the declared model, labelled uncertainty and decision products, and provenance on every object. Optional engines (INLA, brms, spBayes, ranger, fields, Python) live in Suggests and are never mandatory.

## Installation

```r
# Core (mandatory Imports: S7, sf, stars, units, gstat, rlang, vctrs,
# tibble, ggplot2, Matrix, jsonlite, digest):
remotes::install_github("wep69/agriGeoStatFlow")
# or
pak::pak("wep69/agriGeoStatFlow")

# With optional Suggests engines (Bayesian, Geo-ML, Python, ...):
remotes::install_github("wep69/agriGeoStatFlow", dependencies = TRUE)
# or
pak::pak("wep69/agriGeoStatFlow", dependencies = TRUE)
```

## Calibration honesty (read before interpreting)

- Predictive bootstrap intervals covered at about 0.90 for a nominal 0.95 in known-truth simulation: labelled approximate, not exact.
- Conformal intervals are marginal under the named exchangeability/estimand declaration only, never conditional on location, and can collapse under regime shift.
- Bayesian prior meaning is engine-specific; declared priors an engine cannot honour are errors. INLA surfaces exclude observation noise.
- Spatial CV schemes estimate transfer error; numbers are not comparable across schemes.

## Examples

Each numbered example is self-contained (seed, synthetic data and pipeline repeated) and was executed in an isolated session to produce the output shown verbatim, including messages and warnings (none are edited out). The synthetic field has a known pattern and a spherical variogram fit that converges; it is not field evidence.

### Example 1: Variogram and ordinary kriging map

```r
library(agriGeoStatFlow)
set.seed(1)
# Synthetic soil pH field (80 points, known pattern; not field evidence).
d <- expand.grid(x = seq(0, 700, length.out = 10),
                 y = seq(0, 500, length.out = 8))
d$pH <- 5.6 + 0.5 * exp(-((d$x - 250)^2 + (d$y - 200)^2) / (2 * 180^2)) +
  0.35 * exp(-((d$x - 550)^2 + (d$y - 380)^2) / (2 * 150^2)) +
  rnorm(nrow(d), 0, 0.05)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
emp <- gs_variogram(d, "pH", lag = 60, n_lags = 8)
vfit <- gs_fit_variogram(vgm_spec("Sph"), emp)
fit <- gs_fit(gs_spec(d, "pH", variogram = vgm_spec("Sph"), method = "ok"))
grid <- gs_prediction_grid(d, nx = 16, ny = 12)
surf <- gs_predict(fit, grid)
se_surf <- gs_predict(fit, grid, type = "se")
cat("prediction range:", range(surf@data$prediction), "\n")
cat("mean prediction SE:", mean(se_surf@data$se), "\n")
```

Output:

```
prediction range: 5.642301 6.126404 
mean prediction SE: 0.04838405 
```

The empirical variogram, fitted spherical model and kriging surface use the same declared specification; the map is in `man/figures/ex1-kriging.svg`. Prediction SE is a separate surface requested explicitly with `gs_predict(fit, grid, type = "se")` (the default surface carries only the prediction attribute); its mean is printed above.

![Kriging prediction map](man/figures/ex1-kriging.svg)

### Example 2: Spatial cross-validation and calibration

```r
library(agriGeoStatFlow)
set.seed(1)
# Synthetic soil pH field (80 points, known pattern; not field evidence).
d <- expand.grid(x = seq(0, 700, length.out = 10),
                 y = seq(0, 500, length.out = 8))
d$pH <- 5.6 + 0.5 * exp(-((d$x - 250)^2 + (d$y - 200)^2) / (2 * 180^2)) +
  0.35 * exp(-((d$x - 550)^2 + (d$y - 380)^2) / (2 * 150^2)) +
  rnorm(nrow(d), 0, 0.05)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
fit <- gs_fit(gs_spec(d, "pH", variogram = vgm_spec("Sph"), method = "ok"))
cv <- gs_cv(fit, scheme = spcv_blocks(k = 4, seed = 1))
print(gs_table(cv, "metrics"))
```

Output:

```
          me       rmse   mean_se   rms_std  n n_used n_missing_prediction
1 0.02072555 0.08919084 0.1167109 0.7498132 80     80                    0
```

Block CV estimates transfer to unsampled blocks. Read ME/RMSE together with the standardised metrics (rms_std near 1 indicates calibrated SEs under this scheme).

### Example 3: Bootstrap uncertainty (labelled calibration)

```r
library(agriGeoStatFlow)
set.seed(1)
# Synthetic soil pH field (80 points, known pattern; not field evidence).
d <- expand.grid(x = seq(0, 700, length.out = 10),
                 y = seq(0, 500, length.out = 8))
d$pH <- 5.6 + 0.5 * exp(-((d$x - 250)^2 + (d$y - 200)^2) / (2 * 180^2)) +
  0.35 * exp(-((d$x - 550)^2 + (d$y - 380)^2) / (2 * 150^2)) +
  rnorm(nrow(d), 0, 0.05)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
fit <- gs_fit(gs_spec(d, "pH", variogram = vgm_spec("Sph"), method = "ok"))
grid <- gs_prediction_grid(d, nx = 16, ny = 12)
boot <- gs_bootstrap(fit, grid, n = 30, seed = 1)
unc <- gs_uncertainty(boot, type = "interval", level = 0.95)
cat("mean interval width:", mean(unc@data$upper - unc@data$lower), "\n")
print(head(gs_table(unc, "interpretation", threshold = 5.8), 3))
```

Output:

```
Warning message:
In gs_uncertainty(boot, type = "interval", level = 0.95) :
  Small ensemble: minimum finite replicates per location is 30 (< 40). Quantile-interval coverage and PIT are materially biased at this size (nominal 95% coverage can be ~0.87 at m = 19 even when the truth follows the replicate distribution); read coverage/PIT as small-ensemble diagnostics, not calibrated probabilities.
mean interval width: 0.2340675 
        item estimate    lower    upper level probability threshold delta
1 location_1 5.670849 5.559715 5.828468  0.95          NA       5.8    NA
2 location_2 5.703201 5.559583 5.850889  0.95          NA       5.8    NA
3 location_3 5.711776 5.599514 5.816603  0.95          NA       5.8    NA
        mcse  n n_missing              source status
1 0.01742824 30         0 bootstrap_variogram     ok
2 0.02199732 30         0 bootstrap_variogram     ok
3 0.01571352 30         0 bootstrap_variogram     ok
                                                                                                                                                                    reading
1 Descriptive, non-causal reading of the stored estimate: the 95% interval crosses the declared threshold 5.800, so the threshold comparison is inconclusive at this level.
2 Descriptive, non-causal reading of the stored estimate: the 95% interval crosses the declared threshold 5.800, so the threshold comparison is inconclusive at this level.
3 Descriptive, non-causal reading of the stored estimate: the 95% interval crosses the declared threshold 5.800, so the threshold comparison is inconclusive at this level.
```

Interval width and the interpretation table carry source, level, MCSE and n/n_missing. The bootstrap label matters: about 0.90 realised coverage for nominal 0.95 in simulation.

### Example 4: Decision exceedance and labelled conformal intervals

```r
library(agriGeoStatFlow)
set.seed(1)
# Synthetic soil pH field (80 points, known pattern; not field evidence).
d <- expand.grid(x = seq(0, 700, length.out = 10),
                 y = seq(0, 500, length.out = 8))
d$pH <- 5.6 + 0.5 * exp(-((d$x - 250)^2 + (d$y - 200)^2) / (2 * 180^2)) +
  0.35 * exp(-((d$x - 550)^2 + (d$y - 380)^2) / (2 * 150^2)) +
  rnorm(nrow(d), 0, 0.05)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
fit <- gs_fit(gs_spec(d, "pH", variogram = vgm_spec("Sph"), method = "ok"))
grid <- gs_prediction_grid(d, nx = 16, ny = 12)
sim <- gs_simulate(fit, d[1:20, ], nsim = 100, seed = 1)
exc <- gs_uncertainty(sim, type = "exceedance", threshold = 5.8, direction = "gt")
cat("mean P(pH > 5.8):", mean(exc@data$probability), "\n")
cv <- gs_cv(fit, scheme = spcv_blocks(k = 4, seed = 1))
conf <- gs_uncertainty(cv, type = "conformal", level = 0.9,
                       prediction = c(5.8, 5.9),
                       exchangeability = "block_exchangeable_declared",
                       estimand = "marginal_new_block")
print(conf@data[, c("prediction", "lower", "upper", "interval_type")])
```

Output:

```
mean P(pH > 5.8): 0.45 
# A tibble: 2 × 4
  prediction lower upper interval_type     
       <dbl> <dbl> <dbl> <chr>             
1        5.8  5.66  5.94 conformal_marginal
2        5.9  5.76  6.04 conformal_marginal
```

Exceedance is a decision product against a user-declared threshold (never centred by default). Conformal bounds here are CV-residual based and labelled approximate/marginal for a new block, not conditional guarantees.

### Example 5: Publication table and figure with interpretation

```r
library(agriGeoStatFlow)
set.seed(1)
# Synthetic soil pH field (80 points, known pattern; not field evidence).
d <- expand.grid(x = seq(0, 700, length.out = 10),
                 y = seq(0, 500, length.out = 8))
d$pH <- 5.6 + 0.5 * exp(-((d$x - 250)^2 + (d$y - 200)^2) / (2 * 180^2)) +
  0.35 * exp(-((d$x - 550)^2 + (d$y - 380)^2) / (2 * 150^2)) +
  rnorm(nrow(d), 0, 0.05)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
fit <- gs_fit(gs_spec(d, "pH", variogram = vgm_spec("Sph"), method = "ok"))
grid <- gs_prediction_grid(d, nx = 16, ny = 12)
boot <- gs_bootstrap(fit, grid, n = 30, seed = 1)
unc <- gs_uncertainty(boot, type = "interval", level = 0.95)
tab <- gs_table(unc, "interpretation", threshold = 5.8, delta = 0.2)
print(head(tab, 3))
p <- gs_plot(unc)
cat("figure class:", class(p)[1], "\n")
```

Output:

```
Warning message:
In gs_uncertainty(boot, type = "interval", level = 0.95) :
  Small ensemble: minimum finite replicates per location is 30 (< 40). Quantile-interval coverage and PIT are materially biased at this size (nominal 95% coverage can be ~0.87 at m = 19 even when the truth follows the replicate distribution); read coverage/PIT as small-ensemble diagnostics, not calibrated probabilities.
        item estimate    lower    upper level probability threshold delta
1 location_1 5.670849 5.559715 5.828468  0.95          NA       5.8   0.2
2 location_2 5.703201 5.559583 5.850889  0.95          NA       5.8   0.2
3 location_3 5.711776 5.599514 5.816603  0.95          NA       5.8   0.2
        mcse  n n_missing              source status
1 0.01742824 30         0 bootstrap_variogram     ok
2 0.02199732 30         0 bootstrap_variogram     ok
3 0.01571352 30         0 bootstrap_variogram     ok
                                                                                                                                                                    reading
1 Descriptive, non-causal reading of the stored estimate: the 95% interval crosses the declared threshold 5.800, so the threshold comparison is inconclusive at this level.
2 Descriptive, non-causal reading of the stored estimate: the 95% interval crosses the declared threshold 5.800, so the threshold comparison is inconclusive at this level.
3 Descriptive, non-causal reading of the stored estimate: the 95% interval crosses the declared threshold 5.800, so the threshold comparison is inconclusive at this level.
figure class: ggplot2::ggplot 
```

gs_table() never recomputes numbers; the interpretation reading is descriptive and non-causal. Figure: `man/figures/ex5-uncertainty.svg`.

![Uncertainty figure](man/figures/ex5-uncertainty.svg)

### Example 6: Bayesian declaration (engine fit is opt-in)

```r
library(agriGeoStatFlow)
set.seed(1)
# Synthetic soil pH field (80 points, known pattern; not field evidence).
d <- expand.grid(x = seq(0, 700, length.out = 10),
                 y = seq(0, 500, length.out = 8))
d$pH <- 5.6 + 0.5 * exp(-((d$x - 250)^2 + (d$y - 200)^2) / (2 * 180^2)) +
  0.35 * exp(-((d$x - 550)^2 + (d$y - 380)^2) / (2 * 150^2)) +
  rnorm(nrow(d), 0, 0.05)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
pr <- prior_spec(range = list(value = 800, prob = 0.05), sigma = 1.5)
mesh <- mesh_auto(d, strategy = "balanced")
print(head(gs_capabilities(module = "bayes_inla")))
if (requireNamespace("INLA", quietly = TRUE) &&
    identical(Sys.getenv("AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES"), "true")) {
  fit_b <- gs_bayes(d, "pH", engine = "inla-spde", priors = pr, mesh = mesh)
  print(gs_bayes_diagnostics(fit_b))
} else {
  message("SKIP (declared): Bayesian engine fit not run; ",
          "set AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES=true with INLA installed.")
}
```

Output:

```
# A tibble: 1 × 6
  module     engine    package introduced required installed
  <chr>      <chr>     <chr>   <chr>      <lgl>    <lgl>    
1 bayes_inla INLA-SPDE INLA    0.7.0      FALSE    TRUE     
SKIP (declared): Bayesian engine fit not run; set AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES=true with INLA installed.
```

Prior and mesh declarations execute without any optional engine. The engine fit itself is an explicit opt-in (declared skip message otherwise); prior meaning would be stated in the fit's prior-translation table.

## Infographics and cheatsheet

- Dense infographic series (16 panels, English, Scheme C): `inst/infographics/image-en/` with index and atlas PDF.
- Exported-function cheatsheet (139/139 exports): `inst/cheatsheet/agriGeoStatFlow-cheatsheet.pdf` and `.html`.

## Documentation and citation

- Help pages: one per export (139). Examples: 122 execute unconditionally, 9 execute when their Suggests package is installed (declared SKIP otherwise), 6 Bayesian/experimental examples contain real calls under `AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES=true`, and 2 are declared reference-only.
- Vignettes v00-v15 plus the API catalog v98: 24 of 640 chunks execute at build (an executed synthetic workflow in each vignette); the rest is declared reference code.
- Citation: `citation("agriGeoStatFlow")` in the installed package; `CITATION.cff` lives at the repository root and is excluded from the source tarball, so tarball installs do not receive it. Dated positioning notes: `inst/REFERENCE_NOTES.md`.
- Figures: the SVGs linked above live in `man/figures/` in the repository.

