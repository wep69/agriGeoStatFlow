# Windows local validation: agriGeoStatFlow 1.0.0

This procedure is the final local-validation gate for the consolidated
1.0.0 source candidate. It validates installation, parsing, tests,
representative numerical contracts, optional engines selected for
certification, all vignettes, publication/reproducibility functions, and
CRAN-style package checks.

## 1. Prerequisites

Install a current R release satisfying `R (>= 4.3.0)` and the matching
Rtools. In Command Prompt:

``` bat
R --version
R CMD config CC
R CMD config CXX
```

For spatial packages, record external library versions after
installation with
[`sf::sf_extSoftVersion()`](https://r-spatial.github.io/sf/reference/sf_extSoftVersion.html).

## 2. Verify frozen release hashes before installation

In PowerShell, from the release directory:

``` powershell
Get-FileHash .\agriGeoStatFlow_1.0.0.zip -Algorithm SHA256
Get-FileHash .\agriGeoStatFlow_1.0.0.tar.gz -Algorithm SHA256
Get-FileHash .\FREEZE_MANIFEST_1.0.0.md -Algorithm SHA256
```

Compare against `SHA256SUMS_1.0.0.txt`.

## 3. Install core validation dependencies

``` r

install.packages(c(
  "S7", "sf", "stars", "units", "gstat", "rlang", "vctrs",
  "tibble", "ggplot2", "Matrix", "jsonlite", "digest",
  "testthat", "knitr", "rmarkdown", "sessioninfo"
))
```

For communication-format checks you may also install:

``` r

install.packages("flextable")
```

Quarto is optional unless `.qmd` rendering itself is being certified.

## 4. Parse every R file

``` r

src <- "D:/path/to/agriGeoStatFlow"
rfiles <- list.files(file.path(src, "R"), pattern = "[.]R$", full.names = TRUE)
for (f in rfiles) parse(f)
stopifnot(length(rfiles) == 101L)
cat("Parsed", length(rfiles), "R files\n")
```

No parser error is acceptable.

## 5. Validate final namespace/API counts

``` r

ns <- readLines(file.path(src, "NAMESPACE"))
exports <- sub("^export\\((.*)\\)$", "\\1", grep("^export\\(", ns, value = TRUE))
stopifnot(length(exports) == 139L, length(unique(exports)) == 139L)
```

After package load, confirm that the planned final functions are
visible:

``` r

stopifnot(all(c(
  "gs_table", "gs_plot", "gs_report",
  "gs_reproducibility_bundle", "gs_tour"
) %in% getNamespaceExports("agriGeoStatFlow")))
```

## 6. Install into a clean library

``` r

lib <- tempfile("agriGeoStatFlow-lib-")
dir.create(lib)
install.packages(
  "D:/path/to/agriGeoStatFlow_1.0.0.tar.gz",
  repos = NULL,
  type = "source",
  lib = lib
)
library(agriGeoStatFlow, lib.loc = lib)
stopifnot(as.character(packageVersion("agriGeoStatFlow")) == "1.0.0")
```

## 7. Python-free gate remains mandatory

The core package must work without Python. Do not install or initialize
Python for this step.

``` r

library(agriGeoStatFlow)
gs_capabilities()
geostat_engines(python = FALSE)
gs_tour("soil_mapping")
```

Loading the package must not create a Python environment, import a
Python package, or fail because `reticulate` is absent.

## 8. Run the complete testthat suite

From the source tree:

``` r

testthat::test_local(src, reporter = "summary")
```

Every failure must be investigated. A skipped optional-engine test must
be recorded as a skip, not silently treated as a validated engine.

## 9. Run the final numerical gate

``` bat
Rscript D:\path\to\agriGeoStatFlow\validation\run_numerical_validation_1.0.0.R
```

Expected final line when the available mandatory gates pass:

``` text
NUMERICAL VALIDATION 1.0.0: PASS MANDATORY COMMUNICATION/REPRESENTATIVE GATES
```

## 10. Re-run specialized scientific gates for modules used in a publication

The final source contains the historical numerical contracts for
versions 0.1.0 through 0.9.0. If a publication uses a specialized
branch, execute the corresponding current-compatible checks for that
branch, including as applicable:

- 3D unit/direction/voxel/NetCDF validation;
- spatiotemporal variogram/covariance/prediction validation;
- simulation truth and bootstrap coverage;
- Bayesian prior/posterior calibration and engine diagnostics;
- spatial Geo-ML resampling, QRF, residual kriging and AOA;
- automation ledger/ranking/provenance;
- optional Python round-trip and engine-specific translation.

Do not claim certification for a backend that was unavailable locally.

## 11. Verify communication no-change contracts

``` r

cv <- GeoStatCV(
  predictions = tibble::tibble(
    observed = c(1,2), predicted = c(1.1,1.9),
    se = c(.1,.1), error = c(.1,-.1),
    std_error = c(1,-1), fold = 1:2
  ),
  metrics = tibble::tibble(me = 0, rmse = .1, mean_se = .1, rms_std = 1),
  engine = "gstat", method = "ok", metadata = list(seed = 260901)
)

before <- as.data.frame(cv@metrics)
gs_table(cv, "metrics", "markdown", digits = 2)
stopifnot(identical(as.data.frame(cv@metrics), before))

p <- gs_plot(cv, "observed_predicted")
stopifnot(inherits(p, "ggplot"))
```

Export at least one raster and one vector figure and inspect them
visually.

## 12. Verify reproducibility-bundle privacy and hashes

``` r

bundle <- file.path(tempdir(), "agriGeoStatFlow-final-bundle")
if (dir.exists(bundle)) unlink(bundle, recursive = TRUE)
gs_reproducibility_bundle(
  cv, bundle,
  include_data = FALSE,
  include_predictions = TRUE,
  include_session = TRUE
)

stopifnot(
  file.exists(file.path(bundle, "MANIFEST.json")),
  file.exists(file.path(bundle, "SHA256SUMS.txt")),
  !file.exists(file.path(bundle, "data.rds"))
)
```

Independently recalculate every file hash listed in `SHA256SUMS.txt`
using `digest::digest(file=..., algo="sha256", serialize=FALSE)` or
PowerShell `Get-FileHash`.

## 13. Validate report sources

``` r

gs_report(cv, file.path(tempdir(), "analysis.md"))
gs_report(cv, file.path(tempdir(), "analysis.qmd"), format = "qmd")
```

Inspect that the report contains scientific target, support,
model/engine, validation, interpretation/limitations, provenance, and
reproduction checklist sections. Confirm that no model is refitted while
the report is written.

## 14. Render all vignettes

``` r

v <- list.files(file.path(src, "vignettes"), pattern = "[.]Rmd$", full.names = TRUE)
for (f in v) rmarkdown::render(f, quiet = FALSE)
```

Then run:

``` bat
Rscript D:\path\to\agriGeoStatFlow\tools\check_vignette_lengths.R
```

The 15 focused vignettes v01-v15 must each be 50-60% of v00 under the
release counter. `v98` is excluded because it is the mechanical
100-function example catalog.

## 15. Reference audit

Open `validation/REFERENCE_AUDIT_1.0.0.md` and the historical release
audits. When internet access is available, resolve every DOI used by the
manuscript/vignettes being certified and compare title, authors, year,
journal, volume/issue/pages or article number with the final BibTeX/RIS
records.

## 16. Build and CRAN-style check

``` bat
cd D:\path\to\parent
R CMD build agriGeoStatFlow
R CMD check agriGeoStatFlow_1.0.0.tar.gz --as-cran
```

Resolve every ERROR. Review every WARNING and NOTE explicitly. Archive
the complete `.Rcheck` directory and logs.

## 17. Optional engine certification

Install only the optional engines you intend to certify. Record exact
versions. For Bayesian/Python modules, also record compiler/Stan/Python
environment information. Python remains optional and must never be
required for R-native checks.

## 18. Final certification record

Record at minimum:

- Windows version;
- R/Rtools versions;
- GEOS/GDAL/PROJ versions;
- all core and tested optional R package versions;
- Python/reticulate versions if tested;
- full testthat result;
- final numerical-gate result;
- specialized numerical-gate results used by the analysis;
- vignette render and length-audit results;
- reference-audit status;
- `R CMD build` result;
- `R CMD check --as-cran` result;
- SHA-256 of the exact ZIP, TAR.GZ and freeze manifest validated.

Only after these runtime gates pass should the frozen 1.0.0 source
candidate be labelled **numerically validated on that Windows
configuration**.
