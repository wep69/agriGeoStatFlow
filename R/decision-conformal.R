# Phase 3B (1.3.0.9001): decision products from simulation /
# posterior replicates and labelled spatial conformal intervals,
# behind the frozen API (new `type` values of gs_uncertainty()).
# No public API is added here.
#
# Source discipline: every product carries `source` and
# `interval_type`. Posterior draws give posterior probabilities
# ("posterior_probability" / "posterior_hdi"); conditional
# simulation / predictive bootstrap replicates give ensemble
# frequencies ("ensemble_frequency" / "ensemble_frequency_quantile").
# The two are computed by the same replicate arithmetic but are
# never relabelled as each other, and a sensitivity (non-predictive)
# bootstrap cannot feed a decision product unless the user declares
# allow_sensitivity_decision = TRUE.
#
# Joint replicates are preserved where the estimand is joint
# (block/field mean, area fraction, total expected loss, ccdf):
# the statistic is computed per replicate across locations, never
# from per-location summaries. Missing replicates are counted;
# a replicate with any missing location gives an NA joint
# statistic for that replicate (counted), never a partial sum.

.gs_decision_source <- function(object) {
  if (.gs_is_s7(object, GeoStatSimulation))
    return(list(kind = "ensemble",
                source = if (isTRUE(object@conditional))
                  "conditional_simulation_ensemble_frequency"
                  else "unconditional_simulation_ensemble_frequency",
                predictive = TRUE))
  if (.gs_is_s7(object, GeoStatBootstrap)) {
    predictive <- !identical(object@metadata$predictive, FALSE)
    return(list(kind = "ensemble",
                source = paste0("bootstrap_", object@scheme,
                                if (predictive)
                                  "_ensemble_frequency"
                                else "_sensitivity_not_predictive"),
                predictive = predictive))
  }
  if (.gs_is_s7(object, GeoStatUncertainty) &&
      identical(object@type, "simulation")) {
    src <- object@source
    posterior <- grepl("posterior", src, ignore.case = TRUE)
    return(list(kind = if (posterior) "posterior" else "ensemble",
                source = src, predictive = TRUE))
  }
  if (.gs_is_s7(object, GeoStatSurface)) {
    prov <- object@provenance
    if (!is.null(prov$draws) || !is.null(prov$marginals) ||
        grepl("posterior", object@type, ignore.case = TRUE))
      return(list(kind = "posterior",
                  source = prov$uncertainty_source %||%
                    paste0("posterior_", prov$engine %||% "surface"),
                  predictive = TRUE))
  }
  NULL
}

# Locations x replicates matrix + coordinates when stored.
.gs_decision_matrix <- function(object) {
  coords <- NULL
  if (.gs_is_s7(object, GeoStatSurface)) {
    prov <- object@provenance
    if (!is.null(prov$draws)) {
      M <- as.matrix(prov$draws)
      d <- object@data
      if (inherits(d, "sf")) coords <- sf::st_coordinates(d)[, 1:2, drop = FALSE]
      else if (is.data.frame(d) && all(c("x", "y") %in% names(d)))
        coords <- as.matrix(d[, c("x", "y")])
      return(list(M = M, coords = coords))
    }
    return(list(M = NULL, coords = NULL))
  }
  if (.gs_is_s7(object, GeoStatUncertainty) &&
      identical(object@type, "simulation"))
    return(list(M = as.matrix(object@data), coords = NULL))
  M <- .gs_sim_matrix(object)
  if (.gs_is_s7(object, GeoStatSimulation) &&
      inherits(object@data, "sf"))
    coords <- sf::st_coordinates(object@data)[, 1:2, drop = FALSE]
  list(M = M, coords = coords)
}

.gs_decision_weights <- function(weights, n) {
  if (is.null(weights))
    return(list(w = rep(1 / n, n),
                status = "equal_weights_declared_default"))
  w <- as.numeric(weights)
  if (length(w) != n || any(!is.finite(w)) || any(w < 0) || sum(w) <= 0)
    .gs_abort("`weights` must be non-negative finite area weights, one per location, with positive sum.",
              "agrigeostat_error_uncertainty")
  list(w = w / sum(w), status = "user_declared_area_weights_normalised")
}

.gs_decision_prepare <- function(object, dots, type) {
  ds <- tryCatch(object@provenance$diagnostics_status,
                 error = function(e) NULL)
  if (!is.null(ds) && grepl("FAILED|failed", ds))
    .gs_warn(sprintf(
      "Bayesian diagnostics FAILED for the source fit (%s): decision/posterior statements below inherit that failure.",
      ds), "agrigeostat_warning_diagnostics")
  src <- .gs_decision_source(object)
  if (is.null(src))
    .gs_abort(sprintf(
      "`type = \"%s\"` needs simulation/bootstrap replicates or a posterior surface (gs_posterior_predict()); this object stores neither. Refusing to invent replicates from a point prediction.",
      type), "agrigeostat_error_uncertainty")
  if (!isTRUE(src$predictive) &&
      !isTRUE(dots$allow_sensitivity_decision))
    .gs_abort(
      "This bootstrap product is a sensitivity distribution of the refitted predictor, NOT a predictive distribution: decision probabilities from it would omit conditional spatial uncertainty. Declare allow_sensitivity_decision = TRUE only if that is the intended, labelled estimand.",
      "agrigeostat_error_uncertainty")
  dm <- .gs_decision_matrix(object)
  if (is.null(dm$M)) {
    # Posterior surface without stored draws (INLA marginals):
    # per-location products come from the marginals; joint
    # products are not identified from marginals alone.
    return(list(src = src, M = NULL, coords = NULL,
                marginals = object@provenance$marginals))
  }
  M <- dm$M
  if (ncol(M) < 2L)
    .gs_abort("Decision products require at least two replicates/draws; a single replicate defines no probability.",
              "agrigeostat_error_uncertainty")
  coords <- dots$coords %||% dm$coords
  if (!is.null(coords)) {
    coords <- as.matrix(coords)
    if (nrow(coords) != nrow(M) || ncol(coords) < 2L ||
        any(!is.finite(coords[, 1:2])))
      .gs_abort("`coords` must be a finite x/y matrix with one row per location.",
                "agrigeostat_error_uncertainty")
    coords <- coords[, 1:2, drop = FALSE]
  }
  n_missing_cells <- sum(!is.finite(M))
  if (n_missing_cells > 0L)
    .gs_warn(sprintf(
      "%d of %d replicate values are missing/non-finite; they are counted per location (n_missing_rep) and joint statistics are NA for replicates with any missing location, never partial sums.",
      n_missing_cells, length(M)), "agrigeostat_warning_uncertainty")
  if (ncol(M) < 40L)
    .gs_warn(sprintf(
      "Small ensemble: %d replicates/draws (< 40). Exceedance probabilities, ccdf tails and zone stability are coarse at this size (MCSE is reported per quantity); increase nsim/draws for decision use.",
      ncol(M)), "agrigeostat_warning_uncertainty")
  list(src = src, M = M, coords = coords, marginals = NULL)
}

.gs_prob_label <- function(src) {
  if (identical(src$kind, "posterior")) "posterior_probability"
  else "ensemble_frequency"
}

.gs_interval_label <- function(src) {
  if (identical(src$kind, "posterior")) "posterior_hdi"
  else "ensemble_frequency_quantile"
}

# Summary of a per-replicate joint statistic (block mean, area
# fraction, total loss): centre, interval of the declared kind,
# MCSE, counts. Posterior: HDI. Ensemble: central quantile.
.gs_joint_summary <- function(values, level, src) {
  z <- values[is.finite(values)]
  n <- length(z)
  a <- (1 - level) / 2
  bounds <- if (identical(src$kind, "posterior"))
    .gs_hdi_draws(z, level)
  else if (n >= 2L)
    as.numeric(stats::quantile(z, c(a, 1 - a), names = FALSE))
  else c(NA_real_, NA_real_)
  list(mean = if (n) mean(z) else NA_real_,
       sd = if (n >= 2L) stats::sd(z) else NA_real_,
       median = if (n) stats::median(z) else NA_real_,
       lower = bounds[1], upper = bounds[2], level = level,
       interval_type = .gs_interval_label(src),
       mcse_mean = .gs_mcse_mean_draws(z),
       n_rep = as.integer(n),
       n_missing_rep = as.integer(length(values) - n),
       source = src$source)
}

# ---- Exceedance -------------------------------------------------------

.gs_decision_exceedance <- function(object, level, dots) {
  threshold <- dots$threshold
  if (is.null(threshold))
    .gs_abort("`type = \"exceedance\"` requires `threshold =` in response units (the agronomic critical level). No default threshold is invented.",
              "agrigeostat_error_uncertainty")
  direction <- dots$direction %||% "gt"
  if (!direction %in% c("gt", "le"))
    .gs_abort("`direction` must be \"gt\" (P(value > threshold)) or \"le\" (P(value <= threshold)).",
              "agrigeostat_error_uncertainty")
  prep <- .gs_decision_prepare(object, dots, "exceedance")
  src <- prep$src
  if (is.null(prep$M)) {
    # INLA marginals: exact marginal exceedance, no MCSE.
    summ <- .gs_inla_marginal_summary(
      prep$marginals, level = level, probs = 0.5,
      threshold = threshold, delta = dots$delta, rope = dots$rope)
    prob <- if (direction == "gt") summ$prob_gt_threshold
            else summ$prob_le_threshold
    dat <- tibble::tibble(
      location = seq_len(nrow(summ)), threshold = threshold,
      direction = direction, probability = prob,
      prob_gt_threshold = summ$prob_gt_threshold,
      prob_le_threshold = summ$prob_le_threshold,
      pd = summ$pd, rope_pct = summ$rope_pct,
      rope_proportion = summ$rope_pct,
      mcse_probability = NA_real_,
      mean = summ$posterior_mean, sd = summ$posterior_sd,
      n_rep = NA_integer_, n_missing_rep = NA_integer_,
      probability_type = "posterior_probability",
      source = src$source,
      status = "inla_marginal_exact_no_mcse")
    return(GeoStatUncertainty(
      data = dat, source = src$source, type = "exceedance",
      level = NA_real_,
      metadata = list(threshold = threshold, direction = direction,
                      probability_type = "posterior_probability",
                      joint = FALSE,
                      interpretation = "Per-location posterior exceedance from INLA marginals (latent/response-mean scale as stored); locations are marginal, not joint.")))
  }
  M <- prep$M
  rows <- lapply(seq_len(nrow(M)), function(i) {
    z <- M[i, ]; zf <- z[is.finite(z)]
    ind <- if (direction == "gt") zf > threshold else zf <= threshold
    data.frame(
      location = i, threshold = threshold, direction = direction,
      probability = if (length(zf)) mean(ind) else NA_real_,
      prob_gt_threshold = if (length(zf)) mean(zf > threshold) else NA_real_,
      prob_le_threshold = if (length(zf)) mean(zf <= threshold) else NA_real_,
      mcse_probability = .gs_mcse_prob_draws(ind),
      mean = if (length(zf)) mean(zf) else NA_real_,
      sd = if (length(zf) >= 2L) stats::sd(zf) else NA_real_,
      n_rep = as.integer(length(zf)),
      n_missing_rep = as.integer(length(z) - length(zf)),
      stringsAsFactors = FALSE)
  })
  dat <- do.call(rbind, rows)
  if (!is.null(prep$coords)) {
    dat$x <- prep$coords[, 1]; dat$y <- prep$coords[, 2]
  }
  dat$probability_type <- .gs_prob_label(src)
  dat$source <- src$source
  dat$status <- ifelse(dat$n_rep >= 2L, "ok",
                       "insufficient_replicates_probability_na_or_degenerate")
  dat$probability[dat$n_rep < 2L] <- NA_real_
  GeoStatUncertainty(
    data = tibble::as_tibble(dat), source = src$source,
    type = "exceedance", level = NA_real_,
    metadata = list(
      threshold = threshold, direction = direction,
      probability_type = .gs_prob_label(src), joint = FALSE,
      n_missing_replicates = sum(!is.finite(M)),
      interpretation = sprintf(
        "Per-location %s that the value is %s the declared threshold %s. Locations are marginal statements; the joint area/block statement is type = \"ccdf\". MCSE uses the effective sample size of the indicator sequence.",
        gsub("_", " ", .gs_prob_label(src)),
        if (direction == "gt") "above" else "at or below",
        format(threshold))))
}

# ---- ccdf of block/field mean and area fraction -----------------------

.gs_decision_ccdf <- function(object, level, dots) {
  prep <- .gs_decision_prepare(object, dots, "ccdf")
  src <- prep$src
  if (is.null(prep$M))
    .gs_abort("`type = \"ccdf\"` is a joint (block/field) statement and needs joint replicates/draws; INLA marginals alone do not identify the block-mean distribution. Use a draws-based engine or conditional simulation.",
              "agrigeostat_error_uncertainty")
  M <- prep$M
  w <- .gs_decision_weights(dots$weights, nrow(M))
  threshold <- dots$threshold
  direction <- dots$direction %||% "gt"
  if (!direction %in% c("gt", "le"))
    .gs_abort("`direction` must be \"gt\" or \"le\".",
              "agrigeostat_error_uncertainty")
  # Joint per-replicate statistics; any missing location makes the
  # replicate NA (counted), never a partial weighted mean.
  complete <- colSums(is.finite(M)) == nrow(M)
  block_mean <- rep(NA_real_, ncol(M))
  if (any(complete))
    block_mean[complete] <- as.numeric(
      crossprod(w$w, M[, complete, drop = FALSE]))
  area_fraction <- NULL
  if (!is.null(threshold)) {
    if (length(threshold) != 1L || !is.finite(threshold))
      .gs_abort("`threshold` must be a single finite number.",
                "agrigeostat_error_uncertainty")
    ind <- if (direction == "gt") M > threshold else M <= threshold
    area_fraction <- rep(NA_real_, ncol(M))
    if (any(complete))
      area_fraction[complete] <- as.numeric(
        crossprod(w$w, ind[, complete, drop = FALSE] * 1))
  }
  thresholds <- dots$thresholds
  grid_status <- "user_declared_threshold_grid"
  if (is.null(thresholds)) {
    z <- block_mean[is.finite(block_mean)]
    if (length(z) < 2L)
      .gs_abort("Fewer than two complete replicates: the block-mean ccdf is not identified.",
                "agrigeostat_error_uncertainty")
    thresholds <- as.numeric(stats::quantile(
      z, seq(0.02, 0.98, length.out = 25), names = FALSE))
    thresholds <- unique(thresholds)
    grid_status <- "data_derived_quantile_grid_of_block_means_declared"
  }
  thresholds <- sort(as.numeric(thresholds))
  if (!length(thresholds) || any(!is.finite(thresholds)))
    .gs_abort("`thresholds` must be a finite numeric grid in response units.",
              "agrigeostat_error_uncertainty")
  z <- block_mean[is.finite(block_mean)]
  dat <- do.call(rbind, lapply(thresholds, function(t) {
    ind <- z > t
    data.frame(
      threshold = t,
      prob_block_mean_gt = mean(ind),
      prob_block_mean_le = mean(!ind),
      mcse_prob_block_mean_gt = .gs_mcse_prob_draws(ind),
      n_rep = as.integer(length(z)),
      n_missing_rep = as.integer(length(block_mean) - length(z)),
      stringsAsFactors = FALSE)
  }))
  dat$probability_type <- .gs_prob_label(src)
  dat$source <- src$source
  dat$grid_status <- grid_status
  GeoStatUncertainty(
    data = tibble::as_tibble(dat), source = src$source,
    type = "ccdf", level = level,
    metadata = list(
      probability_type = .gs_prob_label(src), joint = TRUE,
      weights_status = w$status,
      block_mean_summary = .gs_joint_summary(block_mean, level, src),
      area_fraction_summary = if (!is.null(area_fraction))
        c(.gs_joint_summary(area_fraction, level, src),
          list(threshold = threshold, direction = direction,
               expected_area_fraction = mean(
                 area_fraction[is.finite(area_fraction)])))
        else NULL,
      area_fraction_status = if (is.null(threshold))
        "not_computed_no_threshold_declared" else "ok",
      n_missing_replicates = sum(!is.finite(M)),
      interpretation = sprintf(
        "Complementary CDF of the joint block/field mean: P(block mean > t) per threshold t, from per-replicate weighted means (weights: %s). This is a %s statement about the whole block, not the average of per-location probabilities.",
        w$status, gsub("_", " ", .gs_prob_label(src)))))
}

# ---- Expected loss -----------------------------------------------------

.gs_decision_expected_loss <- function(object, level, dots) {
  threshold <- dots$threshold
  if (is.null(threshold) || length(threshold) != 1L ||
      !is.finite(threshold))
    .gs_abort("`type = \"expected_loss\"` requires a single finite `threshold =` in response units.",
              "agrigeostat_error_uncertainty")
  direction <- dots$direction %||% "le"
  if (!direction %in% c("le", "gt"))
    .gs_abort("`direction` must be \"le\" (loss from deficit below threshold: max(threshold - value, 0)) or \"gt\" (loss from excess above threshold: max(value - threshold, 0)).",
              "agrigeostat_error_uncertainty")
  unit_cost <- dots$unit_cost %||% 1
  if (length(unit_cost) != 1L || !is.finite(unit_cost) || unit_cost < 0)
    .gs_abort("`unit_cost` must be a single non-negative number (loss units per response unit).",
              "agrigeostat_error_uncertainty")
  prep <- .gs_decision_prepare(object, dots, "expected_loss")
  src <- prep$src
  if (is.null(prep$M))
    .gs_abort("`type = \"expected_loss\"` needs replicates/draws (the loss is a nonlinear function of the value); INLA marginals alone are not integrated here. Use a draws-based engine or conditional simulation.",
              "agrigeostat_error_uncertainty")
  M <- prep$M
  loss <- if (direction == "le") pmax(threshold - M, 0)
          else pmax(M - threshold, 0)
  loss <- loss * unit_cost
  loss[!is.finite(M)] <- NA_real_
  w <- .gs_decision_weights(dots$weights, nrow(M))
  rows <- lapply(seq_len(nrow(M)), function(i) {
    z <- loss[i, ]; zf <- z[is.finite(z)]
    data.frame(
      location = i, threshold = threshold, direction = direction,
      expected_loss = if (length(zf)) mean(zf) else NA_real_,
      mcse_expected_loss = .gs_mcse_mean_draws(zf),
      prob_loss_positive = if (length(zf)) mean(zf > 0) else NA_real_,
      mcse_prob_loss_positive = .gs_mcse_prob_draws(zf > 0),
      loss_q95 = if (length(zf) >= 2L)
        as.numeric(stats::quantile(zf, 0.95, names = FALSE)) else NA_real_,
      n_rep = as.integer(length(zf)),
      n_missing_rep = as.integer(length(z) - length(zf)),
      stringsAsFactors = FALSE)
  })
  dat <- do.call(rbind, rows)
  if (!is.null(prep$coords)) {
    dat$x <- prep$coords[, 1]; dat$y <- prep$coords[, 2]
  }
  dat$probability_type <- .gs_prob_label(src)
  dat$source <- src$source
  dat$status <- ifelse(dat$n_rep >= 2L, "ok",
                       "insufficient_replicates")
  complete <- colSums(is.finite(loss)) == nrow(loss)
  total_loss <- rep(NA_real_, ncol(loss))
  if (any(complete))
    total_loss[complete] <- as.numeric(
      crossprod(w$w, loss[, complete, drop = FALSE]))
  GeoStatUncertainty(
    data = tibble::as_tibble(dat), source = src$source,
    type = "expected_loss", level = NA_real_,
    metadata = list(
      threshold = threshold, direction = direction,
      unit_cost = unit_cost,
      probability_type = .gs_prob_label(src), joint = TRUE,
      weights_status = w$status,
      weighted_mean_loss_summary = .gs_joint_summary(
        total_loss, level, src),
      n_missing_replicates = sum(!is.finite(M)),
      interpretation = sprintf(
        "Expected %s loss per location and for the weighted field mean, at unit cost %s per response unit. Loss is zero on the safe side of the threshold; the field summary is the per-replicate weighted mean loss (joint), not an average of per-location intervals.",
        if (direction == "le") "deficit" else "excess",
        format(unit_cost))))
}

# ---- Management zones with assignment uncertainty ----------------------

.gs_decision_zones <- function(object, level, dots) {
  n_zones <- dots$n_zones
  if (is.null(n_zones) || length(n_zones) != 1L ||
      !is.finite(n_zones) || n_zones != round(n_zones) ||
      n_zones < 2L || n_zones > 10L)
    .gs_abort("`type = \"management_zones\"` requires `n_zones =` as a whole number in [2, 10], declared by the user; the number of zones is an agronomic decision, not chosen silently.",
              "agrigeostat_error_uncertainty")
  n_zones <- as.integer(n_zones)
  threshold <- dots$threshold
  if (!is.null(threshold) &&
      (length(threshold) != 1L || !is.finite(threshold)))
    .gs_abort("`threshold` must be a single finite number.",
              "agrigeostat_error_uncertainty")
  seed <- dots$seed
  n_boot <- as.integer(dots$n_boot %||% 200L)
  if (!is.finite(n_boot) || n_boot < 10L)
    .gs_abort("`n_boot` (replicate-resampling for zone stability) must be at least 10.",
              "agrigeostat_error_uncertainty")
  prep <- .gs_decision_prepare(object, dots, "management_zones")
  src <- prep$src
  if (is.null(prep$M))
    .gs_abort("`type = \"management_zones\"` needs replicates/draws to quantify assignment uncertainty; INLA marginals alone do not identify zone stability.",
              "agrigeostat_error_uncertainty")
  M <- prep$M
  if (n_zones >= nrow(M))
    .gs_abort("`n_zones` must be smaller than the number of locations.",
              "agrigeostat_error_uncertainty")
  features <- function(Msub) {
    mu <- rowMeans(Msub, na.rm = TRUE)
    second <- if (!is.null(threshold))
      rowMeans(Msub > threshold, na.rm = TRUE)
    else apply(Msub, 1, function(z) stats::sd(z[is.finite(z)]))
    cbind(mean = mu, second = second)
  }
  F0 <- features(M)
  if (any(!is.finite(F0)))
    .gs_abort(sprintf(
      "%d location(s) have no finite replicates and cannot be zoned; they are not assigned silently. Remove them or supply complete replicates.",
      sum(!is.finite(F0[, 1]))), "agrigeostat_error_uncertainty")
  centre <- colMeans(F0)
  scale <- apply(F0, 2, stats::sd)
  scale[!is.finite(scale) | scale <= 0] <- 1
  Z <- sweep(sweep(F0, 2, centre, "-"), 2, scale, "/")
  if (length(unique(round(Z[, 1], 12))) < n_zones)
    .gs_abort("Location means do not support the declared number of distinct zones (too few distinct values).",
              "agrigeostat_error_uncertainty")
  km <- .gs_with_seed(seed, stats::kmeans(
    Z, centers = n_zones, nstart = 25L, iter.max = 100L))
  # Order zones by their mean value (low to high) so labels are
  # agronomically readable and stable across seeds.
  zone_mean <- tapply(F0[, 1], km$cluster, mean)
  ord <- order(zone_mean)
  relabel <- integer(n_zones); relabel[ord] <- seq_len(n_zones)
  zone <- relabel[km$cluster]
  centroids <- km$centers[ord, , drop = FALSE]
  # Assignment stability: resample replicate columns, recompute
  # features on the fixed standardisation, assign to the nearest
  # original centroid. Stability is a frequency over resamples of
  # the replicate set, labelled as such.
  stability <- .gs_with_seed(
    if (is.null(seed)) NULL else as.integer(seed) + 1L, {
      hits <- integer(nrow(M))
      for (b in seq_len(n_boot)) {
        idx <- sample.int(ncol(M), ncol(M), replace = TRUE)
        Fb <- features(M[, idx, drop = FALSE])
        Zb <- sweep(sweep(Fb, 2, centre, "-"), 2, scale, "/")
        d2 <- vapply(seq_len(n_zones), function(k)
          rowSums(sweep(Zb, 2, centroids[k, ], "-")^2), numeric(nrow(M)))
        assigned <- max.col(-d2, ties.method = "first")
        hits <- hits + as.integer(assigned == zone)
      }
      hits / n_boot
    })
  w <- .gs_decision_weights(dots$weights, nrow(M))
  prob_gt <- if (!is.null(threshold))
    rowMeans(M > threshold, na.rm = TRUE) else rep(NA_real_, nrow(M))
  dat <- data.frame(
    location = seq_len(nrow(M)), zone = as.integer(zone),
    zone_label = paste0("zone_", zone),
    mean = F0[, 1],
    sd = apply(M, 1, function(z) stats::sd(z[is.finite(z)])),
    prob_gt_threshold = prob_gt,
    assignment_stability = stability,
    mcse_stability = sqrt(stability * (1 - stability) / n_boot),
    n_rep = as.integer(rowSums(is.finite(M))),
    n_missing_rep = as.integer(rowSums(!is.finite(M))),
    stringsAsFactors = FALSE)
  if (!is.null(prep$coords)) {
    dat$x <- prep$coords[, 1]; dat$y <- prep$coords[, 2]
  }
  dat$probability_type <- .gs_prob_label(src)
  dat$source <- src$source
  dat$status <- ifelse(dat$assignment_stability < 0.5,
                       "unstable_assignment_majority_of_resamples_elsewhere",
                       "ok")
  zone_summary <- do.call(rbind, lapply(seq_len(n_zones), function(k) {
    sel <- zone == k
    data.frame(
      zone = k, zone_label = paste0("zone_", k),
      n_locations = sum(sel),
      weight_fraction = sum(w$w[sel]),
      mean_value = mean(F0[sel, 1]),
      mean_prob_gt_threshold = if (!is.null(threshold))
        mean(prob_gt[sel]) else NA_real_,
      mean_assignment_stability = mean(stability[sel]),
      n_unstable = sum(stability[sel] < 0.5),
      stringsAsFactors = FALSE)
  }))
  GeoStatUncertainty(
    data = tibble::as_tibble(dat), source = src$source,
    type = "management_zones", level = NA_real_,
    metadata = list(
      n_zones = n_zones, threshold = threshold,
      probability_type = .gs_prob_label(src),
      feature_space = if (!is.null(threshold))
        "standardised (replicate mean, P(value > threshold))"
        else "standardised (replicate mean, replicate SD)",
      zone_summary = zone_summary,
      weights_status = w$status,
      stability_method = sprintf(
        "bootstrap over replicate columns (n_boot = %d), nearest original centroid on fixed standardisation; stability is a resampling frequency, not a posterior probability of zone membership",
        n_boot),
      spatial_coherence = "not_enforced: zones cluster feature values, not geography; check fragmentation on the map before prescribing",
      n_missing_replicates = sum(!is.finite(M)),
      interpretation = "Management zones ordered by mean value (zone_1 lowest). Assignment stability below 0.5 means most replicate resamples put the location in another zone: treat those locations as transition/uncertain, not as firm prescription units."))
}

# ---- Posterior HDI product ---------------------------------------------

.gs_decision_posterior_hdi <- function(object, level, dots) {
  src <- .gs_decision_source(object)
  if (is.null(src) || !identical(src$kind, "posterior"))
    .gs_abort("`type = \"posterior_hdi\"` is defined only for posterior draws/marginals (gs_posterior_predict() surface or a Bayesian fit with newdata). Ensemble simulation/bootstrap replicates give ensemble frequencies, not posterior HDIs; use type = \"interval\" for those. Refusing to relabel a frequency interval as posterior.",
              "agrigeostat_error_uncertainty")
  prep <- .gs_decision_prepare(object, dots, "posterior_hdi")
  summ <- if (is.null(prep$M))
    .gs_inla_marginal_summary(prep$marginals, level = level,
                              probs = dots$probs %||% c(.025, .5, .975),
                              threshold = dots$threshold,
                              delta = dots$delta, rope = dots$rope)
  else
    .gs_posterior_summary(prep$M, level = level,
                          probs = dots$probs %||% c(.025, .5, .975),
                          threshold = dots$threshold,
                          delta = dots$delta, rope = dots$rope,
                          source = src$source)
  dat <- data.frame(location = seq_len(nrow(summ)), summ,
                    stringsAsFactors = FALSE, check.names = FALSE)
  if (!is.null(prep$coords)) {
    dat$x <- prep$coords[, 1]; dat$y <- prep$coords[, 2]
  }
  GeoStatUncertainty(
    data = tibble::as_tibble(dat), source = src$source,
    type = "posterior_hdi", level = level,
    metadata = list(
      interval_type = "posterior_hdi",
      threshold = dots$threshold, delta = dots$delta,
      rope = .gs_rope_resolve(dots$threshold, dots$delta, dots$rope),
      interpretation = "Highest density intervals of the posterior (shortest interval with the declared posterior mass), with probability of direction (pd) and ROPE mass against the declared threshold/delta where supplied. These are posterior statements, not ensemble frequencies and not confidence intervals."))
}

# ---- Labelled conformal -------------------------------------------------
#
# Split conformal with the finite-sample quantile correction is
# exact only under exchangeability of calibration and future
# scores. Spatial data violate plain exchangeability through
# dependence and non-stationarity, so the hypothesis and the
# estimand must be declared by name, the guarantee is stated as
# marginal (never conditional on location), and CV-residual /
# locally-weighted variants are labelled approximate with no
# finite-sample guarantee. There is no generic "conformal
# interval" without those declarations.

.gs_conformal <- function(object, level, dots) {
  exchangeability <- dots$exchangeability
  allowed_exch <- c("iid_exchangeable_declared",
                    "block_exchangeable_declared",
                    "locally_exchangeable_declared")
  if (is.null(exchangeability) ||
      !exchangeability %in% allowed_exch)
    .gs_abort(sprintf(
      "`type = \"conformal\"` requires the exchangeability hypothesis to be named: exchangeability = one of %s. Spatial dependence/non-stationarity violate plain exchangeability; an unnamed conformal interval would hide that assumption.",
      paste(sprintf("\"%s\"", allowed_exch), collapse = ", ")),
      "agrigeostat_error_uncertainty")
  estimand <- dots$estimand
  allowed_est <- c("marginal_new_location_same_design",
                   "marginal_new_block")
  if (is.null(estimand) || !estimand %in% allowed_est)
    .gs_abort(sprintf(
      "`type = \"conformal\"` requires the estimand to be declared: estimand = one of %s. Conformal coverage here is marginal over the declared population of new locations/blocks; conditional (per-location) coverage is not guaranteed and cannot be declared.",
      paste(sprintf("\"%s\"", allowed_est), collapse = ", ")),
      "agrigeostat_error_uncertainty")
  method <- dots$method %||% NULL
  prediction <- dots$prediction
  if (is.null(prediction) || !is.numeric(prediction) ||
      !length(prediction))
    .gs_abort("`type = \"conformal\"` requires `prediction =` (numeric point predictions at the new locations). Intervals are centred on the declared predictions, never invented.",
              "agrigeostat_error_uncertainty")
  prediction <- as.numeric(prediction)
  prediction_se <- dots$prediction_se
  normalized <- isTRUE(dots$normalized)
  if (normalized) {
    if (is.null(prediction_se) ||
        length(prediction_se) != length(prediction) ||
        any(!is.finite(prediction_se)) || any(prediction_se <= 0))
      .gs_abort("Normalised conformal scores require positive finite `prediction_se =` for every new location.",
                "agrigeostat_error_uncertainty")
  } else if (!is.null(prediction_se)) {
    .gs_abort("`prediction_se` was supplied but `normalized` is not TRUE; refusing to ignore it silently. Declare normalized = TRUE for locally-adaptive scores.",
              "agrigeostat_error_uncertainty")
  }
  # Calibration scores: explicit calibration set, or CV residuals.
  cal <- dots$calibration
  cal_coords <- dots$calibration_coords
  guarantee <- NULL
  if (!is.null(cal)) {
    if (is.null(method)) method <- "split"
    if (!identical(method, "split"))
      .gs_abort("With an explicit `calibration =` set the method is \"split\"; CV-residual and locally-weighted variants declare their own inputs.",
                "agrigeostat_error_uncertainty")
    if (!identical(dots$calibration_source,
                   "independent_calibration_set_declared"))
      .gs_abort("Split conformal requires calibration_source = \"independent_calibration_set_declared\": the calibration data must not have been used to fit the predictor, or the finite-sample guarantee does not hold. If scores come from cross-validation, use a GeoStatCV object with method = \"cv_residual\" (labelled approximate).",
                "agrigeostat_error_uncertainty")
    if (!is.list(cal) || is.null(cal$observed) ||
        is.null(cal$predicted) ||
        length(cal$observed) != length(cal$predicted))
      .gs_abort("`calibration` must be list(observed = , predicted = [, se = , coords = ]) with equal lengths.",
                "agrigeostat_error_uncertainty")
    obs <- as.numeric(cal$observed); pred <- as.numeric(cal$predicted)
    cal_se <- cal$se
    if (is.null(cal_coords)) cal_coords <- cal$coords
    guarantee <- "finite_sample_marginal_under_declared_exchangeability"
  } else if (.gs_is_s7(object, GeoStatCV)) {
    if (is.null(method)) method <- "cv_residual"
    if (!method %in% c("cv_residual", "locally_weighted"))
      .gs_abort("For a GeoStatCV object, method must be \"cv_residual\" or \"locally_weighted\".",
                "agrigeostat_error_uncertainty")
    p <- as.data.frame(object@predictions)
    if (!all(c("observed", "predicted") %in% names(p)))
      .gs_abort("GeoStatCV object stores no observed/predicted columns for conformal scores.",
                "agrigeostat_error_uncertainty")
    obs <- as.numeric(p$observed); pred <- as.numeric(p$predicted)
    cal_se <- if ("se" %in% names(p)) as.numeric(p$se) else NULL
    if (is.null(cal_coords) && all(c("x", "y") %in% names(p)))
      cal_coords <- as.matrix(p[, c("x", "y")])
    guarantee <- "approximate_no_finite_sample_guarantee_cv_residuals"
    cv_scheme <- object@metadata$scheme %||% "unknown"
    if (identical(exchangeability, "block_exchangeable_declared") &&
        cv_scheme %in% c("loo", "random", "unknown"))
      .gs_abort(sprintf(
        "block_exchangeable_declared / marginal_new_block cannot be claimed from CV scheme \"%s\": residuals are not block-held-out. Use spatial/block CV folds, or declare iid_exchangeable_declared with marginal_new_location_same_design.",
        cv_scheme), "agrigeostat_error_uncertainty")
    if (identical(estimand, "marginal_new_block") &&
        !identical(exchangeability, "block_exchangeable_declared"))
      .gs_abort("estimand = \"marginal_new_block\" requires exchangeability = \"block_exchangeable_declared\" with block-held-out calibration scores.",
                "agrigeostat_error_uncertainty")
    if (identical(exchangeability, "locally_exchangeable_declared") &&
        !identical(method, "locally_weighted"))
      .gs_abort("locally_exchangeable_declared requires method = \"locally_weighted\" with a declared bandwidth; a plain CV-residual quantile does not compute local weights.",
                "agrigeostat_error_uncertainty")
  } else {
    .gs_abort("`type = \"conformal\"` needs either a GeoStatCV object (held-out residuals) or an explicit independent `calibration =` set. Refusing to calibrate on in-sample residuals.",
              "agrigeostat_error_uncertainty")
  }
  if (!method %in% c("split", "cv_residual", "locally_weighted"))
    .gs_abort("`method` must be \"split\", \"cv_residual\" or \"locally_weighted\".",
              "agrigeostat_error_uncertainty")
  if (identical(method, "locally_weighted") &&
      !identical(exchangeability, "locally_exchangeable_declared"))
    .gs_abort("Locally-weighted conformal requires exchangeability = \"locally_exchangeable_declared\" (scores exchangeable within the declared bandwidth neighbourhood).",
              "agrigeostat_error_uncertainty")
  scores <- abs(obs - pred)
  if (normalized) {
    if (is.null(cal_se) || length(cal_se) != length(obs) ||
        any(is.finite(cal_se) & cal_se <= 0))
      .gs_abort("Normalised conformal scores require positive calibration SEs (calibration$se or stored CV se).",
                "agrigeostat_error_uncertainty")
    scores <- scores / as.numeric(cal_se)
  }
  usable <- is.finite(scores)
  n_cal <- sum(usable); n_missing_cal <- sum(!usable)
  if (n_missing_cal > 0L)
    .gs_warn(sprintf(
      "%d of %d calibration scores are missing/non-finite; they are counted (n_missing_calibration) and excluded. Exclusion can break exchangeability if missingness is informative.",
      n_missing_cal, length(scores)), "agrigeostat_warning_uncertainty")
  if (n_cal < 10L)
    .gs_abort(sprintf(
      "Only %d usable calibration scores: a conformal quantile at level %s is not identified. Supply a larger calibration set.",
      n_cal, format(level)), "agrigeostat_error_uncertainty")
  if (n_cal < 40L)
    .gs_warn(sprintf(
      "Small calibration set (n = %d): the conformal quantile is coarse and interval width is highly variable; marginal coverage is still the declared estimand, conditional coverage is not.",
      n_cal), "agrigeostat_warning_uncertainty")
  s <- sort(scores[usable])
  # Finite-sample corrected quantile index.
  k <- ceiling((n_cal + 1) * level)
  q_status <- "ok"
  if (k > n_cal) {
    q <- Inf
    q_status <- "quantile_beyond_calibration_range_interval_unbounded"
    .gs_warn(sprintf(
      "Level %s with n_calibration = %d needs the %d-th order statistic, beyond the calibration set: the honest conformal interval is unbounded (width Inf). Increase the calibration set or lower the level.",
      format(level), n_cal, k), "agrigeostat_warning_uncertainty")
  } else {
    q <- s[max(k, 1L)]
  }
  half_width <- rep(q, length(prediction))
  if (identical(method, "locally_weighted")) {
    bandwidth <- dots$bandwidth
    pred_coords <- dots$prediction_coords
    if (is.null(bandwidth) || length(bandwidth) != 1L ||
        !is.finite(bandwidth) || bandwidth <= 0)
      .gs_abort("Locally-weighted conformal requires a positive declared `bandwidth =` in coordinate units.",
                "agrigeostat_error_uncertainty")
    if (is.null(cal_coords) || is.null(pred_coords))
      .gs_abort("Locally-weighted conformal requires `calibration_coords =` (or stored CV coordinates) and `prediction_coords =`.",
                "agrigeostat_error_uncertainty")
    cal_coords <- as.matrix(cal_coords)[usable, 1:2, drop = FALSE]
    pred_coords <- as.matrix(pred_coords)
    if (nrow(pred_coords) != length(prediction) ||
        nrow(cal_coords) != n_cal ||
        any(!is.finite(cal_coords)) || any(!is.finite(pred_coords)))
      .gs_abort("Calibration/prediction coordinates must be finite with one row per calibration score / prediction.",
                "agrigeostat_error_uncertainty")
    half_width <- vapply(seq_len(nrow(pred_coords)), function(i) {
      d <- sqrt((cal_coords[, 1] - pred_coords[i, 1])^2 +
                (cal_coords[, 2] - pred_coords[i, 2])^2)
      w <- exp(-0.5 * (d / bandwidth)^2)
      o <- order(s)
      cw <- cumsum(w[o]) / sum(w)
      # Weighted quantile with the same (n+1) inflation, declared
      # approximate: local weighting has no exact finite-sample
      # guarantee under dependence.
      target <- min(level * (n_cal + 1) / n_cal, 1)
      s[o][which(cw >= target)[1]]
    }, numeric(1))
    guarantee <- "approximate_no_finite_sample_guarantee_local_weighting"
    q_status <- paste0(q_status, ";locally_weighted_quantile")
  }
  scale <- if (normalized) as.numeric(prediction_se) else 1
  lower <- prediction - half_width * scale
  upper <- prediction + half_width * scale
  dat <- tibble::tibble(
    location = seq_along(prediction), prediction = prediction,
    lower = lower, upper = upper, width = upper - lower,
    level = level, method = method,
    interval_type = "conformal_marginal",
    source = paste0("conformal_", method),
    guarantee = guarantee,
    exchangeability = exchangeability, estimand = estimand,
    score_quantile = if (identical(method, "locally_weighted"))
      half_width else q,
    n_calibration = as.integer(n_cal),
    n_missing_calibration = as.integer(n_missing_cal),
    status = q_status)
  GeoStatUncertainty(
    data = dat, source = paste0("conformal_", method),
    type = "conformal", level = level,
    metadata = list(
      method = method, guarantee = guarantee,
      exchangeability = exchangeability, estimand = estimand,
      normalized = normalized,
      n_calibration = as.integer(n_cal),
      n_missing_calibration = as.integer(n_missing_cal),
      score_quantile = q,
      caveats = c(
        "Coverage is marginal over the declared estimand population, not conditional on location, covariate value or sub-region.",
        "Spatial dependence and non-stationarity violate plain exchangeability: under a new area, a shifted mean, or a different sampling design, realised coverage can differ materially from the nominal level (measured in the Phase 3B known-truth simulations).",
        if (identical(method, "split"))
          "Split conformal: finite-sample marginal guarantee holds only if calibration and future scores are exchangeable and the calibration set was not used for fitting."
        else
          "This variant is approximate: no finite-sample coverage guarantee is claimed.",
        "Conformal intervals are not posterior intervals and carry no probability statement about the parameter or the field beyond the declared marginal coverage."),
      interpretation = sprintf(
        "Labelled conformal interval (%s): marginal %s coverage for %s under %s. Guarantee: %s.",
        method, format(level), estimand, exchangeability, guarantee)))
}
