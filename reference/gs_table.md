# Publication-ready tables from authoritative package objects

Extracts stored numerical results and formats them without refitting
models or changing authoritative stored values.

## Usage

``` r
gs_table(object, component = NULL, format = c("data.frame", "markdown", "html", "flextable"), digits = 3, ...)
```

## Arguments

- object:

  An agriGeoStatFlow object or tabular object.

- component:

  Optional component to extract.

- format:

  Output format.

- digits:

  Displayed significant digits.

- ...:

  Reserved.

## Value

A data frame, character table, or flextable.

## Examples

``` r
if (FALSE) cv <- gs_cv(fit); gs_table(cv, "metrics", "markdown") # \dontrun{}
#> Error: object 'cv' not found
```
