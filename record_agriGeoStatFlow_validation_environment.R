args <- commandArgs(trailingOnly = TRUE)
version_expected <- if (length(args)) args[[1]] else as.character(packageVersion("agriGeoStatFlow"))

cat("agriGeoStatFlow expected:", version_expected, "\n")
cat("agriGeoStatFlow installed:", as.character(packageVersion("agriGeoStatFlow")), "\n\n")

cat("--- sessionInfo ---\n")
print(sessionInfo())

if (requireNamespace("sessioninfo", quietly = TRUE)) {
  cat("\n--- sessioninfo::session_info ---\n")
  print(sessioninfo::session_info())
}

if (requireNamespace("sf", quietly = TRUE)) {
  cat("\n--- sf external libraries ---\n")
  print(sf::sf_extSoftVersion())
}

engines <- c(
  "S7", "sf", "stars", "units", "gstat", "fields",
  "BalancedSampling", "clhs", "mpspline2", "sperrorest", "CAST",
  "brms", "posterior", "loo", "spBayes", "spTimer", "sdmTMB",
  "ranger", "reticulate"
)

cat("\n--- package versions ---\n")
for (p in engines) {
  if (requireNamespace(p, quietly = TRUE)) {
    cat(sprintf("%-20s %s\n", p, as.character(packageVersion(p))))
  } else {
    cat(sprintf("%-20s NOT INSTALLED\n", p))
  }
}
