# Create an auditable analysis report skeleton

Writes a methods, validation, interpretation, limitations, and
reproducibility skeleton without running hidden model computations.

## Usage

``` r
gs_report(object, file, title = "agriGeoStatFlow analysis", format = c("md", "qmd"), include_provenance = TRUE, ...)
```

## Arguments

- object:

  An agriGeoStatFlow object.

- file:

  Destination source file.

- title:

  Report title.

- format:

  Markdown or Quarto source.

- include_provenance:

  Include provenance fingerprint.

- ...:

  Reserved.

## Value

The normalized path invisibly.

## Examples

``` r
if (FALSE) gs_report(fit, "soil_mapping.md") # \dontrun{}
```
