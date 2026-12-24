# Phase 3A (1.2.0.9002, post blind-verification corrections):
# probabilistic calibration, declared validation
# estimands with NNDM/kNNDM fold construction, criterion uncertainty for
# comparisons, and calculated variogram envelopes. No public API is
# added here: every helper is dot-prefixed and unexported; behaviour
# enters through existing verbs, spec/... options, new columns and
# metadata. Scores are proper scoring rules computed in closed form
# (Gaussian predictive) or from stored replicates (ensemble), never
# invented from a point prediction alone. Missing/non-finite inputs
# are counted, and headline values follow the Phase 1 rule: any
# missing held-out prediction makes headline metrics NA.

# ---- Proper scores ---------------------------------------------------

# CRPS of a Gaussian predictive N(mu, sigma^2) at observation obs:
# sigma * [z (2 Phi(z) - 1) + 2 phi(z) - 1/sqrt(pi)], z = (obs-mu)/sigma.
.gs_crps_gaussian <- function(obs, mu, sigma) {
  obs <- as.numeric(obs); mu <- as.numeric(mu); sigma <- as.numeric(sigma)
  out <- rep(NA_real_, length(obs))
  ok <- is.finite(obs) & is.finite(mu) & is.finite(sigma) & sigma > 0
  z <- (obs[ok] - mu[ok]) / sigma[ok]
  out[ok] <- sigma[ok] * (z * (2 * stats::pnorm(z) - 1) +
                            2 * stats::dnorm(z) - 1 / sqrt(pi))
  out
}

# Interval score (Winkler) for a central (1-alpha) interval [lower, upper].
.gs_interval_score <- function(obs, lower, upper, level) {
  obs <- as.numeric(obs); lower <- as.numeric(lower)
  upper <- as.numeric(upper); alpha <- 1 - level
  out <- rep(NA_real_, length(obs))
  ok <- is.finite(obs) & is.finite(lower) & is.finite(upper) & lower <= upper
  out[ok] <- (upper[ok] - lower[ok]) +
    (2 / alpha) * pmax(lower[ok] - obs[ok], 0) +
    (2 / alpha) * pmax(obs[ok] - upper[ok], 0)
  out
}

# Empirical (ensemble) CRPS per location: rows of M are locations,
# columns replicates. CRPS = mean|rep - obs| - 0.5 mean|rep - rep'|,
# the pairwise term by the sorted-replicate identity. This is the
# plug-in ensemble CRPS (finite-replicate bias is declared, not
# corrected silently).
.gs_crps_ensemble <- function(obs, M) {
  M <- as.matrix(M); obs <- as.numeric(obs)
  vapply(seq_len(nrow(M)), function(i) {
    z <- sort(M[i, is.finite(M[i, ])])
    m <- length(z)
    if (!is.finite(obs[i]) || m < 2L) return(NA_real_)
    mean(abs(z - obs[i])) -
      sum((2 * seq_len(m) - m - 1) * z) / (m * m)
  }, numeric(1))
}

.gs_pit_gaussian <- function(obs, mu, sigma) {
  out <- rep(NA_real_, length(obs))
  ok <- is.finite(obs) & is.finite(mu) & is.finite(sigma) & sigma > 0
  out[ok] <- stats::pnorm((obs[ok] - mu[ok]) / sigma[ok])
  out
}

# Ensemble PIT with mid-rank tie handling: (#{rep < obs} +
# 0.5 #{rep == obs}) / m. Deterministic; no randomisation is hidden.
.gs_pit_ensemble <- function(obs, M) {
  M <- as.matrix(M); obs <- as.numeric(obs)
  vapply(seq_len(nrow(M)), function(i) {
    z <- M[i, is.finite(M[i, ])]
    if (!is.finite(obs[i]) || length(z) < 2L) return(NA_real_)
    (sum(z < obs[i]) + 0.5 * sum(z == obs[i])) / length(z)
  }, numeric(1))
}

.gs_pit_summary <- function(pit) {
  p <- pit[is.finite(pit)]
  if (!length(p))
    return(list(pit_mean = NA_real_, pit_sd = NA_real_,
                pit_ks = NA_real_, n_pit = 0L))
  # KS distance to Uniform(0,1), descriptive only: held-out PIT values
  # share folds/models, so no iid p-value is reported.
  ps <- sort(p); n <- length(ps)
  ks <- max(abs(c(seq_len(n) / n, (seq_len(n) - 1) / n) -
                  rep(ps, 2L)))
  list(pit_mean = mean(p),
       pit_sd = if (n > 1L) stats::sd(p) else NA_real_,
       pit_ks = ks, n_pit = n)
}

.gs_check_levels <- function(levels, context = "levels") {
  levels <- as.numeric(levels)
  if (!length(levels) || any(!is.finite(levels)) ||
      any(levels <= 0 | levels >= 1) || anyDuplicated(levels))
    .gs_abort(sprintf("`%s` must be distinct probability levels in (0, 1).",
                      context), "agrigeostat_error_calibration")
  sort(levels)
}

# Calibration table from per-location interval bounds at each level.
# mcse_coverage is the binomial SE sqrt(p(1-p)/n_used); it ignores
# fold/location correlation and is labelled as such in `source`/docs.
.gs_calibration_table <- function(obs, lower_list, upper_list, levels,
                                  source, usable = NULL,
                                  extra_status = character()) {
  rows <- lapply(seq_along(levels), function(j) {
    lo <- lower_list[[j]]; hi <- upper_list[[j]]
    # `usable` carries row-level validity that the bounds alone do
    # not encode (Gaussian se <= 0 gives a degenerate bound that must
    # NOT count as a usable interval: it disagreed with the CRPS/PIT
    # headline, which is NA for se <= 0).
    ok <- is.finite(obs) & is.finite(lo) & is.finite(hi) & lo <= hi
    if (!is.null(usable)) ok <- ok & usable
    n <- length(obs); n_used <- sum(ok)
    cov <- if (n_used) mean(obs[ok] >= lo[ok] & obs[ok] <= hi[ok])
           else NA_real_
    iscore <- .gs_interval_score(obs, lo, hi, levels[j])
    tibble::tibble(
      level = levels[j], coverage = cov,
      mcse_coverage = .gs_prob_mcse(cov, n_used),
      mean_width = if (n_used) mean(hi[ok] - lo[ok]) else NA_real_,
      interval_score = if (n_used) mean(iscore[ok]) else NA_real_,
      mcse_interval_score = if (n_used > 1L)
        stats::sd(iscore[ok]) / sqrt(n_used) else NA_real_,
      n = n, n_used = n_used, n_missing = n - n_used,
      source = source,
      mcse_basis = "held_out_rows_ignoring_fold_location_correlation_reps_and_duplicates",
      status = paste(c(
        if (!n_used) "no_usable_interval"
        else if (n_used < n) "missing_counted" else "ok",
        extra_status), collapse = ";"))
  })
  do.call(rbind, rows)
}

# Gaussian predictive calibration (CV rows with stored SE, or any
# observed/predicted/se triple). Returns table + per-row scores.
.gs_calibration_gaussian <- function(obs, pred, se,
                                     levels = c(0.5, 0.8, 0.9, 0.95),
                                     source = "gaussian_plugin_se") {
  levels <- .gs_check_levels(levels)
  obs <- as.numeric(obs); pred <- as.numeric(pred); se <- as.numeric(se)
  z <- stats::qnorm(1 - (1 - levels) / 2)
  lower <- lapply(z, function(zz) pred - zz * se)
  upper <- lapply(z, function(zz) pred + zz * se)
  tab <- .gs_calibration_table(obs, lower, upper, levels, source,
                               usable = is.finite(se) & se > 0)
  crps <- .gs_crps_gaussian(obs, pred, se)
  pit <- .gs_pit_gaussian(obs, pred, se)
  ok <- is.finite(crps)
  list(table = tab, crps = crps, pit = pit,
       summary = c(list(
         crps = if (any(ok)) mean(crps[ok]) else NA_real_,
         mcse_crps = if (sum(ok) > 1L)
           stats::sd(crps[ok]) / sqrt(sum(ok)) else NA_real_,
         source = source, n = length(obs), n_used = sum(ok),
         n_missing = length(obs) - sum(ok),
         n_unusable_se = sum(!(is.finite(se) & se > 0)),
         mcse_basis = "held_out_rows_ignoring_fold_location_correlation_reps_and_duplicates"),
         .gs_pit_summary(pit)))
}

# Ensemble calibration from stored replicates (simulation/bootstrap).
.gs_calibration_ensemble <- function(M, truth,
                                     levels = c(0.5, 0.8, 0.9, 0.95),
                                     source = "ensemble_replicates") {
  levels <- .gs_check_levels(levels)
  M <- as.matrix(M); truth <- as.numeric(truth)
  if (length(truth) != nrow(M))
    .gs_abort("`truth` length must equal the simulation/bootstrap support size.",
              "agrigeostat_error_calibration")
  a <- (1 - levels) / 2
  qs <- function(p) apply(M, 1, function(z) {
    z <- z[is.finite(z)]
    if (length(z) < 2L) NA_real_
    else stats::quantile(z, p, names = FALSE)
  })
  lower <- lapply(a, qs); upper <- lapply(1 - a, qs)
  # Missing replicates are counted, never silently dropped: a row
  # whose replicates are half NA still yields quantiles, but the
  # table/summary must say so. Small ensembles (< 40 finite
  # replicates) have materially biased quantile-interval coverage
  # and PIT (e.g. nominal 95% coverage ~0.87 at m = 19 even when the
  # truth is drawn from the replicate distribution); that is a
  # named status, not "ok".
  n_finite_rep <- rowSums(is.finite(M))
  n_missing_rep_cells <- sum(!is.finite(M))
  n_rows_missing_rep <- sum(n_finite_rep < ncol(M))
  small_ensemble <- any(n_finite_rep >= 2L & n_finite_rep < 40L)
  extra_status <- c(
    if (n_missing_rep_cells > 0L) "missing_replicates_counted",
    if (small_ensemble)
      "small_ensemble_quantile_coverage_and_pit_biased")
  tab <- .gs_calibration_table(truth, lower, upper, levels, source,
                               extra_status = extra_status)
  tab$n_rep <- ncol(M)
  tab$n_rep_min <- if (length(n_finite_rep)) min(n_finite_rep) else 0L
  tab$n_missing_replicates <- n_missing_rep_cells
  tab$n_rows_missing_replicates <- n_rows_missing_rep
  crps <- .gs_crps_ensemble(truth, M)
  pit <- .gs_pit_ensemble(truth, M)
  ok <- is.finite(crps)
  list(table = tab, crps = crps, pit = pit,
       summary = c(list(
         crps = if (any(ok)) mean(crps[ok]) else NA_real_,
         mcse_crps = if (sum(ok) > 1L)
           stats::sd(crps[ok]) / sqrt(sum(ok)) else NA_real_,
         source = source, n = length(truth), n_used = sum(ok),
         n_missing = length(truth) - sum(ok),
         n_rep = ncol(M),
         n_rep_min = if (length(n_finite_rep)) min(n_finite_rep) else 0L,
         n_rep_median = if (length(n_finite_rep))
           stats::median(n_finite_rep) else NA_real_,
         n_missing_replicates = n_missing_rep_cells,
         n_rows_missing_replicates = n_rows_missing_rep,
         small_ensemble = small_ensemble,
         mcse_basis = "locations_ignoring_spatial_correlation"),
         .gs_pit_summary(pit)))
}

# ---- Nearest-neighbour distances and the declared estimand ----------

.gs_nn_dist <- function(from_xy, to_xy) {
  from_xy <- as.matrix(from_xy); to_xy <- as.matrix(to_xy)
  if (!nrow(from_xy) || !nrow(to_xy)) return(rep(NA_real_, nrow(from_xy)))
  # Chunked to bound memory on large prediction supports.
  out <- numeric(nrow(from_xy))
  chunk <- max(1L, floor(2e6 / nrow(to_xy)))
  for (s in seq(1L, nrow(from_xy), by = chunk)) {
    ix <- s:min(nrow(from_xy), s + chunk - 1L)
    dx <- outer(from_xy[ix, 1], to_xy[, 1], "-")
    dy <- outer(from_xy[ix, 2], to_xy[, 2], "-")
    out[ix] <- sqrt(apply(dx * dx + dy * dy, 1, min))
  }
  out
}

.gs_wasserstein1 <- function(a, b) {
  a <- sort(a[is.finite(a)]); b <- sort(b[is.finite(b)])
  if (!length(a) || !length(b)) return(NA_real_)
  # Integral of |F_a - F_b| over the pooled support.
  x <- sort(unique(c(a, b)))
  fa <- findInterval(x, a) / length(a)
  fb <- findInterval(x, b) / length(b)
  sum(abs(fa[-length(x)] - fb[-length(x)]) * diff(x))
}

.gs_nn_summary <- function(train_test, prediction_sample = NULL,
                           weighting = "held_out_rows") {
  # Two weightings coexist and are now declared, not conflated:
  # fold construction/diagnostics weight each unique location once
  # per repetition; CV metadata weights each held-out row (so
  # duplicated locations and repetitions count per row). The
  # `weighting` column and the wasserstein1 attribute follow the
  # caller's declared weighting.
  one <- function(v, nm, w) {
    v <- v[is.finite(v)]
    if (!length(v))
      return(tibble::tibble(source = nm, n = 0L, mean = NA_real_,
                            q10 = NA_real_, median = NA_real_,
                            q90 = NA_real_, max = NA_real_,
                            weighting = w))
    tibble::tibble(source = nm, n = length(v), mean = mean(v),
                   q10 = stats::quantile(v, 0.1, names = FALSE),
                   median = stats::median(v),
                   q90 = stats::quantile(v, 0.9, names = FALSE),
                   max = max(v), weighting = w)
  }
  out <- one(train_test, "train_test_nn", weighting)
  if (!is.null(prediction_sample))
    out <- rbind(out, one(prediction_sample, "prediction_sample_nn",
                          "prediction_support_points"))
  attr(out, "wasserstein1") <- if (!is.null(prediction_sample))
    .gs_wasserstein1(train_test, prediction_sample) else NA_real_
  attr(out, "wasserstein1_weighting") <- weighting
  out
}

# Condition the estimand status/text on the realised matching
# quality. A declared NNDM/kNNDM construction whose folds were
# relaxed, or whose realised NN distribution is far from the target
# (relative Wasserstein-1 > 0.25 of the target mean), must not be
# reported as "distance_matched": the type stays
# extrapolation_new_area (that is what was attempted) but the status
# and text say the matching is poor/relaxed and the score may be
# optimistic (realised distances shorter than target) or pessimistic.
.gs_estimand_finalize <- function(info, diagnostics) {
  if (is.null(diagnostics) ||
      !identical(info$status, "distance_matched_nndm"))
    return(info)
  relaxed <- diagnostics$relaxed_folds %||% 0L
  rel <- diagnostics$relative_wasserstein1 %||% NA_real_
  poor <- (is.finite(rel) && rel > 0.25)
  if (!poor && relaxed == 0L) return(info)
  info$status <- if (poor && relaxed > 0L)
    "distance_matching_poor_and_relaxed_folds"
  else if (poor) "distance_matching_poor"
  else "distance_matching_relaxed_folds_present"
  info$matching_quality <- list(
    relaxed_folds = relaxed,
    wasserstein1_unique_location = diagnostics$wasserstein1,
    relative_wasserstein1 = rel,
    realised_mean_nn_unique_location = diagnostics$realised_mean,
    target_mean_nn = diagnostics$target_mean,
    threshold_relative_wasserstein1 = 0.25)
  info$text <- paste0(
    info$text,
    sprintf(paste0(
      " WARNING: the realised matching is NOT close: %d fold(s) ",
      "were relaxed to satisfy min_train, realised mean ",
      "train-test NN distance (unique-location weighting) is %s ",
      "vs target mean %s, Wasserstein-1 discrepancy %s ",
      "(relative %s; declared poor-matching threshold 0.25). ",
      "Read this score as extrapolation at the realised ",
      "distances stored in the diagnostics, not as a ",
      "distance-matched new-area estimate."),
      relaxed,
      format(diagnostics$realised_mean %||% NA_real_, digits = 4),
      format(diagnostics$target_mean %||% NA_real_, digits = 4),
      format(diagnostics$wasserstein1 %||% NA_real_, digits = 4),
      format(rel, digits = 3)))
  info$matching_warning <- info$text
  info
}

# The validation estimand is declared, never implied by the scheme
# name alone. `declared` is the user's estimand= declaration (or
# NULL); the returned type/text state what the number estimates and
# what it does not.
.gs_estimand_info <- function(scheme, declared = NULL,
                              nndm_mode = NULL) {
  if (!is.null(declared)) {
    declared <- match.arg(declared,
                          c("interpolation", "extrapolation_new_area",
                            "held_out_blocks"))
  }
  if (!is.null(nndm_mode)) {
    type <- "extrapolation_new_area"
    status <- "distance_matched_nndm"
    text <- sprintf(paste0(
      "%s cross-validation: folds are constructed so the ",
      "distribution of train-test nearest-neighbour distances ",
      "matches the distribution of prediction-to-sample ",
      "nearest-neighbour distances for the declared prediction ",
      "support, so the estimand is prediction error when ",
      "extrapolating to that new area/support, not interpolation ",
      "among sampled locations."),
      if (identical(nndm_mode, "knndm")) "kNNDM" else "NNDM")
    if (!is.null(declared) && declared != "extrapolation_new_area")
      .gs_abort(sprintf(paste0(
        "Declared estimand '%s' contradicts the NNDM/kNNDM fold ",
        "construction, whose estimand is extrapolation to the ",
        "declared prediction support. Declare ",
        "estimand = 'extrapolation_new_area' or drop `nndm`."),
        declared), "agrigeostat_error_resampling")
    return(list(type = type, status = status, text = text))
  }
  if (identical(declared, "extrapolation_new_area")) {
    return(list(
      type = "extrapolation_new_area",
      status = "declared_extrapolation_without_distance_matching",
      text = paste0(
        "User-declared estimand: extrapolation to a new area. ",
        "WARNING: these folds were not distance-matched to a ",
        "declared prediction support (no `nndm` declaration), so ",
        "train-test nearest-neighbour distances may be much ",
        "smaller than prediction-to-sample distances and the ",
        "score can be optimistic for the declared estimand. ",
        "Declare nndm = list(mode = 'knndm', prediction_xy = ...) ",
        "in the spcv_*() spec to match the distance distribution.")))
  }
  if (identical(scheme, "loo")) {
    if (!is.null(declared) && declared != "interpolation")
      .gs_abort(sprintf(paste0(
        "Declared estimand '%s' contradicts leave-one-location-out ",
        "folds, whose estimand is interpolation at sampled ",
        "locations. Declare a spatial/NNDM scheme for that ",
        "estimand instead of relabelling LOO."), declared),
        "agrigeostat_error_resampling")
    return(list(
      type = "interpolation",
      status = "leave_one_location_out",
      text = paste0(
        "Leave-one-location-out estimand: prediction error at a ",
        "held-out sampled location given all other sampled ",
        "locations (interpolation geometry). It does not estimate ",
        "error in unsampled zones far from the sample; declare a ",
        "spatial/NNDM scheme for that estimand.")))
  }
  if (identical(scheme, "ltlo")) {
    return(list(
      type = if (!is.null(declared)) declared else "held_out_blocks",
      status = "leave_location_and_time_out",
      text = paste0(
        "Leave-location-and-time-out estimand: prediction error ",
        "at held-out location/time combinations under the declared ",
        "space/time buffers. It estimates transfer to new ",
        "locations and times jointly, not interpolation at sampled ",
        "locations/times.")))
  }
  list(
    type = if (!is.null(declared)) declared else "held_out_blocks",
    status = if (identical(declared, "interpolation"))
      "declared_interpolation_spatial_holdout_geometry_not_distance_matched"
    else "spatial_holdout_not_distance_matched",
    text = sprintf(paste0(
      "Spatial (%s) holdout estimand: prediction error at held-out ",
      "spatial blocks/clusters at the realised train-test ",
      "nearest-neighbour distances (stored in metadata$nn_distances). ",
      "Without a declared prediction support and NNDM/kNNDM ",
      "distance matching this is not automatically an ",
      "extrapolation-to-new-area estimate.%s"), scheme,
      if (identical(declared, "interpolation"))
        paste0(" The user declared estimand = 'interpolation'; ",
               "that declaration is recorded, but block/cluster ",
               "holdout geometry is not interpolation geometry ",
               "unless the realised NN distances say so.")
      else ""))
}

# Parse/validate an nndm declaration from a spcv_*() spec's options
# or gs_cv()/gs_ml() dots. Returns NULL when absent.
.gs_parse_nndm <- function(x, context = "nndm") {
  if (is.null(x)) return(NULL)
  if (!is.list(x) || is.null(x$mode))
    .gs_abort(sprintf(paste0(
      "`%s` must be a list with mode = 'knndm' or 'nndm' and ",
      "prediction_xy (matrix/data.frame with x/y columns, or an sf ",
      "prediction support). The prediction support is required: ",
      "NNDM matching is undefined without the distances the ",
      "prediction task will actually face."), context),
      "agrigeostat_error_resampling")
  mode <- match.arg(x$mode, c("knndm", "nndm"))
  unknown <- setdiff(names(x), c("mode", "k", "prediction_xy",
                                 "prediction_points", "min_train",
                                 "n_candidates"))
  if (length(unknown))
    .gs_abort(sprintf("Unknown `%s` field(s): %s.", context,
                      paste(unknown, collapse = ", ")),
              "agrigeostat_error_resampling")
  px <- x$prediction_xy %||% x$prediction_points
  if (is.null(px))
    .gs_abort(sprintf(paste0(
      "`%s$prediction_xy` is required: declare the prediction ",
      "support whose nearest-neighbour distances to the sample ",
      "the folds must match."), context),
      "agrigeostat_error_resampling")
  if (inherits(px, "sf")) px <- sf::st_coordinates(px)[, 1:2, drop = FALSE]
  else if (is.data.frame(px)) {
    if (!all(c("x", "y") %in% names(px)))
      .gs_abort(sprintf("`%s$prediction_xy` data.frame must have x/y columns.",
                        context), "agrigeostat_error_resampling")
    px <- as.matrix(px[, c("x", "y")])
  } else px <- as.matrix(px)
  if (!is.numeric(px) || ncol(px) != 2L || !nrow(px) ||
      any(!is.finite(px)))
    .gs_abort(sprintf("`%s$prediction_xy` must be a finite n x 2 coordinate matrix.",
                      context), "agrigeostat_error_resampling")
  k <- x$k %||% NULL
  if (!is.null(k) && (length(k) != 1L || !is.finite(k) || k < 2L))
    .gs_abort(sprintf("`%s$k` must be >= 2.", context),
              "agrigeostat_error_resampling")
  min_train <- x$min_train %||% 5L
  if (length(min_train) != 1L || !is.finite(min_train) || min_train < 2L)
    .gs_abort(sprintf("`%s$min_train` must be >= 2.", context),
              "agrigeostat_error_resampling")
  n_cand <- x$n_candidates %||% 60L
  if (length(n_cand) != 1L || !is.finite(n_cand) || n_cand < 1L)
    .gs_abort(sprintf("`%s$n_candidates` must be >= 1 (it is honoured as declared, never silently raised).",
                      context), "agrigeostat_error_resampling")
  list(mode = mode, k = if (is.null(k)) NULL else as.integer(k),
       prediction_xy = px, min_train = as.integer(min_train),
       n_candidates = as.integer(n_cand))
}

# NNDM / kNNDM fold construction on unique locations (duplicated
# coordinates always share a fold). The caller sets the seed; the
# realised distance distributions and the matching discrepancy are
# attached as attr(folds, "nndm_diagnostics"). Diagnostics weight
# unique locations (per repetition for kNNDM); CV metadata weights
# held-out rows -- both weightings are declared where stored.
# Declarations that would have no effect here (carrier size/buffer,
# reps for mode = "nndm", k above the number of locations) are
# errors, never silently capped/ignored.
.gs_nndm_folds <- function(xy, key, spec, nndm) {
  xy <- as.matrix(xy); n <- nrow(xy)
  loc <- match(key, unique(key))
  uxy <- xy[!duplicated(key), , drop = FALSE]
  U <- nrow(uxy)
  if (U < 4L)
    .gs_abort("NNDM/kNNDM needs at least four unique locations.",
              "agrigeostat_error_resampling")
  if (length(spec@size) && is.finite(spec@size))
    .gs_abort("`size` (block size) has no effect with `nndm` fold construction and is refused rather than ignored; drop `size` or drop `nndm`.",
              "agrigeostat_error_resampling")
  if (is.finite(spec@buffer) && spec@buffer > 0)
    .gs_abort("A declared buffer/radius has no effect with `nndm` fold construction and is refused rather than ignored; the realised train-test NN distances are governed by the declared prediction support. Drop the buffer/radius or drop `nndm`.",
              "agrigeostat_error_resampling")
  if (identical(nndm$mode, "nndm") && spec@reps > 1L)
    .gs_abort("`reps > 1` has no effect with nndm mode = 'nndm' (one fold per location) and is refused rather than ignored; use mode = 'knndm' for repetitions.",
              "agrigeostat_error_resampling")
  target <- .gs_nn_dist(nndm$prediction_xy, uxy)
  dloc <- as.matrix(stats::dist(uxy))
  diag(dloc) <- Inf
  folds <- list(); z <- 0L
  realised <- numeric()
  assigned_nn <- NULL
  if (identical(nndm$mode, "nndm")) {
    # One held-out location per fold; training locations closer than
    # the assigned target distance are excluded, so the realised
    # train-test NN distance is at least the assigned distance.
    # Folds where min_train forces closer training locations are
    # "relaxed": counted, identified, and conditioned on in the
    # estimand status (never silent).
    assigned <- stats::quantile(target,
                                (sample.int(U) - 0.5) / U,
                                names = FALSE, type = 7)
    assigned_nn <- assigned
    relaxed_ids <- integer()
    for (i in seq_len(U)) {
      keep_loc <- setdiff(which(dloc[i, ] > assigned[i]), i)
      if (length(keep_loc) < nndm$min_train) {
        keep_loc <- order(dloc[i, ])[seq_len(min(U - 1L,
                                                 nndm$min_train))]
        keep_loc <- setdiff(keep_loc, i)
        relaxed_ids <- c(relaxed_ids, i)
      }
      test <- which(loc == i); train <- which(loc %in% keep_loc)
      if (!length(train) || !length(test))
        .gs_abort("An NNDM fold has an empty training/test set.",
                  "agrigeostat_error_resampling")
      z <- z + 1L
      folds[[z]] <- list(train = train, test = test, rep = 1L, fold = i)
      realised <- c(realised, min(dloc[i, keep_loc]))
    }
    diag_info <- list(mode = "nndm", k = U, n_candidates = NA_integer_,
                      relaxed_folds = length(relaxed_ids),
                      relaxed_fold_ids = relaxed_ids,
                      assigned_nn = assigned_nn)
  } else {
    k_declared <- nndm$k %||% if (length(spec@k)) spec@k else 5L
    if (k_declared > U - 1L)
      .gs_abort(sprintf(paste0(
        "kNNDM k = %d exceeds the %d unique locations minus one; ",
        "k is not silently capped. Declare k <= %d."),
        k_declared, U, U - 1L), "agrigeostat_error_resampling")
    k <- as.integer(k_declared)
    if (k < 2L)
      .gs_abort("kNNDM needs k >= 2 and more unique locations than k.",
                "agrigeostat_error_resampling")
    score_assignment <- function(fid) {
      nn <- vapply(seq_len(U), function(i)
        min(dloc[i, fid != fid[i]]), numeric(1))
      if (any(!is.finite(nn))) return(list(score = Inf, nn = nn))
      list(score = .gs_wasserstein1(nn, target), nn = nn)
    }
    # A candidate is feasible only if every fold leaves at least
    # min_train training locations. Candidates are FILTERED by
    # feasibility before ranking by matching score: previously the
    # best-scoring candidate was picked first and the whole call
    # errored even when feasible candidates existed in the pool.
    min_train_of <- function(fid) U - max(table(fid))
    candidates <- list()
    n_cand <- nndm$n_candidates
    sx <- scale(uxy)
    sx[!is.finite(sx)] <- 0
    draw_candidate <- function(cand) {
      if (cand %% 3L == 1L) {
        km <- tryCatch(stats::kmeans(sx, centers = k, nstart = 1L,
                                     iter.max = 50L),
                       error = function(e) NULL)
        if (is.null(km)) sample(rep(seq_len(k), length.out = U))
        else km$cluster
      } else if (cand %% 3L == 2L) {
        bb <- apply(uxy, 2, range)
        size <- max(diff(bb[, 1]), diff(bb[, 2])) /
          sample(c(2, 3, 4, 5, 6, 8), 1L)
        off <- stats::runif(2L, 0, size)
        bid <- interaction(floor((uxy[, 1] + off[1]) / size),
                           floor((uxy[, 2] + off[2]) / size),
                           drop = TRUE)
        ub <- levels(bid)
        if (length(ub) < k) sample(rep(seq_len(k), length.out = U))
        else {
          map <- integer(length(ub))
          map[sample(seq_along(ub))] <-
            rep(seq_len(k), length.out = length(ub))
          map[as.integer(bid)]
        }
      } else {
        sample(rep(seq_len(k), length.out = U))
      }
    }
    add_candidate <- function(fid) {
      if (length(unique(fid)) < k) return(invisible(NULL))
      sc <- score_assignment(fid)
      candidates[[length(candidates) + 1L]] <<-
        list(fid = fid, score = sc$score, nn = sc$nn,
             min_train_locations = min_train_of(fid),
             feasible = min_train_of(fid) >= nndm$min_train)
      invisible(NULL)
    }
    for (cand in seq_len(n_cand)) add_candidate(draw_candidate(cand))
    n_tried <- n_cand
    feasible <- Filter(function(cc) isTRUE(cc$feasible), candidates)
    # If the declared pool contains no feasible candidate but a
    # balanced partition is feasible in principle, draw additional
    # balanced candidates (recorded) instead of erroring on a
    # selection artefact.
    extra <- 0L
    while (!length(feasible) && extra < 200L &&
           U - ceiling(U / k) >= nndm$min_train) {
      extra <- extra + 1L
      add_candidate(sample(rep(seq_len(k), length.out = U)))
      feasible <- Filter(function(cc) isTRUE(cc$feasible), candidates)
    }
    n_tried <- n_tried + extra
    if (!length(candidates))
      .gs_abort("kNNDM could not construct any candidate fold assignment.",
                "agrigeostat_error_resampling")
    if (!length(feasible)) {
      best_min_train <- max(vapply(candidates,
        function(cc) cc$min_train_locations, numeric(1)))
      .gs_abort(sprintf(paste0(
        "No kNNDM candidate assignment leaves min_train = %d ",
        "training locations in every fold (best achievable in the ",
        "pool: %d; a balanced partition would leave %d). Reduce k ",
        "or min_train, or increase n_candidates."),
        nndm$min_train, best_min_train, U - ceiling(U / k)),
        "agrigeostat_error_resampling")
    }
    ord <- order(vapply(feasible, function(cc) cc$score, numeric(1)))
    feasible <- feasible[ord]
    reps_distinct <- spec@reps <= length(feasible)
    if (!reps_distinct)
      .gs_warn(sprintf(paste0(
        "kNNDM reps = %d exceeds the %d feasible candidate ",
        "assignment(s); later repetitions reuse the best feasible ",
        "assignment and are not distinct matchings. Increase ",
        "n_candidates for distinct repetitions."),
        spec@reps, length(feasible)), "agrigeostat_warning_resampling")
    for (r in seq_len(spec@reps)) {
      pick <- feasible[[min(r, length(feasible))]]
      fid <- pick$fid
      for (j in sort(unique(fid))) {
        test <- which(loc %in% which(fid == j))
        train <- setdiff(seq_len(n), test)
        if (!length(test) ||
            length(unique(loc[train])) < nndm$min_train)
          .gs_abort(paste0(
            "Internal error: a feasible kNNDM candidate produced ",
            "a fold below min_train."), "agrigeostat_error_resampling")
        z <- z + 1L
        folds[[z]] <- list(train = train, test = test, rep = r, fold = j)
      }
      realised <- c(realised, pick$nn)
    }
    diag_info <- list(mode = "knndm", k = k,
                      n_candidates = length(candidates),
                      n_candidates_tried = n_tried,
                      n_candidates_feasible = length(feasible),
                      reps_distinct = reps_distinct,
                      relaxed_folds = 0L,
                      relaxed_fold_ids = integer())
  }
  nn_sum <- .gs_nn_summary(realised, target,
                          weighting = "unique_locations_per_repetition")
  w1 <- attr(nn_sum, "wasserstein1")
  target_mean <- mean(target[is.finite(target)])
  attr(folds, "nndm_diagnostics") <- c(diag_info, list(
    wasserstein1 = w1,
    wasserstein1_weighting = "unique_locations_per_repetition",
    relative_wasserstein1 = if (is.finite(w1) && target_mean > 0)
      w1 / target_mean else NA_real_,
    realised_mean = mean(realised[is.finite(realised)]),
    target_mean = target_mean,
    carrier_method = spec@method,
    carrier_method_effect = paste0(
      "none: with `nndm` declared, the spcv_*() carrier method ",
      "name does not affect fold construction; k, reps (knndm), ",
      "seed, min_train and n_candidates do. Non-default size/",
      "buffer/scale declarations are errors."),
    nn_distances = nn_sum,
    target_n = length(target),
    realised_nn = realised, target_nn = target))
  folds
}

# Per-row train-test NN distance for a fold list (rows in test).
.gs_fold_nn <- function(xy, folds) {
  out <- lapply(folds, function(f) {
    d <- .gs_nn_dist(xy[f$test, , drop = FALSE],
                     xy[f$train, , drop = FALSE])
    data.frame(row_id = f$test, rep = f$rep, fold = f$fold,
               nn_dist = d)
  })
  do.call(rbind, out)
}

# ---- Criterion uncertainty (compare / auto / tuning) -----------------

# Per-row contribution and pooling rule for criteria computable from
# stored CV predictions. Returns NULL for criteria that cannot be
# recomputed from rows (no replicate structure to resample).
.gs_criterion_rows <- function(p, criterion) {
  if (!all(c("observed", "predicted") %in% names(p))) return(NULL)
  obs <- as.numeric(p$observed); pred <- as.numeric(p$predicted)
  e <- pred - obs
  se <- if ("se" %in% names(p)) as.numeric(p$se) else NULL
  # SE-dependent criteria: se <= 0 or non-finite is unusable, exactly
  # as in the headline metrics. Previously se = 0 fabricated a
  # finite coverage/interval score in the uncertainty bootstrap
  # while the headline was NA. Invalid rows become NA contributions
  # (counted via the status), never numbers.
  se_criteria <- c("mean_se", "rms_std", "crps", "interval_score",
                   "interval_score_95", "coverage_50", "coverage_80",
                   "coverage_90", "coverage_95")
  invalid_se <- if (is.null(se)) criterion %in% se_criteria &&
      !"crps" %in% names(p)
    else any(!(is.finite(se) & se > 0))
  with_se <- function(v) {
    if (is.null(se)) return(NULL)
    v[!(is.finite(se) & se > 0)] <- NA_real_
    list(v = v, pool = function(v, w) sum(w * v) / sum(w),
         invalid_se = invalid_se)
  }
  cov_level <- switch(criterion, coverage_50 = 0.5, coverage_80 = 0.8,
                      coverage_90 = 0.9, coverage_95 = 0.95, NULL)
  if (!is.null(cov_level)) {
    if (is.null(se))
      return(list(v = rep(NA_real_, length(obs)), pool = NULL,
                  invalid_se = TRUE, no_se_column = TRUE))
    zz <- stats::qnorm(1 - (1 - cov_level) / 2)
    return(with_se(as.numeric(abs(e) <= zz * se)))
  }
  switch(criterion,
    rmse = list(v = e^2, pool = function(v, w)
      sqrt(sum(w * v) / sum(w))),
    mse = list(v = e^2, pool = function(v, w) sum(w * v) / sum(w)),
    mae = list(v = abs(e), pool = function(v, w) sum(w * v) / sum(w)),
    me = , bias = list(v = e, pool = function(v, w)
      sum(w * v) / sum(w)),
    abs_me = list(v = e, pool = function(v, w)
      abs(sum(w * v) / sum(w))),
    mean_se = with_se(se),
    rms_std = if (is.null(se)) NULL else {
      out <- with_se((e / se)^2)
      out$pool <- function(v, w) sqrt(sum(w * v) / sum(w))
      out
    },
    crps = {
      v <- if ("crps" %in% names(p)) as.numeric(p$crps)
           else if (!is.null(se)) .gs_crps_gaussian(obs, pred, se)
           else NULL
      if (is.null(v))
        list(v = rep(NA_real_, length(obs)), pool = NULL,
             invalid_se = TRUE, no_se_column = TRUE)
      else list(v = v, pool = function(v, w) sum(w * v) / sum(w),
                invalid_se = invalid_se && any(!is.finite(v)))
    },
    interval_score_95 = , interval_score = if (is.null(se)) {
      list(v = rep(NA_real_, length(obs)), pool = NULL,
           invalid_se = TRUE, no_se_column = TRUE)
    } else {
      zz <- stats::qnorm(0.975)
      with_se(.gs_interval_score(obs, pred - zz * se, pred + zz * se,
                                 0.95))
    },
    NULL)
}

# Fold-cluster bootstrap of a comparison criterion. Folds (rep/fold
# keys) are resampled with replacement and the criterion is pooled
# over the resampled rows, paired across models when fold keys and
# held-out rows coincide. The best candidate is fixed at the observed
# best for difference intervals (re-selecting it per replicate would
# hide selection bias, which is declared separately). Without at
# least three folds or row-computable criterion, uncertainty stays NA
# with an explicit status: no significance is faked.
.gs_criterion_uncertainty <- function(pred_list, criterion,
                                      level = 0.95, n_boot = 999L,
                                      seed = 20261224L) {
  level <- .gs_check_levels(level, "level")
  if (length(level) != 1L)
    .gs_abort("`level` for criterion uncertainty must be one level.",
              "agrigeostat_error_compare")
  n_boot <- as.integer(n_boot)
  if (length(n_boot) != 1L || is.na(n_boot) || n_boot < 50L)
    .gs_abort("`n_boot` must be an integer >= 50.",
              "agrigeostat_error_compare")
  m <- length(pred_list)
  empty <- tibble::tibble(
    criterion_se = rep(NA_real_, m),
    criterion_lower = rep(NA_real_, m),
    criterion_upper = rep(NA_real_, m),
    criterion_level = rep(level, m),
    diff_vs_best = rep(NA_real_, m),
    diff_se = rep(NA_real_, m),
    diff_lower = rep(NA_real_, m),
    diff_upper = rep(NA_real_, m),
    n_folds = rep(NA_integer_, m),
    criterion_uncertainty_status = rep("not_computed", m))
  rows <- lapply(pred_list, function(p)
    if (is.null(p)) NULL else .gs_criterion_rows(as.data.frame(p),
                                                 criterion))
  if (any(vapply(rows, is.null, logical(1)))) {
    empty$criterion_uncertainty_status <-
      "no_row_replicate_for_criterion"
    return(list(table = empty, paired = FALSE,
                method = "none: criterion not recomputable from stored CV rows"))
  }
  keys <- lapply(pred_list, function(p) {
    p <- as.data.frame(p)
    if (all(c("rep", "fold") %in% names(p)))
      paste(p$rep, p$fold, sep = ":")
    else if ("fold" %in% names(p)) as.character(p$fold)
    else as.character(seq_len(nrow(p)))
  })
  fold_sets <- lapply(keys, function(kk) sort(unique(kk)))
  n_folds <- vapply(fold_sets, length, integer(1))
  empty$n_folds <- as.integer(n_folds)
  if (any(n_folds < 3L)) {
    empty$criterion_uncertainty_status <- "fewer_than_3_folds"
    return(list(table = empty, paired = FALSE,
                method = "none: fewer than 3 folds to resample"))
  }
  # Missing/non-finite row contributions: headline criterion is NA
  # under the Phase 1 rule, so its uncertainty is NA too, counted.
  # Unusable SE (absent column, NA, or se <= 0) is one named cause
  # however it arises; it is not split between two statuses.
  if (any(vapply(rows, function(r) any(!is.finite(r$v)), logical(1)))) {
    bad_se <- any(vapply(rows, function(r) isTRUE(r$invalid_se),
                         logical(1)))
    empty$criterion_uncertainty_status <- if (bad_se)
      "missing_or_unusable_se_counted" else "missing_predictions_counted"
    return(list(table = empty, paired = FALSE,
                method = if (bad_se)
                  "none: missing or unusable (non-finite or <= 0) SE"
                else "none: missing held-out predictions"))
  }
  paired <- length(unique(fold_sets)) == 1L
  if (paired && m > 1L) {
    # Same fold keys is not enough: held-out rows per fold must match.
    sig <- lapply(seq_along(pred_list), function(i) {
      p <- as.data.frame(pred_list[[i]])
      rid <- if ("row_id" %in% names(p)) p$row_id else seq_len(nrow(p))
      tapply(rid, keys[[i]], function(z) paste(sort(z), collapse = ","))
    })
    paired <- length(unique(lapply(sig, function(s)
      paste(names(s), s, collapse = "|")))) == 1L
  }
  pooled <- function(i, fold_weights) {
    w <- fold_weights[keys[[i]]]
    rows[[i]]$pool(rows[[i]]$v, as.numeric(w))
  }
  ones <- lapply(fold_sets, function(fs)
    stats::setNames(rep(1, length(fs)), fs))
  observed <- vapply(seq_len(m), function(i) pooled(i, ones[[i]]),
                     numeric(1))
  spec <- .gs_criterion_spec(criterion)
  score <- if (is.null(spec)) observed
           else .gs_criterion_score(observed, spec)
  best <- if (all(is.finite(score))) which.min(score) else NA_integer_
  boot <- matrix(NA_real_, nrow = n_boot, ncol = m)
  .gs_with_seed(seed, {
    for (b in seq_len(n_boot)) {
      if (paired) {
        fs <- fold_sets[[1]]
        draw <- table(factor(sample(fs, length(fs), replace = TRUE),
                             levels = fs))
        w <- stats::setNames(as.numeric(draw), fs)
        for (i in seq_len(m)) boot[b, i] <- pooled(i, w)
      } else {
        for (i in seq_len(m)) {
          fs <- fold_sets[[i]]
          draw <- table(factor(sample(fs, length(fs), replace = TRUE),
                               levels = fs))
          boot[b, i] <- pooled(i, stats::setNames(as.numeric(draw), fs))
        }
      }
    }
  })
  a <- (1 - level) / 2
  qs <- function(v) stats::quantile(v[is.finite(v)], c(a, 1 - a),
                                     names = FALSE)
  out <- empty
  for (i in seq_len(m)) {
    out$criterion_se[i] <- stats::sd(boot[, i])
    qq <- qs(boot[, i])
    out$criterion_lower[i] <- qq[1]; out$criterion_upper[i] <- qq[2]
    out$criterion_uncertainty_status[i] <-
      if (paired) "fold_cluster_bootstrap_paired"
      else "fold_cluster_bootstrap_unpaired"
  }
  if (!is.na(best) && !is.null(spec)) {
    # Difference on the criterion scale for lower/higher criteria;
    # on the declared score scale for target criteria.
    boot_score <- if (spec$kind %in% c("lower", "higher")) boot
                  else apply(boot, 2, .gs_criterion_score, spec = spec)
    obs_score <- if (spec$kind %in% c("lower", "higher")) observed
                 else score
    if (spec$kind == "higher") {
      boot_score <- -boot_score; obs_score <- -obs_score
    }
    for (i in seq_len(m)) {
      d <- boot_score[, i] - boot_score[, best]
      out$diff_vs_best[i] <- obs_score[i] - obs_score[best]
      out$diff_se[i] <- stats::sd(d)
      qq <- qs(d)
      out$diff_lower[i] <- qq[1]; out$diff_upper[i] <- qq[2]
    }
  } else if (is.null(spec)) {
    out$criterion_uncertainty_status <- paste0(
      out$criterion_uncertainty_status,
      ";direction_undeclared_no_diff")
  }
  list(table = out, paired = paired, best_index = best,
       observed = observed,
       method = sprintf(paste0(
         "fold-cluster bootstrap (B = %d, seed = %s, %s folds); ",
         "percentile interval at level %s; best candidate fixed at ",
         "the observed best for differences; selection bias of the ",
         "winner is not removed by this interval"),
         n_boot, format(seed),
         if (paired) "paired" else "unpaired", format(level)))
}

# ---- Empirical variogram estimators and calculated envelopes ---------

# Own pair computation so robust estimators and envelope replicates
# use exactly the declared estimator/binning. Bins are
# ((b-1)*lag, b*lag] with d <= cutoff (d = 0 pairs from duplicated
# coordinates fall in the first bin, as in gstat).
.gs_empirical_gamma <- function(xy, y, lag, n_lags, cutoff,
                                estimator = "matheron",
                                direction = NULL, tolerance = 22.5,
                                index = NULL) {
  xy <- as.matrix(xy); y <- as.numeric(y); n <- length(y)
  ii <- rep(seq_len(n), each = n); jj <- rep(seq_len(n), times = n)
  keep <- ii < jj
  if (!is.null(index)) keep <- keep & index[ii] != index[jj]
  ii <- ii[keep]; jj <- jj[keep]
  dx <- xy[ii, 1] - xy[jj, 1]; dy <- xy[ii, 2] - xy[jj, 2]
  d <- sqrt(dx * dx + dy * dy)
  # gstat pair inclusion/binning: dist <= cutoff, bins
  # ((b-1)*lag, b*lag] (empty bins dropped by the caller).
  keep <- d <= cutoff * (1 + 1e-9)
  if (!is.null(direction)) {
    az <- (atan2(dx, dy) * 180 / pi) %% 180
    dd <- abs(az - (direction %% 180))
    dd <- pmin(dd, 180 - dd)
    keep <- keep & dd <= tolerance
  }
  ii <- ii[keep]; jj <- jj[keep]; d <- d[keep]
  dif <- y[ii] - y[jj]
  bin <- pmax(1L, ceiling(d / lag - 1e-9))
  rows <- lapply(sort(unique(bin)), function(b) {
    s <- bin == b
    if (!any(s)) return(NULL)
    np <- sum(s)
    gamma <- switch(estimator,
      matheron = mean(0.5 * dif[s]^2),
      cressie = , cressie_hawkins =
        (mean(abs(dif[s])^0.5)^4) / (2 * (0.457 + 0.494 / np)),
      median = stats::median(0.5 * dif[s]^2) /
        stats::qchisq(0.5, df = 1),
      .gs_abort(sprintf("Unknown variogram estimator '%s'.", estimator),
                "agrigeostat_error_variogram"))
    data.frame(np = as.numeric(np), dist = mean(d[s]), gamma = gamma,
               bin = b,
               dir.hor = if (is.null(direction)) 0 else direction,
               dir.ver = 0, stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  if (is.null(out))
    out <- data.frame(np = numeric(), dist = numeric(),
                      gamma = numeric(), bin = integer(),
                      dir.hor = numeric(), dir.ver = numeric())
  out
}

.gs_parse_envelope <- function(x) {
  if (is.null(x)) return(NULL)
  if (isTRUE(x)) x <- list()
  if (!is.list(x))
    .gs_abort(paste0(
      "`envelope` must be TRUE or a list(nsim, level, seed, method) ",
      "with method = 'parametric' (simulate from the fitted model) ",
      "or 'bootstrap_locations' (resample locations)."),
      "agrigeostat_error_variogram")
  unknown <- setdiff(names(x), c("nsim", "level", "seed", "method"))
  if (length(unknown))
    .gs_abort(sprintf("Unknown `envelope` field(s): %s.",
                      paste(unknown, collapse = ", ")),
              "agrigeostat_error_variogram")
  method <- match.arg(x$method %||% "parametric",
                      c("parametric", "bootstrap_locations"))
  nsim <- as.integer(x$nsim %||% 199L)
  if (length(nsim) != 1L || is.na(nsim) || nsim < 39L)
    .gs_abort("`envelope$nsim` must be an integer >= 39 for a usable pointwise envelope.",
              "agrigeostat_error_variogram")
  level <- .gs_check_levels(x$level %||% 0.95, "envelope$level")
  if (length(level) != 1L)
    .gs_abort("`envelope$level` must be one level.",
              "agrigeostat_error_variogram")
  list(nsim = nsim, level = level, seed = x$seed %||% 20261224L,
       method = method)
}

# Calculated pointwise envelope for the empirical variogram, stored
# in diagnostics$envelope (dist/lower/upper plus level, method,
# estimator, nsim, failures and endpoint MCSE) for gs_plot().
# Parametric: Gaussian fields simulated at the stored locations
# under the fitted covariance (anisotropy honoured by coordinate
# transform), empirical estimator recomputed per replicate.
# bootstrap_locations: locations resampled with replacement (pairs
# of a location with itself excluded); this measures estimator
# sampling variability, not model adequacy, and is labelled so.
.gs_variogram_envelope <- function(backend_fit, empirical, spec, env) {
  st <- empirical@settings
  xy <- st$locations_xy; y <- st$response_values
  if (is.null(xy) || is.null(y))
    .gs_abort(paste0(
      "A calculated envelope needs the locations/response stored by ",
      "gs_variogram() (settings$locations_xy); this empirical object ",
      "does not store them (older or hand-built object). Recompute ",
      "the empirical variogram with gs_variogram() and refit."),
      "agrigeostat_error_variogram")
  if (!is.null(st$direction) && length(st$direction))
    .gs_abort(paste0(
      "Calculated envelopes are defined for the isotropic empirical ",
      "variogram; this object is directional. Compute an isotropic ",
      "gs_variogram() for the envelope rather than silently ",
      "pooling directions."), "agrigeostat_error_variogram")
  estimator <- st$estimator %||% "matheron"
  if (estimator == "decluster_weighted")
    .gs_abort(paste0(
      "Calculated envelopes are not defined for the ",
      "declustering-weighted estimator; refusing to substitute an ",
      "unweighted envelope."), "agrigeostat_error_variogram")
  xy <- as.matrix(xy); n <- nrow(xy)
  if (n > 2000L)
    .gs_abort(sprintf(paste0(
      "Envelope simulation uses a dense covariance on %d locations ",
      "(gate: 2000). Subsample explicitly or supply a stored ",
      "envelope to gs_plot()."), n), "agrigeostat_error_memory")
  lag <- st$lag; n_lags <- st$n_lags; cutoff <- st$cutoff
  emp <- as.data.frame(empirical@data)
  n_bins <- max(n_lags, ceiling(cutoff / lag))
  gam <- matrix(NA_real_, nrow = n_bins, ncol = env$nsim)
  dists <- matrix(NA_real_, nrow = n_bins, ncol = env$nsim)
  failures <- character()
  .gs_with_seed(env$seed, {
    if (env$method == "parametric") {
      aniso <- if (.gs_is_s7(spec, VariogramSpec)) spec@anisotropy
               else NULL
      xyt <- .gs_aniso_transform(xy, aniso)
      S <- .gs_model_covariance(backend_fit,
                                as.matrix(stats::dist(xyt)))
      # Nugget: variogramLine covariance at d = 0 includes it on the
      # diagonal through the model; ensure the diagonal is the total
      # sill exactly.
      diag(S) <- sum(backend_fit$psill)
      S <- (S + t(S)) / 2
      ev <- eigen(S, symmetric = TRUE, only.values = TRUE)$values
      if (min(ev) < -1e-7 * max(1, max(ev)))
        .gs_abort("Fitted covariance is materially non-positive-semidefinite on the sampled locations; no envelope is calculated.",
                  "agrigeostat_error_numerical")
      if (min(ev) < 0) S <- S + diag(abs(min(ev)) + 1e-10, n)
      R <- tryCatch(chol(S), error = function(e)
        chol(S + diag(1e-8 * max(diag(S)), n)))
      mu <- mean(y)
      for (b in seq_len(env$nsim)) {
        tryCatch({
          sim <- mu + as.numeric(t(R) %*% stats::rnorm(n))
          g <- .gs_empirical_gamma(xy, sim, lag, n_lags, cutoff,
                                   estimator)
          gam[g$bin, b] <- g$gamma; dists[g$bin, b] <- g$dist
        }, error = function(e)
          failures <<- c(failures, conditionMessage(e)))
      }
    } else {
      for (b in seq_len(env$nsim)) {
        tryCatch({
          ix <- sample.int(n, n, replace = TRUE)
          # Pairs of a resampled location with itself are excluded
          # (index = original location); duplicated locations still
          # contribute cross pairs weighted by multiplicity.
          g <- .gs_empirical_gamma(xy[ix, , drop = FALSE], y[ix],
                                   lag, n_lags, cutoff, estimator,
                                   index = ix)
          gam[g$bin, b] <- g$gamma; dists[g$bin, b] <- g$dist
        }, error = function(e)
          failures <<- c(failures, conditionMessage(e)))
      }
    }
  })
  n_fail <- length(failures)
  if (n_fail > 0.2 * env$nsim)
    .gs_abort(sprintf(paste0(
      "Envelope calculation failed for %d of %d replicates (>20%%); ",
      "no envelope is stored. First failure: %s"),
      n_fail, env$nsim, failures[1]), "agrigeostat_error_numerical")
  a <- (1 - env$level) / 2
  # Align by lag BIN, never by row position. The empirical bins are
  # recomputed with the package's own pair binning on the stored
  # locations/response, so each envelope row carries the dist of
  # its own bin. Previously, when a sparse empirical bin was
  # populated in too few bootstrap replicates, that bin vanished
  # and the remaining quantiles were labelled with the dist of the
  # preceding empirical rows -- a silently shifted ribbon. Now an
  # empirical bin with < 10 populated replicates stays as an NA
  # row at its own dist, with a warning and a named status.
  emp_own <- .gs_empirical_gamma(xy, y, lag, n_lags, cutoff, estimator)
  emp_bins <- emp_own$bin
  emp_dist <- stats::setNames(emp_own$dist, emp_bins)
  rep_bins <- which(rowSums(is.finite(gam)) > 0L)
  all_bins <- sort(unique(c(emp_bins, rep_bins)))
  mcse_of <- function(z, p) {
    if (length(z) < 10L) return(NA_real_)
    if (stats::sd(z) == 0) return(0)  # constant bin: exact quantile
    .gs_quantile_mcse(z, p)
  }
  rows <- lapply(all_bins, function(b) {
    z <- gam[b, ]; ok <- is.finite(z); n_rep <- sum(ok)
    in_emp <- b %in% emp_bins
    sufficient <- n_rep >= 10L
    tibble::tibble(
      bin = as.integer(b),
      dist = if (in_emp) unname(emp_dist[as.character(b)])
             else stats::median(dists[b, ok]),
      lower = if (sufficient)
        stats::quantile(z[ok], a, names = FALSE) else NA_real_,
      median = if (sufficient) stats::median(z[ok]) else NA_real_,
      upper = if (sufficient)
        stats::quantile(z[ok], 1 - a, names = FALSE) else NA_real_,
      mcse_lower = if (sufficient) mcse_of(z[ok], a) else NA_real_,
      mcse_upper = if (sufficient) mcse_of(z[ok], 1 - a) else NA_real_,
      mcse_status = if (!sufficient) "insufficient_replicates"
        else if (stats::sd(z[ok]) == 0) "constant_bin_mcse_zero"
        else "estimated",
      n_rep = n_rep,
      # n_failed (per bin) = replicates without a value in this
      # bin; n_empty_bin separates "bin unpopulated in a completed
      # replicate" from envelope_meta$n_failed, which counts
      # replicates that errored. The two concepts no longer share
      # one ambiguous count.
      n_failed = env$nsim - n_rep,
      n_empty_bin = max(0L, (env$nsim - n_fail) - n_rep),
      n_replicate_failures = n_fail,
      status = if (!in_emp) "replicate_bin_without_empirical_bin"
        else if (!sufficient)
          "insufficient_replicates_bin_empty_or_sparse"
        else if (n_rep < env$nsim) "partial_missing_replicates"
        else "ok",
      level = env$level, method = env$method,
      estimator = estimator, nsim = env$nsim, seed = env$seed)
  })
  out <- do.call(rbind, rows)
  if (is.null(out) || !nrow(out) || !any(is.finite(out$lower)))
    .gs_abort("Envelope calculation produced no usable lag.",
              "agrigeostat_error_numerical")
  bad_bins <- out$bin[out$status ==
    "insufficient_replicates_bin_empty_or_sparse"]
  if (length(bad_bins))
    .gs_warn(sprintf(paste0(
      "Variogram envelope: empirical lag bin(s) %s (dist %s) were ",
      "populated in fewer than 10 of %d replicates; their envelope ",
      "rows are NA at their own dist (status ",
      "'insufficient_replicates_bin_empty_or_sparse'), not dropped ",
      "or shifted onto neighbouring lags."),
      paste(bad_bins, collapse = ", "),
      paste(format(out$dist[out$bin %in% bad_bins], digits = 4),
            collapse = ", "),
      env$nsim), "agrigeostat_warning_variogram")
  extra_bins <- out$bin[out$status ==
    "replicate_bin_without_empirical_bin"]
  if (length(extra_bins))
    .gs_warn(sprintf(paste0(
      "Variogram envelope: replicate lag bin(s) %s have no ",
      "empirical bin; they are stored with status ",
      "'replicate_bin_without_empirical_bin'."),
      paste(extra_bins, collapse = ", ")),
      "agrigeostat_warning_variogram")
  attr(out, "envelope_meta") <- list(
    method = env$method, level = env$level, nsim = env$nsim,
    seed = env$seed, estimator = estimator,
    # n_failed counts replicates that ERRORED (global), not empty
    # bins; per-bin empty counts are in the envelope table.
    n_failed = n_fail, n_failed_replicates = n_fail,
    n_bins_empirical = length(emp_bins),
    n_bins_insufficient = length(bad_bins),
    bins_insufficient = bad_bins,
    n_empty_bin_total = sum(out$n_empty_bin),
    failures = failures,
    interpretation = if (env$method == "parametric")
      paste0("Pointwise parametric simulation envelope under the ",
             "fitted covariance (not simultaneous, not a confidence ",
             "band for the true variogram): empirical points outside ",
             "it at isolated lags are expected by chance.")
    else paste0("Pointwise bootstrap-of-locations envelope: sampling ",
                "variability of the empirical estimator under location ",
                "resampling (spatial dependence ignored, so widths ",
                "are optimistic); not a model-adequacy envelope."))
  out
}
