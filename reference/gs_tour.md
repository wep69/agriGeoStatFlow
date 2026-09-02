# Guided teaching workflow

Returns a progressive teaching sequence using frozen synthetic datasets.
Heavy optional engines are not run by default.

## Usage

``` r
gs_tour(topic = c("soil_mapping", "sampling", "3d_soil", "spatiotemporal", "bayesian", "geo_ml"), run = FALSE, seed = 260901)
```

## Arguments

- topic:

  Guided workflow topic.

- run:

  Create a lightweight deterministic artifact.

- seed:

  Recorded teaching seed.

## Value

A list with dataset, ordered steps and optional artifact.

## Examples

``` r
gs_tour("soil_mapping")
#> $topic
#> [1] "soil_mapping"
#> 
#> $dataset
#> [1] "agri_soil_grid"
#> 
#> $steps
#> # A tibble: 8 × 2
#>    step instruction                      
#>   <int> <chr>                            
#> 1     1 Normalize CRS-aware point data   
#> 2     2 Audit support and duplicates     
#> 3     3 Run ESDA                         
#> 4     4 Estimate and fit variogram       
#> 5     5 Fit OK and deterministic baseline
#> 6     6 Validate before mapping          
#> 7     7 Summarize uncertainty            
#> 8     8 Export report and provenance     
#> 
#> $seed
#> [1] 260901
#> 
#> $artifact
#> NULL
#> 
#> $package_version
#> [1] "1.0.0"
#> 
```
