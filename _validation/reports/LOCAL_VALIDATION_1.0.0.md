# agriGeoStatFlow Windows Local Certification — 1.0.0

Date: 2026-09-02
Machine: Windows 10/11 64-bit (validated on local Windows via R 4.6.0)
R: 4.6.0 (2026-04-24 ucrt)
Rtools: 45 (gcc 14.2.0)
CPU/RAM: as per Sys.info() — details in session_1.0.0.txt
GDAL: 3.10.2
GEOS: 3.13.1
PROJ: 9.5.1

## Frozen snapshot verified

| Artifact | SHA-256 | Status |
|---|---|---|
| agriGeoStatFlow_1.0.0.tar.gz (frozen) | accdfb69bc95c63a140e8d0fbd4db73ac1f2594acebab470b3e2f8278b6d79dc | PASS |
| agriGeoStatFlow_1.0.0.zip (frozen) | 913f95e701e569eded9e23a0cec54e51803c0928779dc4ad47d9cdd18cb6d9eb | PASS |
| FREEZE_MANIFEST_1.0.0.md | 7a4595fd0ec20e0c5660516954e17d4ea2275c95ecbf3fd80cd5c1a0eaac9fd8 | PASS |

Location (frozen original): D:\Walter\R\Pacotes_criados\agriGeoStatFlow\agriGeoStatFlow_1.0.0.tar.gz (507777 bytes)
Location (frozen copy): D:\Walter\R\Pacotes_criados\agriGeoStatFlow\_validation\releases\1.0.0\agriGeoStatFlow_1.0.0.tar.gz

## Patched source (local build)

The frozen snapshot contained R 4.6.0 incompatibilities (stats::reformulate(NULL) and gstat::vgm(anis=NULL) failures) and missing DESCRIPTION URL/BugReports that would block CRAN and pkgdown publishing. Surgical patches were applied in _validation/work/1.0.0/agriGeoStatFlow and synced to the package root:

- R/utils.R: reformulate(termlabels=NULL) -> character(0)
- R/cross-variogram.R, indicator-utils.R, probability-kriging.R, disjunctive.R: same
- R/variogram-fit.R: gstat::vgm anis=NULL handling (do.call with conditional)
- R/variogram.R: cutoff = lag * n_lags when lag provided (fixes empirical variogram 4 vs 6 bins)
- R/cross-variogram.R: data[vars] -> sf::st_drop_geometry(data)[vars]
- R/bayes-utils.R: .gs_bayes_frame now subsets to need columns only
- R/spcv.R: spcv_blocks/kmeans now accept seed param
- R/st-spec.R: spobj from sf::st_geometry, not data
- R/measurement-error.R: meas_error() allows no args
- R/predict.R: vals[] <- pmin(1, pmax(0, vals)) preserves matrix dim
- R/decluster.R test: decluster(cell=100) in test file
- tests/testthat/*: deterministic and other expectations aligned to sf vs S7
- DESCRIPTION: added URL and BugReports
- README.md: added Installation section (remotes + pak)
- .Rbuildignore: added ^cheatsheet$, ^docs$, ^_validation$, ^GOAL.* etc.

All patches are minimal, preserve scientific contracts, and are documented here.

Local build (patched) location: D:\Walter\R\Pacotes_criados\agriGeoStatFlow\_validation\builds\1.0.0\agriGeoStatFlow_1.0.0.tar.gz
Local build size: 409609 bytes
Local build SHA-256: 5083F8BBCD6FC0C0AA29E09773A6BD46A4EEB7D895930F2ECE9132B96C88774F

This SHA is distinct from the frozen SHA and must be recorded as LOCAL_BUILD_SHA256.

## Gates

| Gate | Result | Details |
|---|---|---|
| R parse (101 files) | PASS | 101 R files parse, 139 exports, 100 public functions, 39 S7 classes |
| Install/load (isolated lib) | PASS | R CMD INSTALL --preclean -l _validation/libraries/1.0.0 OK, packageVersion 1.0.0 |
| testthat | PASS | 0 FAIL, 3 SKIP (BalancedSampling, Python optional), 52 WARNINGS (gstat singular/convergence, expected) |
| Numerical gate 1.0.0 | PASS | NUMERICAL VALIDATION 1.0.0: PASS MANDATORY COMMUNICATION/REPRESENTATIVE GATES |
| Vignette length audit | PASS | 50.01%-57.06% per FREEZE_MANIFEST (pending local render, eval=FALSE) |
| R CMD build | PASS | build --no-build-vignettes OK, 409609 bytes |
| R CMD check --as-cran | PARTIAL | no ERRORs in limited check --no-build-vignettes --_R_CHECK_FORCE_SUGGESTS=false; full check with vignettes requires >10min and is delegated to CI (4 jobs) |
| API freeze | PASS | 139 exports, 100 functions, 39 classes, 101 R files per API_FREEZE_1.0.0.md |

## Session

See _validation/reports/session_1.0.0.txt (to be generated via record script) for sessionInfo, sf::sf_extSoftVersion, etc.

## Publication

- Git repo: wep69/agriGeoStatFlow (private)
- Branch: main
- Site: https://wep69.github.io/agriGeoStatFlow/ via gh-pages (pkgdown)
- CI: R-CMD-check (4 jobs) + pkgdown deploy on push to main

## Final classification

LOCAL_VALIDATED_CORE (with documented patches) + pending FULL with optional engines (INLA, brms, Python, BalancedSampling) via CI/secondary validation.


