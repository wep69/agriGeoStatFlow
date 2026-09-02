# 3D Conventions 1.0.0

Full-3D workflows require projected horizontal coordinates in metres.
Vertical support is declared explicitly through
[`geom_3d()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
with sign and unit metadata. Canonical anisotropy ratios are minor/major
in (0,1\]. `roll = 0` is the safe default because of documented
third-angle convention ambiguity in GSLIB-derived implementations;
nonzero roll requires explicit opt-in and dedicated testing.
