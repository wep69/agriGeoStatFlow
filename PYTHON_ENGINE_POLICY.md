# Python Engine Policy 1.0.0

Python is optional. `library(agriGeoStatFlow)` must not initialize Python, create environments, install packages, or substitute a Python model for an R model. `gs_py_status()` is read-only; `gs_py_install()` requires explicit user action. Public statistical adapters require engine-specific equivalence tests before promotion.
