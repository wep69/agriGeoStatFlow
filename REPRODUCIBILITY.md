# Reproducibility Policy 1.0.0

Reproducibility is layered: frozen teaching fixtures; explicit seeds;
provenance fingerprints; session/engine metadata; checksummed source
releases; and optional per-analysis bundles. Raw data are excluded from
[`gs_reproducibility_bundle()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_reproducibility_bundle.md)
unless `include_data = TRUE`. Hashes detect change; they do not replace
source data, scripts, licenses, or scientific validation.
