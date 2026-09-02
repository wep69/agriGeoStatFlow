# Engine Contract 1.0.0

Every engine adapter must declare: input translation, output
translation, engine version, unsupported features, error mapping,
numerical validation target, and stochastic reproducibility behavior. R
is the default execution layer. Python engines are optional and cannot
be selected silently. Engine-specific diagnostics retain their original
semantics.

A common package method may expose an engine only after its adapter
passes the corresponding numerical gate. Discovery in
[`geostat_engines()`](https://wep69.github.io/agriGeoStatFlow/reference/automation-python.md)
is not equivalent to certification.
