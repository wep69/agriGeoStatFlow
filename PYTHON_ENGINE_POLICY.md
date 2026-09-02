# Python Engine Policy 1.0.0

Python is optional.
[`library(agriGeoStatFlow)`](https://github.com/wep69/agriGeoStatFlow)
must not initialize Python, create environments, install packages, or
substitute a Python model for an R model.
[`gs_py_status()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
is read-only;
[`gs_py_install()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
requires explicit user action. Public statistical adapters require
engine-specific equivalence tests before promotion.
