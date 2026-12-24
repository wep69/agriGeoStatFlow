# Internal guardrails added in the 1.0.2 development line (Phase 1).
# No public API is added here: every helper is dot-prefixed and unexported.

.gs_with_seed <- function(seed, expr) {
  if (is.null(seed) || !length(seed)) return(force(expr))
  had <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  if (had) old <- get(".Random.seed", envir = .GlobalEnv)
  on.exit({
    if (had) assign(".Random.seed", old, envir = .GlobalEnv)
    else if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
      rm(".Random.seed", envir = .GlobalEnv)
  }, add = TRUE)
  set.seed(as.integer(seed))
  force(expr)
}

.gs_coord_key <- function(data) {
  xy <- .gs_coords(data)
  paste(sprintf("%.10g", xy[, 1]), sprintf("%.10g", xy[, 2]), sep = ":")
}

.gs_check_response_values <- function(y, response, context = "this operation",
                                      require_variation = TRUE, min_n = 1L) {
  y <- as.numeric(y)
  if (length(y) < min_n)
    .gs_abort(sprintf("`%s` requires at least %d observations in %s (got %d).",
                      response, min_n, context, length(y)),
              "agrigeostat_error_data")
  if (any(!is.finite(y)))
    .gs_abort(sprintf("Response `%s` contains %d missing/non-finite value(s); remove or impute them explicitly before %s.",
                      response, sum(!is.finite(y)), context),
              "agrigeostat_error_data")
  if (isTRUE(require_variation) && length(y) > 1L &&
      stats::sd(y) <= .Machine$double.eps * max(1, abs(mean(y))))
    .gs_abort(sprintf("Response `%s` is (numerically) constant in %s; a variogram/kriging model is not identifiable. Use the constant itself as the prediction, or supply varying data.",
                      response, context),
              "agrigeostat_error_data")
  invisible(y)
}

.gs_check_covariates <- function(data, covariates, context = "this operation") {
  for (cv in covariates) {
    v <- data[[cv]]
    if (!is.numeric(v))
      .gs_abort(sprintf("Covariate `%s` must be numeric in %s.", cv, context),
                "agrigeostat_error_data")
    if (any(!is.finite(v)))
      .gs_abort(sprintf("Covariate `%s` contains %d missing/non-finite value(s) in %s.",
                        cv, sum(!is.finite(v)), context),
                "agrigeostat_error_data")
  }
  invisible(TRUE)
}

.gs_duplicate_status <- function(data, response = NULL) {
  key <- .gs_coord_key(data)
  dup <- duplicated(key) | duplicated(key, fromLast = TRUE)
  counts <- table(key[dup])
  out <- list(n_duplicated_rows = sum(dup),
              n_duplicated_locations = length(unique(key[dup])),
              conflicting = FALSE,
              n_rows = length(key),
              n_locations = length(unique(key)),
              replicate_counts = stats::setNames(as.integer(counts), names(counts)),
              max_replicates = if (length(counts)) max(counts) else 1L)
  if (!is.null(response) && any(dup) && response %in% names(data)) {
    y <- as.numeric(data[[response]])
    out$conflicting <- any(vapply(split(y[dup], key[dup]),
                                  function(z) length(unique(z)) > 1L, logical(1)))
  }
  out
}

.gs_warn_duplicates <- function(data, response, context) {
  st <- .gs_duplicate_status(data, response)
  if (st$n_duplicated_rows > 0L)
    .gs_warn(sprintf("%s: %d row(s) share coordinates at %d location(s)%s. Duplicated locations are kept together in cross-validation folds. For kriging/IDW prediction the replicates at each location are averaged (mean of the response and of any UK covariates; replicate counts are recorded in the fit provenance), so prediction at a duplicated location targets the location mean, not an individual replicate; declare meas_error in gs_spec() for filtered prediction that uses each replicate separately. The empirical variogram still uses every row, so zero-distance pairs inform the nugget.",
                     context, st$n_duplicated_rows, st$n_duplicated_locations,
                     if (isTRUE(st$conflicting)) " with conflicting response values" else ""),
             "agrigeostat_warning_duplicates")
  st
}

# Aggregate replicated locations to their mean for the kriging/IDW engine.
# With two or more duplicated locations the gstat covariance system is
# singular and every prediction comes back NA, so the engine (never the
# stored data, the empirical variogram, or the CV folds) receives one row
# per location: mean of `value_cols`, first row's other columns/geometry.
# Returns the data unchanged when there are no duplicates.
.gs_aggregate_duplicates <- function(data, value_cols) {
  key <- .gs_coord_key(data)
  if (!anyDuplicated(key))
    return(list(data = data, aggregated = FALSE,
                n_rows = nrow(data), n_locations = nrow(data)))
  first <- !duplicated(key)
  out <- data[first, , drop = FALSE]
  grp <- match(key, key[first])
  for (nm in intersect(value_cols, names(data))) {
    v <- as.numeric(data[[nm]])
    out[[nm]] <- as.numeric(tapply(v, grp, mean))
  }
  rownames(out) <- NULL
  list(data = out, aggregated = TRUE,
       n_rows = nrow(data), n_locations = nrow(out))
}

.gs_check_crs_pair <- function(train, newdata, context = "prediction") {
  a <- sf::st_crs(train); b <- sf::st_crs(newdata)
  if (is.na(a) || is.na(b))
    .gs_abort(sprintf("Both training and %s data must carry a defined CRS; a missing CRS is not treated as matching.", context),
              "agrigeostat_error_crs")
  if (a != b)
    .gs_abort(sprintf("Training and %s CRS differ.", context), "agrigeostat_error_crs")
  invisible(TRUE)
}

# Monte Carlo standard error of an empirical quantile, by the order-statistic
# spacing (density) estimator. Returns NA when it cannot be estimated.
.gs_quantile_mcse <- function(x, p) {
  x <- sort(x[is.finite(x)]); n <- length(x)
  if (n < 10L) return(NA_real_)
  k <- max(1L, floor(sqrt(n)))
  i <- min(max(1L, round(p * n)), n)
  lo <- x[max(1L, i - k)]; hi <- x[min(n, i + k)]
  if (!is.finite(hi - lo) || hi <= lo) return(NA_real_)
  dens <- (min(n, i + k) - max(1L, i - k)) / (n * (hi - lo))
  if (!is.finite(dens) || dens <= 0) return(NA_real_)
  sqrt(p * (1 - p) / n) / dens
}

.gs_prob_mcse <- function(p, n) {
  if (!is.finite(p) || !is.finite(n) || n <= 0) return(NA_real_)
  sqrt(p * (1 - p) / n)
}

# Covariance (signal part) implied by a fitted gstat variogram model at the
# distances in `d`, honouring geometric anisotropy by coordinate transform.
.gs_aniso_transform <- function(xy, anisotropy) {
  if (!.gs_is_s7(anisotropy, AnisotropySpec) || anisotropy@range_ratio >= 1)
    return(xy)
  th <- anisotropy@rotation * pi / 180  # azimuth, clockwise from north (+y)
  major <- c(sin(th), cos(th)); minor <- c(cos(th), -sin(th))
  cbind(as.numeric(xy %*% major), as.numeric(xy %*% minor) / anisotropy@range_ratio)
}

.gs_model_covariance <- function(model, d) {
  # model: gstat variogram data.frame (backend_fit). d: distance matrix/vector.
  u <- sort(unique(as.numeric(d)))
  vl <- gstat::variogramLine(model, dist_vector = u, covariance = TRUE)
  cv <- stats::approx(vl$dist, vl$gamma, xout = as.numeric(d), rule = 2,
                      ties = "ordered")$y
  if (is.matrix(d)) matrix(cv, nrow(d), ncol(d)) else cv
}
