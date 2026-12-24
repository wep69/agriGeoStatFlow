# Reference notes and positioning (dated 2026-12-24)

These notes position agriGeoStatFlow 1.3.0 against neighbouring
software **as of 2026-12-24**. They are not a benchmark and make no performance or
feature-parity claim: engines evolve, and current capabilities must be checked
in each project's own documentation before citing a comparison. Sources used
here are limited to (i) this package's DESCRIPTION (Imports/Suggests), NEWS and
verified bibliography (`inst/references/agriGeoStatFlow_verified.bib`), and
(ii) the roles those engines play inside this package. No version numbers of
other packages are asserted.

## What agriGeoStatFlow is

An agronomy-first workflow layer: specification-then-fit grammar, spatial
validation faithful to the declared model, labelled uncertainty/decision
products, and provenance, over delegated numerical kernels. The frozen 1.x API
is 100 functions + 39 S7 classes = 139 exports. Heavy/optional engines are in
Suggests, never mandatory Imports; the mandatory core is declared in
DESCRIPTION (S7, sf, stars, units, gstat, rlang, vctrs, tibble, ggplot2,
stats, utils, methods, Matrix, jsonlite, digest).

## Neighbours, by role in this package

- **gstat** (Imports): the delegated classical kernel for variography,
  kriging, cokriging and spatiotemporal interpolation (Pebesma 2004;
  Gräler et al. 2016, in the verified bibliography). agriGeoStatFlow does not
  reimplement these kernels; it adds specification, validation, calibration
  labelling and provenance around them. Users who need only gstat's verbs
  should use gstat directly.
- **geoR / geoRglm-style likelihood geostatistics**: not a dependency of this
  package. The Bayesian/likelihood route here is delegated to the engines
  below; no equivalence with geoR's parametrisations is claimed.
- **INLA / INLA-SPDE** (Suggests, engine `inla-spde`): deterministic nested
  Laplace approximation with SPDE mesh; posterior surfaces returned here are
  latent/response-mean posteriors (observation noise excluded, labelled).
  Prior meaning: PC prior on practical range.
- **brms/Stan** (Suggests, engine `brms`): GP/HSGP sampling; prior meaning is
  a lognormal on the GP length scale, not the practical range - the
  prior-translation table states this per fit.
- **spBayes** (Suggests, engine `spbayes`): MCMC for Gaussian point-referenced
  spatial regression; inverse-gamma variance priors; single-chain diagnostics
  are labelled (no R-hat from one chain).
- **spTimer, sdmTMB/tmbstan** (Suggests): spatiotemporal/Bayesian routes whose
  posterior-prediction adapters are declared gates where not validated; they
  error with the reason instead of substituting another estimand.
- **CAST / sperrorest-style spatial CV** (Suggests): neighbouring validation
  toolkits; this package implements its own declared schemes (blocks,
  k-means, buffered, LTLO, NNDM-style, AOA) so the scheme, calibration and
  anti-leakage checks travel with the object.
- **ranger / mlr3 / DALEX / ingredients** (Suggests): Geo-ML learner and
  explanation backends, always under spatial resampling with an area-of-
  applicability check; ML does not replace the geostatistical workflow.
- **fields** (Suggests): deterministic RBF/TPS engine option.
- **Python engines (GSTools/PyKrige via reticulate)** (Suggests, opt-in):
  registry/status only by default; Python is never imported on package load.

## Calibration honesty (measured, dated)

- Predictive bootstrap: about 0.90 coverage for nominal 0.95 in known-truth
  simulation (Phase 1, 2026-12-24). Treat bootstrap intervals as labelled
  approximate, not exact 95% intervals.
- Bayesian HDI: 0.955 (95%) and 0.895 (90%) in the Phase 3B known-truth
  simulation - simulation evidence for the tested configuration, not a
  guarantee for other data/engines.
- Conformal: marginal coverage under the named exchangeability/estimand
  declaration only; measured collapse under regime shift (0.370 in the Phase
  3B shift simulation). Never conditional on location.

## Citation

See `inst/CITATION` (in the installed package) and `CITATION.cff` at the
repository root (version 1.3.0; `CITATION.cff` is excluded
from the source tarball by `.Rbuildignore`, so tarball installs do not
receive it).
