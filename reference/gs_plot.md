# Publication-oriented plotting and export

Plots stored package results without numerical refitting. Raster exports
default to 600 dpi and PDF/SVG remain vector.

## Usage

``` r
gs_plot(object, type = NULL, file = NULL, width = 7, height = 5, dpi = 600, ...)
```

## Arguments

- object:

  An agriGeoStatFlow object.

- type:

  Class-aware plot type.

- file:

  Optional export path.

- width,height:

  Dimensions in inches.

- dpi:

  Raster resolution.

- ...:

  Reserved.

## Value

A ggplot object, or invisibly the exported path.

## Examples

``` r
if (FALSE) gs_plot(cv, "observed_predicted"); gs_plot(surface, file="map.tiff") # \dontrun{}
#> Warning: restarting interrupted promise evaluation
#> Warning: restarting interrupted promise evaluation
#> Warning: restarting interrupted promise evaluation
#> Warning: restarting interrupted promise evaluation
#> Warning: restarting interrupted promise evaluation
#> Error in gs_plot(surface, file = "map.tiff"): No supported plot representation is available for this object.
```
