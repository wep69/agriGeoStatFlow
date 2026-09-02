args <- commandArgs(trailingOnly = TRUE)
target <- if (length(args) >= 1L) args[[1L]] else "1.0.0"
profile <- if (length(args) >= 2L) tolower(args[[2L]]) else "standard"
lib <- Sys.getenv("R_LIBS_USER", unset = NA_character_)

if (!profile %in% c("core", "standard", "full")) {
  stop("profile must be one of: core, standard, full")
}
if (is.na(lib) || !nzchar(lib)) {
  stop("Set R_LIBS_USER to the version-specific validation library before running this script.")
}
dir.create(lib, recursive = TRUE, showWarnings = FALSE)
.libPaths(c(normalizePath(lib, winslash = "/", mustWork = FALSE), .libPaths()))
options(repos = c(CRAN = "https://cloud.r-project.org"))

at_least <- function(v) utils::compareVersion(target, v) >= 0L

core <- c(
  "S7", "sf", "stars", "units", "gstat", "rlang", "vctrs", "tibble",
  "ggplot2", "Matrix", "jsonlite", "digest", "testthat", "knitr",
  "rmarkdown", "sessioninfo", "pkgbuild"
)

standard <- character()
if (at_least("0.1.0")) standard <- c(standard, "deldir", "crosstalk", "plotly", "terra")
if (at_least("0.2.0")) standard <- c(standard, "fields", "expint", "MASS")
if (at_least("0.3.0")) standard <- c(standard, "BalancedSampling", "clhs", "spsann", "spbal", "Spbsampling", "mvtnorm")
if (at_least("0.4.0")) standard <- c(standard, "mpspline2", "aqp", "ncdf4")
if (at_least("0.5.0")) standard <- c(standard, "sp", "spacetime", "sftime")
if (at_least("0.6.0")) standard <- c(standard, "sperrorest", "CAST", "future.apply")
if (at_least("0.8.0")) standard <- c(standard, "ranger", "ingredients", "DALEX", "mlr3")
if (at_least("1.0.0")) standard <- c(standard, "flextable", "quarto")

full <- character()
if (at_least("0.7.0")) full <- c(full, "brms", "posterior", "loo", "spBayes", "spTimer", "sdmTMB", "tmbstan", "rstan", "coda")
if (at_least("0.9.0")) full <- c(full, "reticulate")

pkgs <- unique(c(core, if (profile %in% c("standard", "full")) standard, if (profile == "full") full))

install_one <- function(p) {
  if (requireNamespace(p, quietly = TRUE, lib.loc = .libPaths())) {
    message("[OK] already installed: ", p, " ", as.character(utils::packageVersion(p, lib.loc = .libPaths())))
    return(invisible(TRUE))
  }
  message("[INSTALL] ", p)
  tryCatch({
    utils::install.packages(p, lib = lib, dependencies = TRUE)
    if (!requireNamespace(p, quietly = TRUE, lib.loc = .libPaths())) stop("package did not become available")
    message("[PASS] ", p, " ", as.character(utils::packageVersion(p, lib.loc = .libPaths())))
    TRUE
  }, error = function(e) {
    message("[FAIL] ", p, ": ", conditionMessage(e))
    FALSE
  })
}

status <- vapply(pkgs, install_one, logical(1))
if (any(!status)) {
  warning("Some CRAN dependencies failed to install: ", paste(names(status)[!status], collapse = ", "))
}

if (profile == "full" && at_least("0.7.0")) {
  message("\n[INLA] Installing/checking INLA from the official stable repository.")
  if (!requireNamespace("INLA", quietly = TRUE, lib.loc = .libPaths())) {
    tryCatch({
      utils::install.packages(
        "INLA",
        lib = lib,
        repos = c(getOption("repos"), INLA = "https://inla.r-inla-download.org/R/stable"),
        dep = TRUE
      )
    }, error = function(e) message("[INLA FAIL] ", conditionMessage(e)))
  }
  if (requireNamespace("INLA", quietly = TRUE, lib.loc = .libPaths())) {
    message("[INLA PASS] version ", as.character(utils::packageVersion("INLA", lib.loc = .libPaths())))
  } else {
    warning("INLA is not installed. Bayesian full-engine certification cannot be claimed.")
  }
}

cat("\nR:", R.version.string, "\n")
cat("Library:", lib, "\n")
cat("Target release:", target, "\n")
cat("Dependency profile:", profile, "\n")
cat("Build tools:", tryCatch(pkgbuild::has_build_tools(debug = FALSE), error = function(e) FALSE), "\n")
if (requireNamespace("sf", quietly = TRUE)) print(sf::sf_extSoftVersion())
