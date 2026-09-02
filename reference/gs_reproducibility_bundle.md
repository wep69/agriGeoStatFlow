# Create a checksummed reproducibility bundle

Creates provenance, selected derived products, session information, a
manifest and SHA-256 checksums. Raw data are excluded unless explicitly
requested.

## Usage

``` r
gs_reproducibility_bundle(object, path, include_data = FALSE, include_predictions = TRUE, include_session = TRUE, checksum = "sha256")
```

## Arguments

- object:

  An agriGeoStatFlow object.

- path:

  Destination directory.

- include_data:

  Explicitly include stored data.

- include_predictions:

  Include stored prediction products when available.

- include_session:

  Include session metadata.

- checksum:

  Checksum algorithm; currently sha256.

## Value

The normalized bundle path invisibly.

## Examples

``` r
if (FALSE) gs_reproducibility_bundle(cv, "bundle") # \dontrun{}
```
