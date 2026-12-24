# Communication layer (Phase 2): figures, tables and reports are views
# over stored authoritative objects. They never refit a model, never
# choose a plotted variable by column order, never drop NA silently,
# and always label the uncertainty source and level they draw.
# New behaviour enters only through existing verbs (gs_plot/gs_table/
# gs_report) and new values of `type`/`component`/`...` (API freeze).

.gs_comm_dots <- function(dots, allowed, fn) {
  unknown <- setdiff(names(dots), allowed)
  if (length(unknown))
    .gs_abort(sprintf("Unknown %s argument(s): %s. Allowed via `...`: %s.",
                      fn, paste(unknown, collapse = ", "),
                      paste(allowed, collapse = ", ")),
              "agrigeostat_error_output")
  dots
}

.gs_comm_level <- function(level, default = 0.95) {
  level <- level %||% default
  if (length(level) != 1L || !is.numeric(level) || !is.finite(level) ||
      level <= 0 || level >= 1)
    .gs_abort("`level` must be a single number in (0, 1).",
              "agrigeostat_error_output")
  as.numeric(level)
}

.gs_comm_scalar <- function(x, name, allow_null = TRUE) {
  if (is.null(x) && allow_null) return(NULL)
  if (length(x) != 1L || !is.numeric(x) || !is.finite(x))
    .gs_abort(sprintf("`%s` must be a single finite number.", name),
              "agrigeostat_error_output")
  as.numeric(x)
}

# Whole-number counts (digits/max_rows): fractional or non-finite
# values are errors, never silently truncated by as.integer().
.gs_comm_count <- function(x, name, min = 0L) {
  if (length(x) != 1L || !is.numeric(x) || !is.finite(x) ||
      x != trunc(x) || x < min || x > .Machine$integer.max)
    .gs_abort(sprintf("`%s` must be a single whole number >= %d.", name, min),
              "agrigeostat_error_output")
  as.integer(x)
}

# A stored interval/coverage summary carries its own level and there
# are no replicates to recompute it at another level: a differing
# user-declared `level` is an error, never a relabelling.
.gs_check_stored_level <- function(requested, stored, what) {
  stored <- .gs_comm_level(stored)
  if (!is.null(requested)) {
    requested <- .gs_comm_level(requested)
    if (abs(requested - stored) > 1e-12)
      .gs_abort(sprintf("`level = %s` cannot relabel the stored %s, whose level is %s. Omit `level` to use the stored level, or recompute the summary from replicates at the new level.",
                        .gs_fmt_num(requested), what, .gs_fmt_num(stored)),
                "agrigeostat_error_output")
  }
  stored
}

.gs_reject_dots <- function(dots, names, context) {
  bad <- intersect(names, names(dots)[!vapply(dots, is.null, logical(1))])
  if (length(bad))
    .gs_abort(sprintf("%s does not apply to %s; refusing to ignore it silently.",
                      paste0("`", bad, "`", collapse = ", "), context),
              "agrigeostat_error_output")
  invisible(NULL)
}

# Finite values outside their mathematical domain are invalid data,
# not missing data: they are never censored to the NA colour.
.gs_domain_bad <- function(values, kind) {
  v <- as.numeric(values)
  bad <- switch(kind,
    probability = is.finite(v) & (v < 0 | v > 1),
    se = , sd = , interval_width = , width = is.finite(v) & v < 0,
    rep(FALSE, length(v)))
  sum(bad)
}

.gs_domain_check <- function(values, kind, context) {
  n_bad <- .gs_domain_bad(values, kind)
  if (n_bad > 0L)
    .gs_abort(sprintf("%d stored %s value(s) in %s lie outside their domain (%s). Invalid values are not missing values and are never censored to the missing-value colour; fix the stored object.",
                      n_bad, kind, context,
                      if (kind == "probability") "probability must lie in [0, 1]"
                      else "must be >= 0"),
              "agrigeostat_error_output")
  invisible(NULL)
}

# Median/central range over finite values only: Inf/-Inf are counted
# as missing by the caller and never enter the quantiles.
.gs_finite_summary <- function(vals) {
  v <- as.numeric(vals); v <- v[is.finite(v)]
  if (!length(v))
    return(c(median = NA_real_, lower = NA_real_, upper = NA_real_))
  c(median = stats::median(v),
    lower = stats::quantile(v, 0.025, names = FALSE),
    upper = stats::quantile(v, 0.975, names = FALSE))
}

.gs_fmt_num <- function(x, digits = 4L) {
  ifelse(is.finite(x),
         formatC(x, digits = digits, format = "g", flag = "#"),
         ifelse(is.na(x), "NA", as.character(x)))
}

.gs_pct <- function(level) paste0(trimws(formatC(100 * level,
                                          format = "fg", digits = 4)), "%")

# CRS / units labels, only when the object actually carries them.
.gs_crs_label <- function(x, provenance = NULL) {
  lab <- NULL
  if (inherits(x, c("sf", "stars")) && requireNamespace("sf", quietly = TRUE)) {
    crs <- tryCatch(sf::st_crs(x), error = function(e) NULL)
    if (!is.null(crs) && !is.na(crs))
      lab <- crs$input %||% crs$wkt
    if (!is.null(lab) && nchar(lab) > 60L) lab <- substr(lab, 1L, 57L)
  }
  if (is.null(lab) && is.list(provenance))
    lab <- provenance$crs %||% provenance$coordinate_reference_system
  if (is.null(lab) || !length(lab) || is.na(lab[1]) || !nzchar(as.character(lab[1])))
    return(NULL)
  as.character(lab[1])
}

.gs_units_label <- function(dots, provenance = NULL, default = NULL) {
  u <- dots$units %||% (if (is.list(provenance))
    provenance$units %||% provenance$response_units else NULL) %||% default
  if (is.null(u) || !length(u) || is.na(u[1]) || !nzchar(as.character(u[1])))
    return(NULL)
  as.character(u[1])
}

.gs_axis_lab <- function(name, units = NULL)
  if (is.null(units)) name else sprintf("%s (%s)", name, units)

# Flatten a spatial product (GeoStatSurface / sf / stars / data.frame
# with x,y) to a data.frame with x, y plus stored numeric columns.
# Column order is preserved for reporting but never used to choose
# what is plotted.
.gs_surface_frame <- function(object) {
  prov <- list(); otype <- NULL; dat <- object
  if (.gs_is_s7(object, GeoStatSurface)) {
    dat <- object@data; otype <- object@type; prov <- object@provenance %||% list()
  } else if (.gs_is_s7(object, GeoStatVoxel)) {
    dat <- object@data; otype <- object@type; prov <- object@provenance %||% list()
  }
  crs <- .gs_crs_label(dat, prov)
  support <- "points"
  if (inherits(dat, "sf")) {
    gt <- tryCatch(unique(as.character(sf::st_geometry_type(dat))),
                   error = function(e) character())
    if (length(gt) && !all(gt == "POINT")) {
      support <- paste0("geometry centroids (", paste(gt, collapse = "/"), ")")
      dat <- suppressWarnings(sf::st_centroid(dat))
    }
    xy <- sf::st_coordinates(dat)
    df <- as.data.frame(sf::st_drop_geometry(dat))
    df$x <- xy[, 1]; df$y <- xy[, 2]
  } else if (inherits(dat, "stars")) {
    df <- as.data.frame(dat, xy = TRUE)
    support <- "grid cells"
  } else if (is.data.frame(dat)) {
    df <- as.data.frame(dat)
    if (!all(c("x", "y") %in% names(df))) return(NULL)
  } else {
    return(NULL)
  }
  if (!all(c("x", "y") %in% names(df))) return(NULL)
  list(df = df, crs = crs, provenance = prov, type = otype,
       support = support)
}

.gs_numeric_cols <- function(df, exclude = c("x", "y"))
  setdiff(names(df)[vapply(df, is.numeric, logical(1))], exclude)

.gs_prob_cols <- function(nms)
  grep("^(prob_|probability$|prob$|p_le_|p_gt_)", nms, value = TRUE)

.gs_parse_prob_col <- function(nm) {
  m <- regmatches(nm, regexec("^prob_(le|lt|gt|ge)_(.+)$", nm))[[1]]
  if (length(m) == 3L) {
    th <- suppressWarnings(as.numeric(m[3]))
    return(list(direction = m[2], threshold = th))
  }
  if (nm %in% c("prob_gt_threshold", "prob_le_threshold"))
    return(list(direction = sub("^prob_(gt|le)_threshold$", "\\1", nm),
                threshold = NA_real_))
  list(direction = NA_character_, threshold = NA_real_)
}

# Resolve which stored column a map draws. Explicit `type`/`variable`
# wins; a single unambiguous candidate is used; anything else is an
# error naming the candidates (never the first column by order).
.gs_resolve_map_var <- function(df, type, dots, object_type = NULL) {
  nms <- .gs_numeric_cols(df)
  if (!length(nms))
    .gs_abort("Spatial product has no numeric column to map.",
              "agrigeostat_error_output")
  variable <- dots$variable %||% NULL
  if (!is.null(variable)) {
    if (length(variable) != 1L || !is.character(variable) ||
        variable %in% c("x", "y") || !variable %in% nms)
      .gs_abort(sprintf("`variable = \"%s\"` is not a mappable numeric column of this product (coordinates x/y are not variables). Available: %s.",
                        as.character(variable)[1], paste(nms, collapse = ", ")),
                "agrigeostat_error_output")
    return(list(col = variable, kind = .gs_var_kind(variable)))
  }
  # A stored product type that is not itself a plot type (e.g.
  # "posterior_predictive", "aoa") must not hijack the default: fall
  # back to resolving an unambiguous stored column, exactly as when
  # no type was stored. An explicitly requested unsupported `type`
  # still errors below.
  tp <- type
  if (is.null(tp) && !is.null(object_type) &&
      object_type %in% c("prediction", "map", "surface", "se",
                         "standard_error", "sd", "probability",
                         "threshold_probability", "exceedance", "lower",
                         "upper", "interval_width", "width"))
    tp <- object_type
  if (!is.null(tp) && tp %in% nms)
    return(list(col = tp, kind = .gs_var_kind(tp)))
  pick <- function(cands, what) {
    hit <- intersect(cands, nms)
    if (length(hit) == 1L) return(hit)
    if (length(hit) > 1L)
      .gs_abort(sprintf("Ambiguous %s columns (%s); select one with `variable =`. Refusing to choose by column order.",
                        what, paste(hit, collapse = ", ")),
                "agrigeostat_error_output")
    NULL
  }
  if (is.null(tp) || tp %in% c("prediction", "map", "surface")) {
    hit <- pick(c("prediction", "pred", "mean", "estimate",
                    "posterior_mean"), "prediction")
    if (!is.null(hit)) return(list(col = hit, kind = "prediction"))
    if (!is.null(type) && tp == "prediction")
      .gs_abort(sprintf("No prediction column stored. Available numeric columns: %s. Use `type = \"se\"`, `type = \"probability\"` or `variable =`.",
                        paste(nms, collapse = ", ")),
                "agrigeostat_error_output")
    if (length(nms) == 1L)
      return(list(col = nms, kind = .gs_var_kind(nms)))
    .gs_abort(sprintf("Ambiguous map variable: stored numeric columns are %s and none is a declared prediction. Select with `type = \"prediction\"/\"se\"/\"probability\"` or `variable = \"<column>\"`; column order is never used.",
                      paste(nms, collapse = ", ")),
              "agrigeostat_error_output")
  }
  if (tp %in% c("se", "standard_error", "sd")) {
    hit <- pick(c("se", "sd", "stderr", "standard_error",
                    "posterior_sd"), "standard-error")
    if (is.null(hit))
      .gs_abort(sprintf("No standard-error column stored. Available: %s.",
                        paste(nms, collapse = ", ")),
                "agrigeostat_error_output")
    return(list(col = hit, kind = "se"))
  }
  if (tp %in% c("probability", "threshold_probability", "exceedance")) {
    if (!is.null(dots$direction) && !dots$direction %in% c("le", "gt"))
      .gs_abort("`direction` must be \"le\" or \"gt\".",
                "agrigeostat_error_output")
    pc <- .gs_prob_cols(nms)
    if (!length(pc))
      .gs_abort(sprintf("No threshold-probability column stored. Available: %s.",
                        paste(nms, collapse = ", ")),
                "agrigeostat_error_output")
    th <- .gs_comm_scalar(dots$threshold, "threshold")
    if (!is.null(th)) {
      parsed <- lapply(pc, .gs_parse_prob_col)
      dir <- dots$direction %||% NULL
      if (!is.null(dir) && !dir %in% c("le", "gt"))
        .gs_abort("`direction` must be \"le\" or \"gt\".",
                  "agrigeostat_error_output")
      stored_th <- if ("threshold" %in% names(df) &&
                       length(unique(df$threshold[is.finite(df$threshold)])) == 1L)
        unique(df$threshold[is.finite(df$threshold)]) else NA_real_
      keep <- vapply(parsed, function(z) {
        zth <- if (is.finite(z$threshold)) z$threshold else stored_th
        is.finite(zth) && abs(zth - th) < 1e-9 &&
          (is.null(dir) || identical(z$direction, dir))
      }, logical(1))
      pc <- pc[keep]
      if (!length(pc))
        .gs_abort(sprintf("No stored probability column matches threshold = %s%s. Available: %s.",
                          .gs_fmt_num(th),
                          if (is.null(dir)) "" else paste0(", direction = \"", dir, "\""),
                          paste(.gs_prob_cols(nms), collapse = ", ")),
                  "agrigeostat_error_output")
    }
    if (length(pc) > 1L)
      .gs_abort(sprintf("Ambiguous threshold-probability columns (%s); select with `threshold =` (and `direction =` if needed) or `variable =`.",
                        paste(pc, collapse = ", ")),
                "agrigeostat_error_output")
    return(list(col = pc, kind = "probability"))
  }
  if (tp %in% c("lower", "upper", "interval_width", "width")) {
    if (tp %in% c("interval_width", "width")) {
      if (!all(c("lower", "upper") %in% nms))
        .gs_abort("Interval width needs stored `lower` and `upper` columns.",
                  "agrigeostat_error_output")
      return(list(col = "..width..", kind = "interval_width"))
    }
    if (!tp %in% nms)
      .gs_abort(sprintf("No `%s` column stored. Available: %s.", tp,
                        paste(nms, collapse = ", ")),
                "agrigeostat_error_output")
    return(list(col = tp, kind = tp))
  }
  .gs_abort(sprintf("Unsupported `type = \"%s\"` for a spatial product. Use \"prediction\", \"se\", \"probability\", \"lower\", \"upper\", \"interval_width\", an exact column name, or `variable =`.",
                    tp), "agrigeostat_error_output")
}

.gs_var_kind <- function(nm) {
  if (nm %in% c("prediction", "pred", "mean", "estimate",
                "posterior_mean")) return("prediction")
  if (nm %in% c("se", "sd", "stderr", "standard_error",
                "posterior_sd")) return("se")
  if (length(.gs_prob_cols(nm))) return("probability")
  if (nm %in% c("lower", "upper", "hdi_lower", "hdi_upper",
                "eti_lower", "eti_upper")) return(sub("^(hdi|eti)_", "", nm))
  if (nm %in% c("pd", "rope_pct", "assignment_stability",
                "probability")) return("probability")
  # A stored width column is an interval width, not a generic
  # value: it carries the width domain (>= 0) and level labelling
  # however it was selected (type, variable, or sole column).
  if (nm %in% c("interval_width", "width")) return("interval_width")
  if (grepl("residual|error|difference|diff", nm)) return("difference")
  "value"
}

.gs_source_label <- function(object, provenance = NULL) {
  if (.gs_is_s7(object, GeoStatUncertainty)) return(object@source)
  if (.gs_is_s7(object, GeoStatBootstrap))
    return(paste0("bootstrap_", object@scheme,
                  if (identical(object@metadata$predictive, FALSE))
                    " (sensitivity, NOT predictive)" else " (predictive)"))
  if (.gs_is_s7(object, GeoStatSimulation))
    return(if (isTRUE(object@conditional)) "conditional_simulation"
           else "unconditional_simulation")
  if (.gs_is_s7(object, GeoStatCV))
    return(paste0("cross-validation (", object@method, "/", object@engine, ")"))
  if (inherits(object, c("sf", "stars")))
    return("stored spatial prediction product")
  if (is.list(provenance) && length(provenance)) {
    bits <- c(provenance$uncertainty_source, provenance$method,
              provenance$engine)
    bits <- bits[!vapply(bits, is.null, logical(1))]
    if (length(bits)) return(paste(unlist(bits), collapse = " / "))
  }
  class(object)[1]
}

.gs_caption <- function(object, provenance = NULL, extra = NULL) {
  paste0("Source: stored ", class(object)[1], " object (",
         .gs_source_label(object, provenance),
         "); communication view, no refitting.",
         if (!is.null(extra)) paste0(" ", extra) else "")
}

# Honest NA accounting: the wording must match what the panel
# actually draws. `shown_x_grey` only where an x/grey marker is
# really plotted; otherwise the values are counted and declared as
# not plotted (no finite coordinate/value to place them), never
# silently dropped.
.gs_na_note <- function(n, n_na, what = "values",
                        how = c("counted_not_plotted", "shown_x_grey",
                                "counted_excluded")) {
  how <- match.arg(how)
  tail <- switch(how,
    shown_x_grey = "shown as x / grey, counted, never dropped",
    counted_not_plotted = "counted, declared not plotted, never silently dropped",
    counted_excluded = "counted and excluded from this summary, never silently dropped")
  sprintf("n = %d; missing/non-finite %s = %d (%s)", n, what, n_na, tail)
}

# Manual variogram curve from stored model parameters, used when the
# backend object is unavailable (e.g. synthetic/teaching objects).
# Nug/Sph/Exp/Gau/Lin are exact; other families return NULL so the
# caller can fall back to gstat::variogramLine() or say so.
.gs_vgm_curve <- function(model, maxdist, n = 200L) {
  if (is.null(model) || !is.data.frame(model) ||
      !all(c("model", "psill", "range") %in% names(model))) return(NULL)
  d <- seq(0, maxdist, length.out = n)
  gamma <- numeric(n)
  for (i in seq_len(nrow(model))) {
    fam <- as.character(model$model[i]); ps <- model$psill[i]
    rg <- model$range[i]
    if (!is.finite(ps)) return(NULL)
    gamma <- gamma + switch(fam,
      Nug = ifelse(d > 0, ps, 0),
      Sph = { u <- pmin(d / rg, 1); ps * (1.5 * u - 0.5 * u^3) },
      Exp = ps * (1 - exp(-d / rg)),
      Gau = ps * (1 - exp(-(d / rg)^2)),
      Lin = ps * pmin(d / rg, 1),
      return(NULL))
  }
  data.frame(dist = d, gamma = gamma)
}

.gs_envelope_frame <- function(object, dots) {
  env <- dots$envelope %||% NULL
  if (is.null(env) && .gs_is_s7(object, GeoStatVariogramFit))
    env <- object@diagnostics$envelope %||% NULL
  if (is.null(env)) return(NULL)
  env <- as.data.frame(env)
  if (!all(c("dist", "lower", "upper") %in% names(env)))
    .gs_abort("`envelope` must be a data.frame with dist/lower/upper columns.",
              "agrigeostat_error_output")
  env[order(env$dist), , drop = FALSE]
}

# ---- Declared-rule interpretation table ------------------------------
# One row per interpreted quantity. The rule is declared in the
# `rule` attribute and in every `reading`: comparisons are against
# the user-declared threshold/delta only, readings are descriptive
# and non-causal, and quantities the object does not store (CI,
# probability, MCSE) stay NA with the reason in `status`.

.gs_interp_row <- function(item, estimate = NA_real_, lower = NA_real_,
                           upper = NA_real_, level = NA_real_,
                           probability = NA_real_, threshold = NA_real_,
                           delta = NA_real_, mcse = NA_real_,
                           n = NA_integer_, n_missing = NA_integer_,
                           source = NA_character_, status = "ok",
                           reading = "") {
  data.frame(item = item, estimate = estimate, lower = lower,
             upper = upper, level = level, probability = probability,
             threshold = threshold, delta = delta, mcse = mcse,
             n = as.integer(n), n_missing = as.integer(n_missing),
             source = source, status = status, reading = reading,
             stringsAsFactors = FALSE)
}

.gs_reading_interval <- function(estimate, lower, upper, threshold, delta,
                                 level, noun = "interval") {
  if (!is.finite(estimate) && !is.finite(lower))
    return("No finite estimate stored; nothing to interpret (counted in n_missing).")
  base <- "Descriptive, non-causal reading of the stored estimate"
  if (is.null(threshold) || !is.finite(threshold))
    return(paste0(base, "; no threshold declared, so no threshold verdict is made."))
  if (is.finite(lower) && is.finite(upper)) {
    if (lower > upper)
      return(sprintf("%s: stored interval bounds are invalid (lower %s > upper %s); no threshold verdict is made from an invalid interval.",
                     base, .gs_fmt_num(lower), .gs_fmt_num(upper)))
    if (!is.null(delta) && is.finite(delta) && delta >= 0 &&
        lower >= threshold - delta && upper <= threshold + delta)
      return(sprintf("%s: the whole %s %s lies within threshold +/- delta (%s +/- %s), i.e. practically equivalent to the threshold at the declared delta.",
                     base, .gs_pct(level), noun, .gs_fmt_num(threshold),
                     .gs_fmt_num(delta)))
    if (upper <= threshold)
      return(sprintf("%s: the whole %s %s is at or below the declared threshold %s.",
                     base, .gs_pct(level), noun, .gs_fmt_num(threshold)))
    if (lower > threshold)
      return(sprintf("%s: the whole %s %s is above the declared threshold %s.",
                     base, .gs_pct(level), noun, .gs_fmt_num(threshold)))
    if (lower == threshold)
      return(sprintf("%s: the %s %s touches the declared threshold %s at its lower bound and extends above it, so the threshold comparison is inconclusive at this level.",
                     base, .gs_pct(level), noun, .gs_fmt_num(threshold)))
    return(sprintf("%s: the %s %s crosses the declared threshold %s, so the threshold comparison is inconclusive at this level.",
                   base, .gs_pct(level), noun, .gs_fmt_num(threshold)))
  }
  if (is.finite(estimate))
    return(sprintf("%s: point estimate %s is %s the declared threshold %s, but no finite interval is stored, so this is not an uncertainty statement.",
                   base, .gs_fmt_num(estimate),
                   if (estimate <= threshold) "at or below" else "above",
                   .gs_fmt_num(threshold)))
  paste0(base, ".")
}

.gs_interval_rows <- function(sm, source, level, threshold, delta,
                              probs = NULL, status = "ok",
                              item_prefix = "location") {
  n <- nrow(sm)
  # MCSE of the interval is the larger endpoint MCSE; a missing
  # endpoint MCSE must not destroy the finite one.
  mcse <- if (all(c("mcse_lower", "mcse_upper") %in% names(sm)))
    vapply(seq_len(n), function(i) {
      z <- c(sm$mcse_lower[i], sm$mcse_upper[i]); z <- z[is.finite(z)]
      if (length(z)) max(z) else NA_real_
    }, numeric(1)) else rep(NA_real_, n)
  rows <- lapply(seq_len(n), function(i) {
    est <- if ("median" %in% names(sm)) sm$median[i]
           else if ("mean" %in% names(sm)) sm$mean[i] else NA_real_
    prob <- if (is.null(probs)) NA_real_ else probs[i]
    lo <- sm$lower[i]; hi <- sm$upper[i]
    invalid <- if (is.finite(lo) && is.finite(hi) && lo > hi)
        "invalid_interval_lower_gt_upper"
      else if (is.finite(prob) && (prob < 0 || prob > 1))
        "invalid_probability_outside_0_1"
      else if (is.finite(mcse[i]) && mcse[i] < 0)
        "invalid_negative_mcse"
      else if ("sd" %in% names(sm) && is.finite(sm$sd[i]) && sm$sd[i] < 0)
        "invalid_negative_sd"
      else NULL
    reading <- .gs_reading_interval(est, lo, hi, threshold, delta, level)
    if (!is.null(invalid) && invalid != "invalid_interval_lower_gt_upper")
      reading <- paste0(reading, sprintf(
        " Stored %s is outside its domain (status: %s); it is flagged, not treated as missing.",
        sub("^invalid_(negative_|probability_)", "", invalid), invalid))
    .gs_interp_row(
      item = paste0(item_prefix, "_", i), estimate = est,
      lower = lo, upper = hi, level = level,
      probability = prob,
      threshold = threshold %||% NA_real_, delta = delta %||% NA_real_,
      mcse = mcse[i],
      n = if ("n_rep" %in% names(sm)) sm$n_rep[i] else NA_integer_,
      n_missing = if ("n_missing_rep" %in% names(sm)) sm$n_missing_rep[i]
                  else as.integer(!is.finite(est)),
      source = source,
      status = if (!is.null(invalid)) invalid
               else if (is.finite(lo) && is.finite(hi)) status
               else "interval_not_available",
      reading = reading)
  })
  do.call(rbind, rows)
}

.gs_sim_probs <- function(M, threshold, direction) {
  if (is.null(threshold)) return(NULL)
  apply(M, 1, function(z) {
    z <- z[is.finite(z)]
    if (!length(z)) return(NA_real_)
    if (identical(direction, "gt")) mean(z > threshold)
    else mean(z <= threshold)
  })
}

# Direction of improvement for a comparison criterion. `me`/`bias`
# are optimal at 0 and `rms_std` at 1 (scored as abs(log(rms_std)),
# as in gs_rank_models()); they are never "lower is better".
# Unknown criteria have no declared direction: the caller must
# declare `criterion_direction = "lower"/"higher"` via `...`.
.gs_criterion_spec <- function(crit, declared = NULL) {
  if (!is.null(declared)) {
    if (!declared %in% c("lower", "higher"))
      .gs_abort("`criterion_direction` must be \"lower\" or \"higher\".",
                "agrigeostat_error_output")
    return(list(kind = declared, target = NA_real_,
                label = sprintf("user-declared direction: %s is better",
                                declared)))
  }
  lower <- c("rmse", "mae", "abs_me", "aic", "bic", "crps",
             "interval_score", "interval_score_95", "mcse_crps",
             "pit_ks", "mse", "mean_se",
             "logloss", "brier", "deviance", "sse")
  higher <- c("r2", "rsquared", "correlation", "cor", "accuracy",
              "auc", "loglik", "log_likelihood")
  if (crit %in% lower)
    return(list(kind = "lower", target = NA_real_,
                label = "lower is better"))
  if (crit %in% higher)
    return(list(kind = "higher", target = NA_real_,
                label = "higher is better"))
  if (crit %in% c("me", "bias"))
    return(list(kind = "target", target = 0,
                label = "optimum is 0 (no bias); closer to 0 is better"))
  if (crit == "rms_std")
    return(list(kind = "target1log", target = 1,
                label = "optimum is 1 (calibrated); scored as abs(log(rms_std))"))
  if (crit == "pit_mean")
    return(list(kind = "target", target = 0.5,
                label = "optimum is 0.5 (uniform PIT); closer is better"))
  if (crit == "pit_sd")
    return(list(kind = "target", target = 1 / sqrt(12),
                label = "optimum is 1/sqrt(12) (uniform PIT); closer is better"))
  cov_target <- switch(crit, coverage_50 = 0.5, coverage_80 = 0.8,
                       coverage_90 = 0.9, coverage_95 = 0.95, NULL)
  if (!is.null(cov_target))
    return(list(kind = "target", target = cov_target,
                label = sprintf(
                  "optimum is the nominal %s; closer is better",
                  format(cov_target))))
  NULL
}

.gs_criterion_invalid <- function(crit, vals) {
  v <- as.numeric(vals)
  nonneg <- c("rmse", "mae", "abs_me", "crps", "interval_score",
              "interval_score_95", "mse", "mean_se", "brier",
              "logloss", "sse")
  unit <- c("coverage_50", "coverage_80", "coverage_90",
            "coverage_95", "coverage", "accuracy", "auc")
  bad <- rep(FALSE, length(v))
  if (crit %in% nonneg) bad <- is.finite(v) & v < 0
  else if (crit %in% unit) bad <- is.finite(v) & (v < 0 | v > 1)
  else if (crit == "rms_std") bad <- is.finite(v) & v <= 0
  else if (crit %in% c("r2", "rsquared")) bad <- is.finite(v) & v > 1
  else if (crit %in% c("correlation", "cor"))
    bad <- is.finite(v) & (v < -1 | v > 1)
  bad
}

.gs_criterion_score <- function(vals, spec) {
  v <- as.numeric(vals)
  switch(spec$kind,
    lower = v,
    higher = -v,
    target = abs(v - spec$target),
    target1log = ifelse(is.finite(v) & v > 0, abs(log(v)), NA_real_))
}

# Declared-rule interpretation for Phase 3B decision/conformal/
# posterior products. Source and interval/probability type are
# carried verbatim: a posterior HDI is never read as an ensemble
# frequency interval, and a conformal interval is never read as
# conditional coverage.
.gs_interp_decision <- function(object, threshold, delta, direction) {
  d <- as.data.frame(object@data)
  src <- object@source
  meta <- object@metadata
  check_threshold <- function(stored) {
    if (!is.null(threshold) && is.finite(stored %||% NA_real_) &&
        abs(threshold - stored) > 1e-9)
      .gs_abort(sprintf(
        "Declared interpretation threshold = %s disagrees with the stored product threshold = %s; refusing to relabel the stored probabilities. Recompute the product at the new threshold.",
        .gs_fmt_num(threshold), .gs_fmt_num(stored)),
        "agrigeostat_error_output")
  }
  if (object@type == "posterior_hdi") {
    check_threshold(meta$threshold)
    rows <- lapply(seq_len(nrow(d)), function(i) {
      mcse <- suppressWarnings(max(d$mcse_hdi_lower[i],
                                   d$mcse_hdi_upper[i], na.rm = TRUE))
      if (!is.finite(mcse)) mcse <- NA_real_
      .gs_interp_row(
        paste0("location_", i), d$posterior_median[i],
        d$hdi_lower[i], d$hdi_upper[i], object@level,
        probability = d$prob_gt_threshold[i],
        threshold = d$threshold[i], delta = delta %||% NA_real_,
        mcse = mcse, n = d$n_draws[i],
        n_missing = d$n_missing_draws[i], source = src,
        status = "posterior_hdi",
        reading = sprintf(
          "Descriptive, non-causal: %s highest density interval of the posterior (shortest interval with %s posterior mass; source: %s). This is a posterior statement, not an ensemble frequency and not a confidence interval.%s%s",
          .gs_pct(object@level), .gs_pct(object@level), src,
          if (is.finite(d$pd[i])) sprintf(
            " P(value > %s) = %s, probability of direction pd = %s.",
            .gs_fmt_num(d$threshold[i]),
            .gs_fmt_num(d$prob_gt_threshold[i]), .gs_fmt_num(d$pd[i]))
          else " No threshold was declared, so no pd/ROPE statement is made.",
          if (is.finite(d$rope_pct[i])) sprintf(
            " ROPE mass in [%s, %s] = %s.",
            .gs_fmt_num(d$rope_lower[i]), .gs_fmt_num(d$rope_upper[i]),
            .gs_fmt_num(d$rope_pct[i])) else ""))
    })
    return(do.call(rbind, rows))
  }
  if (object@type == "exceedance") {
    check_threshold(meta$threshold)
    rows <- lapply(seq_len(nrow(d)), function(i) {
      p <- d$probability[i]; mcse <- d$mcse_probability[i]
      lo <- if (is.finite(p) && is.finite(mcse))
        max(0, p - 1.96 * mcse) else NA_real_
      hi <- if (is.finite(p) && is.finite(mcse))
        min(1, p + 1.96 * mcse) else NA_real_
      .gs_interp_row(
        paste0("location_", i), p, lo, hi, NA_real_,
        probability = p, threshold = d$threshold[i],
        delta = delta %||% NA_real_, mcse = mcse,
        n = d$n_rep[i], n_missing = d$n_missing_rep[i],
        source = src, status = d$status[i],
        reading = sprintf(
          "Descriptive, non-causal: %s that the value is %s the declared threshold %s (source: %s). Marginal per-location statement; the joint block/area statement is the ccdf product. Interval shown is estimate +/- 1.96 MCSE where draws/replicates exist.",
          gsub("_", " ", d$probability_type[i]),
          if (identical(d$direction[i], "gt")) "above" else "at or below",
          .gs_fmt_num(d$threshold[i]), src))
    })
    return(do.call(rbind, rows))
  }
  if (object@type == "ccdf") {
    rows <- lapply(seq_len(nrow(d)), function(i) {
      p <- d$prob_block_mean_gt[i]
      mcse <- d$mcse_prob_block_mean_gt[i]
      .gs_interp_row(
        paste0("ccdf_threshold_", i), p,
        if (is.finite(p) && is.finite(mcse)) max(0, p - 1.96 * mcse) else NA_real_,
        if (is.finite(p) && is.finite(mcse)) min(1, p + 1.96 * mcse) else NA_real_,
        NA_real_, probability = p, threshold = d$threshold[i],
        delta = delta %||% NA_real_, mcse = mcse,
        n = d$n_rep[i], n_missing = d$n_missing_rep[i],
        source = src, status = "joint_block_mean_ccdf",
        reading = sprintf(
          "Descriptive, non-causal: joint %s that the block/field mean exceeds %s (per-replicate weighted mean; weights: %s; grid: %s). Not the average of per-location probabilities.",
          gsub("_", " ", d$probability_type[i]),
          .gs_fmt_num(d$threshold[i]), meta$weights_status,
          d$grid_status[i]))
    })
    out <- do.call(rbind, rows)
    af <- meta$area_fraction_summary
    if (!is.null(af))
      out <- rbind(out, .gs_interp_row(
        "expected_area_fraction", af$expected_area_fraction,
        af$lower, af$upper, af$level,
        probability = af$expected_area_fraction,
        threshold = af$threshold, delta = delta %||% NA_real_,
        mcse = af$mcse_mean, n = af$n_rep,
        n_missing = af$n_missing_rep, source = src,
        status = af$interval_type,
        reading = sprintf(
          "Descriptive, non-causal: expected weighted area fraction %s the threshold %s, with %s %s interval from per-replicate area fractions (joint).",
          if (identical(af$direction, "gt")) "above" else "at or below",
          .gs_fmt_num(af$threshold), .gs_pct(af$level),
          gsub("_", " ", af$interval_type))))
    return(out)
  }
  if (object@type == "expected_loss") {
    check_threshold(meta$threshold)
    rows <- lapply(seq_len(nrow(d)), function(i) {
      .gs_interp_row(
        paste0("location_", i), d$expected_loss[i],
        NA_real_, NA_real_, NA_real_,
        probability = d$prob_loss_positive[i],
        threshold = d$threshold[i], delta = delta %||% NA_real_,
        mcse = d$mcse_expected_loss[i],
        n = d$n_rep[i], n_missing = d$n_missing_rep[i],
        source = src, status = d$status[i],
        reading = sprintf(
          "Descriptive, non-causal: expected %s loss at unit cost %s (%s; source: %s). P(loss > 0) = %s. Loss is zero on the safe side of the threshold; this is an expectation over the declared uncertainty source, not a guaranteed outcome.",
          if (identical(d$direction[i], "le")) "deficit" else "excess",
          .gs_fmt_num(meta$unit_cost),
          gsub("_", " ", d$probability_type[i]), src,
          .gs_fmt_num(d$prob_loss_positive[i])))
    })
    return(do.call(rbind, rows))
  }
  if (object@type == "management_zones") {
    zs <- meta$zone_summary
    rows <- lapply(seq_len(nrow(zs)), function(i) {
      .gs_interp_row(
        zs$zone_label[i], zs$mean_value[i], NA_real_, NA_real_,
        NA_real_, probability = zs$mean_prob_gt_threshold[i],
        threshold = meta$threshold %||% NA_real_,
        delta = delta %||% NA_real_, mcse = NA_real_,
        n = zs$n_locations[i], n_missing = zs$n_unstable[i],
        source = src,
        status = if (zs$n_unstable[i] > 0)
          "unstable_locations_counted" else "ok",
        reading = sprintf(
          "Descriptive, non-causal: %s (ordered by mean value) covers %s of the weighted area over %d locations; mean assignment stability = %s (%d unstable location(s) counted in n_missing). Zones cluster feature values (%s), not geography: %s. Stability is a replicate-resampling frequency, not a posterior probability of membership.",
          zs$zone_label[i], .gs_fmt_num(zs$weight_fraction[i]),
          zs$n_locations[i],
          .gs_fmt_num(zs$mean_assignment_stability[i]),
          zs$n_unstable[i], meta$feature_space,
          meta$spatial_coherence))
    })
    return(do.call(rbind, rows))
  }
  if (object@type == "conformal") {
    rows <- lapply(seq_len(nrow(d)), function(i) {
      .gs_interp_row(
        paste0("prediction_", i), d$prediction[i],
        d$lower[i], d$upper[i], object@level,
        threshold = threshold %||% NA_real_,
        delta = delta %||% NA_real_, mcse = NA_real_,
        n = d$n_calibration[i],
        n_missing = d$n_missing_calibration[i],
        source = src, status = d$guarantee[i],
        reading = sprintf(
          "Descriptive, non-causal: labelled conformal interval (%s), marginal %s coverage for %s under %s. Guarantee: %s. Coverage is NOT conditional on this location; spatial dependence/non-stationarity can move realised coverage away from nominal under a new area or design. Not a posterior interval.",
          d$method[i], .gs_pct(object@level), d$estimand[i],
          d$exchangeability[i], d$guarantee[i]))
    })
    return(do.call(rbind, rows))
  }
  NULL
}

.gs_interpretation <- function(object, dots) {
  threshold <- .gs_comm_scalar(dots$threshold, "threshold")
  delta <- .gs_comm_scalar(dots$delta, "delta")
  if (!is.null(delta) && delta < 0)
    .gs_abort("`delta` must be non-negative.", "agrigeostat_error_output")
  direction <- dots$direction %||% "le"
  if (!direction %in% c("le", "gt"))
    .gs_abort("`direction` must be \"le\" or \"gt\".", "agrigeostat_error_output")
  # `level` is only a request: stored summaries keep their stored
  # level (a differing request errors), replicate matrices may be
  # re-summarized at the requested level, and classes without a
  # level reject it. `eff_level` is what the rule finally declares.
  if ((!is.null(dots[["criterion"]]) || !is.null(dots$criterion_direction)) &&
      !(.gs_is_s7(object, GeoStatCompare) ||
        .gs_is_s7(object, GeoStatAuto)))
    .gs_abort("`criterion`/`criterion_direction` apply only to compare/auto interpretation; refusing to ignore them silently.",
              "agrigeostat_error_output")
  req_level <- if (is.null(dots$level)) NULL else .gs_comm_level(dots$level)
  level <- req_level %||% 0.95
  eff_level <- NA_real_
  no_level <- function(context) {
    if (!is.null(req_level))
      .gs_abort(sprintf("`level` does not apply to %s, which stores no interval level; refusing to label its rows with a level they do not carry.", context),
                "agrigeostat_error_output")
  }
  out <- NULL

  if (.gs_is_s7(object, GeoStatUncertainty)) {
    src <- object@source
    if (object@type == "interval") {
      eff_level <- .gs_check_stored_level(req_level, object@level,
                                          "interval summary")
      sm <- as.data.frame(object@data)
      if (!all(c("lower", "upper") %in% names(sm)))
        .gs_abort("Uncertainty object of type \"interval\" stores no lower/upper columns to interpret.",
                  "agrigeostat_error_output")
      out <- .gs_interval_rows(sm, src, eff_level, threshold, delta)
    } else if (object@type == "coverage") {
      lvl <- .gs_check_stored_level(req_level, object@level,
                                    "coverage summary")
      eff_level <- lvl
      d <- as.data.frame(object@data)
      if (!all(c("coverage", "mcse_coverage", "n_used", "n_missing") %in%
               names(d)) || !nrow(d))
        .gs_abort("Uncertainty object of type \"coverage\" stores no coverage/mcse_coverage/n_used/n_missing summary to interpret.",
                  "agrigeostat_error_output")
      cov <- d$coverage[1]; mcse <- d$mcse_coverage[1]
      # A user-declared threshold is honoured; only without one does
      # the comparison default to the nominal level.
      th <- threshold %||% lvl
      if (th < 0 || th > 1)
        .gs_abort("`threshold` for a coverage summary is a probability and must lie in [0, 1].",
                  "agrigeostat_error_output")
      invalid <- if (is.finite(cov) && (cov < 0 || cov > 1))
          "invalid_coverage_outside_0_1"
        else if (is.finite(mcse) && mcse < 0) "invalid_negative_mcse"
        else NULL
      lo <- if (is.finite(cov) && is.finite(mcse))
        max(0, cov - 1.96 * mcse) else NA_real_
      hi <- if (is.finite(cov) && is.finite(mcse))
        min(1, cov + 1.96 * mcse) else NA_real_
      if (!is.null(invalid)) { lo <- NA_real_; hi <- NA_real_ }
      out <- .gs_interp_row(
        "empirical_coverage", cov, lo, hi, lvl,
        threshold = th, delta = delta %||% NA_real_,
        mcse = mcse, n = d$n_used[1],
        n_missing = d$n_missing[1], source = src,
        status = if (!is.null(invalid)) invalid
                 else if (!is.finite(cov)) "coverage_not_available"
                 else if (d$n_missing[1] > 0) "missing_counted" else "ok",
        reading = if (!is.null(invalid))
          sprintf("Descriptive, non-causal: stored coverage/MCSE is outside its domain (status: %s); no coverage verdict is made from an invalid value.", invalid)
        else paste0(
          .gs_reading_interval(cov, lo, hi, th, delta, 0.95,
                               "Monte Carlo interval for coverage"),
          sprintf(" Nominal level of the stored intervals: %s; comparison threshold: %s%s.",
                  .gs_pct(lvl), .gs_fmt_num(th),
                  if (is.null(threshold)) " (the nominal level, no user threshold declared)"
                  else " (user-declared)")))
    } else if (object@type == "calibration") {
      d <- as.data.frame(object@data)
      if (!all(c("level", "coverage", "mcse_coverage", "n_used",
                 "n_missing") %in% names(d)) || !nrow(d))
        .gs_abort("Calibration uncertainty object stores no level/coverage table to interpret.",
                  "agrigeostat_error_output")
      if (!is.null(req_level) &&
          !any(abs(d$level - req_level) < 1e-12))
        .gs_abort(sprintf("Stored calibration levels are %s; refusing to relabel them as %s.",
                          paste(d$level, collapse = ", "),
                          .gs_pct(req_level)),
                  "agrigeostat_error_output")
      eff_level <- NA_real_
      rows <- lapply(seq_len(nrow(d)), function(i) {
        cov <- d$coverage[i]; mcse <- d$mcse_coverage[i]
        invalid <- is.finite(cov) && (cov < 0 || cov > 1)
        lo <- if (is.finite(cov) && is.finite(mcse) && !invalid)
          max(0, cov - 1.96 * mcse) else NA_real_
        hi <- if (is.finite(cov) && is.finite(mcse) && !invalid)
          min(1, cov + 1.96 * mcse) else NA_real_
        .gs_interp_row(
          paste0("coverage_", round(100 * d$level[i])), cov, lo, hi,
          d$level[i], threshold = threshold %||% d$level[i],
          delta = delta %||% NA_real_, mcse = mcse,
          n = d$n_used[i], n_missing = d$n_missing[i],
          source = src,
          status = if (invalid) "invalid_coverage_outside_0_1"
                   else if (!is.finite(cov)) "coverage_not_available"
                   else if (d$n_missing[i] > 0) "missing_counted"
                   else "ok",
          reading = sprintf(paste0(
            "Descriptive, non-causal: empirical coverage of stored ",
            "%s intervals against declared truth (source: %s); ",
            "interval score = %s, mean width = %s. MCSE is the ",
            "binomial SE over locations and ignores location ",
            "correlation."),
            .gs_pct(d$level[i]), src,
            .gs_fmt_num(d$interval_score[i] %||% NA_real_),
            .gs_fmt_num(d$mean_width[i] %||% NA_real_)))
      })
      cs <- object@metadata$calibration_summary
      if (!is.null(cs) && is.finite(cs$crps %||% NA_real_))
        rows[[length(rows) + 1L]] <- .gs_interp_row(
          "crps", cs$crps, mcse = cs$mcse_crps %||% NA_real_,
          threshold = threshold %||% NA_real_,
          delta = delta %||% NA_real_, n = cs$n_used,
          n_missing = cs$n_missing, source = src, status = "ok",
          reading = sprintf(paste0(
            "Descriptive, non-causal: ensemble CRPS against declared ",
            "truth (lower is better; plug-in ensemble form, ",
            "finite-replicate bias not corrected). PIT mean = %s ",
            "(uniform target 0.5), PIT SD = %s (target %.3f), ",
            "PIT KS distance = %s (descriptive, no iid p-value)."),
            .gs_fmt_num(cs$pit_mean), .gs_fmt_num(cs$pit_sd),
            1 / sqrt(12), .gs_fmt_num(cs$pit_ks)))
      out <- do.call(rbind, rows)
    } else if (object@type == "simulation") {
      # Replicates are stored, so re-summarizing at a requested level
      # is a recomputation, not a relabelling. Default: stored level.
      eff_level <- req_level %||% .gs_comm_level(object@level)
      M <- as.matrix(object@data)
      sm <- .gs_interval_summary(M, eff_level)
      out <- .gs_interval_rows(sm, src, eff_level, threshold, delta,
                               probs = .gs_sim_probs(M, threshold, direction))
    } else if (object@type == "se") {
      no_level("an SE uncertainty summary")
      sf <- .gs_surface_frame(object@data)
      vals <- if (!is.null(sf)) sf$df$se
              else as.data.frame(object@data)$se
      if (is.null(vals))
        .gs_abort("Uncertainty object of type \"se\" stores no `se` column to interpret.",
                  "agrigeostat_error_output")
      vals <- as.numeric(vals)
      n_invalid <- .gs_domain_bad(vals, "se")
      clean <- ifelse(is.finite(vals) & vals >= 0, vals, NA_real_)
      sm3 <- .gs_finite_summary(clean)
      out <- .gs_interp_row(
        "kriging_standard_error_median", sm3[["median"]],
        sm3[["lower"]], sm3[["upper"]],
        level = NA_real_, threshold = threshold %||% NA_real_,
        delta = delta %||% NA_real_, n = length(vals),
        n_missing = sum(!is.finite(vals)), source = src,
        status = if (n_invalid > 0) "invalid_negative_se_counted"
                 else "spatial_distribution_not_interval",
        reading = paste0("Descriptive, non-causal: median and central 95% ",
                         "range of stored kriging SE over locations ",
                         "(conditional on the fitted covariance); this is ",
                         "not a prediction interval and carries no level.",
                         if (n_invalid > 0) sprintf(
                           " %d stored SE value(s) are negative (invalid, counted in status and excluded from this summary, not treated as missing).",
                           n_invalid) else ""))
    } else if (object@type %in% c("exceedance", "ccdf",
                                  "expected_loss",
                                  "management_zones",
                                  "posterior_hdi", "conformal")) {
      if (object@type %in% c("posterior_hdi", "conformal", "ccdf")) {
        if (!is.null(req_level) && is.finite(object@level))
          .gs_check_stored_level(req_level, object@level,
                                 paste0(object@type, " summary"))
        eff_level <- object@level
      } else {
        no_level(paste0("a ", object@type,
                        " summary (probabilities/losses/zones carry no interval level)"))
        eff_level <- NA_real_
      }
      out <- .gs_interp_decision(object, threshold, delta, direction)
    } else {
      .gs_abort(sprintf("component = \"interpretation\" is not defined for a GeoStatUncertainty of stored type \"%s\". Stored types defined: \"interval\", \"coverage\", \"calibration\", \"simulation\", \"se\", \"exceedance\", \"ccdf\", \"expected_loss\", \"management_zones\", \"posterior_hdi\", \"conformal\".",
                        object@type), "agrigeostat_error_output")
    }
  } else if (.gs_is_s7(object, GeoStatBootstrap) ||
             .gs_is_s7(object, GeoStatSimulation)) {
    M <- .gs_sim_matrix(object)
    # Replicates are stored: a requested level re-summarizes them.
    # Default is the bootstrap's stored level (0.95 for simulation).
    eff_level <- req_level %||%
      (if (.gs_is_s7(object, GeoStatBootstrap))
         .gs_comm_level(object@level) else 0.95)
    sm <- .gs_interval_summary(M, eff_level)
    src <- .gs_source_label(object)
    status <- if (.gs_is_s7(object, GeoStatBootstrap) &&
                  identical(object@metadata$predictive, FALSE))
      "sensitivity_not_predictive" else "ok"
    out <- .gs_interval_rows(sm, src, eff_level, threshold, delta,
                             probs = .gs_sim_probs(M, threshold, direction),
                             status = status)
    if (.gs_is_s7(object, GeoStatBootstrap) &&
        !is.null(object@metadata$n_failed)) {
      attr(out, "failures") <- list(
        n_failed = object@metadata$n_failed,
        requested_n = object@metadata$requested_n,
        failure_rate = object@metadata$failure_rate)
      attr(out, "failures_note") <- sprintf(
        "Bootstrap refits failed: %d of %s requested (counted, excluded from the replicates summarized here).",
        object@metadata$n_failed,
        if (is.null(object@metadata$requested_n)) "an unrecorded number of"
        else as.character(object@metadata$requested_n))
    }
  } else if (.gs_is_s7(object, GeoStatCV)) {
    cal_levels <- if (!is.null(object@metadata$calibration))
      object@metadata$calibration$level else 0.95
    if (!is.null(req_level) &&
        !any(abs(cal_levels - req_level) < 1e-12))
      .gs_abort(sprintf("CV calibration stores levels %s; refusing to label rows with requested level %s. Declare levels in gs_cv(..., levels = ).",
                        paste(cal_levels, collapse = ", "),
                        .gs_pct(req_level)),
                "agrigeostat_error_output")
    if (!is.null(req_level)) eff_level <- req_level
    m <- as.data.frame(object@metrics); p <- as.data.frame(object@predictions)
    n <- if ("n" %in% names(m)) m$n[1] else nrow(p)
    nmiss <- if ("n_missing_prediction" %in% names(m))
      m$n_missing_prediction[1] else sum(!is.finite(p$predicted))
    src <- .gs_source_label(object)
    spec <- list(
      me = list(th = 0, note = "mean error against the no-bias value 0 (fixed target, not the user threshold)"),
      rmse = list(th = threshold, note = "RMSE against the declared threshold (no universal RMSE criterion exists)"),
      mae = list(th = threshold, note = "mean absolute error against the declared threshold (no universal MAE criterion exists)"),
      rms_std = list(th = 1, note = "RMS standardized error against the calibrated value 1 (fixed target, not the user threshold)"),
      coverage_50 = list(th = 0.5, note = "empirical coverage of nominal 50% intervals (fixed nominal target)"),
      coverage_80 = list(th = 0.8, note = "empirical coverage of nominal 80% intervals (fixed nominal target)"),
      coverage_90 = list(th = 0.9, note = "empirical coverage of nominal 90% intervals (fixed nominal target)"),
      coverage_95 = list(th = 0.95, note = "empirical coverage of nominal 95% intervals (fixed nominal target, not the user threshold)"),
      crps = list(th = threshold, note = "Gaussian CRPS from stored SE (lower is better; against the declared threshold only)"),
      interval_score_95 = list(th = threshold, note = "95% interval score from stored SE (lower is better; against the declared threshold only)"),
      pit_mean = list(th = 0.5, note = "mean PIT (uniform target 0.5; fixed target)"),
      pit_ks = list(th = threshold, note = "PIT KS distance to uniform (descriptive; no iid p-value, folds are correlated)"))
    rows <- list()
    for (nm in intersect(names(spec), names(m))) {
      est <- m[[nm]][1]; th <- spec[[nm]]$th
      invalid <- is.finite(est) && (
        (nm %in% c("rmse", "mae", "rms_std", "crps",
                   "interval_score_95", "pit_ks") && est < 0) ||
        (grepl("^coverage_", nm) && (est < 0 || est > 1)) ||
        (nm == "pit_mean" && (est < 0 || est > 1)))
      rows[[length(rows) + 1L]] <- .gs_interp_row(
        nm, est, level = if (grepl("^coverage_", nm))
          as.numeric(sub("^coverage_", "", nm)) / 100
          else if (nm == "interval_score_95") 0.95 else NA_real_,
        threshold = th %||% NA_real_, delta = delta %||% NA_real_,
        n = n, n_missing = nmiss, source = src,
        status = if (invalid) "invalid_metric_value"
                 else if (!is.finite(est)) "headline_na_missing_predictions"
                 else if (nmiss > 0) "missing_counted" else "ok",
        reading = if (invalid)
          sprintf("Descriptive, non-causal: stored %s = %s is outside its domain; no verdict is made from an invalid metric value.", nm, .gs_fmt_num(est))
        else paste0("Descriptive, non-causal: ", spec[[nm]]$note, ". ",
                    .gs_reading_interval(est, NA_real_, NA_real_,
                                         th, delta, 0.95)))
    }
    if (!length(rows))
      .gs_abort("CV object stores no interpretable metric columns.",
                "agrigeostat_error_output")
    out <- do.call(rbind, rows)
    if (!is.null(object@metadata$estimand_type))
      out$source <- paste0(out$source, "; estimand: ",
                           object@metadata$estimand_type,
                           " (", object@metadata$estimand_status %||%
                             "declared", ")")
  } else if (.gs_is_s7(object, GeoStatCompare) ||
             .gs_is_s7(object, GeoStatAuto)) {
    no_level("a model comparison")
    d <- .gs_compare_table(object)
    crit <- dots[["criterion"]] %||%
      (if (.gs_is_s7(object, GeoStatCompare) && length(object@criterion))
         object@criterion else NULL) %||% threshold_criterion(d)
    if (is.null(crit) || length(crit) != 1L || !crit %in% names(d) ||
        !is.numeric(d[[crit]]))
      .gs_abort(sprintf("Declare the comparison criterion with `criterion =` via `...`; numeric columns are %s. Column order is never used.",
                        paste(.gs_numeric_cols(d, character()), collapse = ", ")),
                "agrigeostat_error_output")
    spec <- .gs_criterion_spec(crit, dots$criterion_direction)
    if (is.null(spec))
      .gs_abort(sprintf("Direction of improvement is not declared for criterion \"%s\"; declare `criterion_direction = \"lower\"` or `\"higher\"` via `...` instead of assuming one.", crit),
                "agrigeostat_error_output")
    id <- if ("candidate_id" %in% names(d)) "candidate_id"
          else if ("model" %in% names(d)) "model" else names(d)[1]
    vals <- as.numeric(d[[crit]])
    invalid <- .gs_criterion_invalid(crit, vals)
    score <- .gs_criterion_score(vals, spec)
    score[invalid] <- NA_real_
    best_score <- if (any(is.finite(score))) min(score, na.rm = TRUE)
                  else NA_real_
    n_invalid <- sum(invalid)
    # Phase 3A criterion uncertainty, only when it refers to the
    # criterion being interpreted.
    has_unc <- all(c("uncertainty_criterion", "criterion_se",
                     "criterion_lower", "criterion_upper",
                     "diff_vs_best", "diff_lower", "diff_upper",
                     "criterion_uncertainty_status") %in% names(d)) &&
      all(d$uncertainty_criterion == crit)
    rows <- lapply(seq_len(nrow(d)), function(i) {
      # `delta` column is the user-declared delta; the distance to
      # the best candidate is a different quantity and is named as
      # such in the reading, never stored in the delta column.
      dist_best <- if (is.finite(score[i]) && is.finite(best_score))
        score[i] - best_score else NA_real_
      dist_lab <- if (spec$kind == "target1log")
          "distance to the best stored candidate on the abs(log(rms_std)) scale"
        else if (spec$kind == "target")
          sprintf("distance to the best stored candidate in |%s - %s| units",
                  crit, .gs_fmt_num(spec$target))
        else "distance to the best stored candidate"
      unc_ok <- has_unc && is.finite(d$criterion_lower[i]) &&
        is.finite(d$criterion_upper[i])
      unc_note <- if (unc_ok) {
        if (is.finite(d$diff_vs_best[i]) && d$diff_vs_best[i] == 0)
          sprintf(" Criterion interval (fold-cluster bootstrap): [%s, %s]; it is the observed best, and selection bias is not removed by this interval.",
                  .gs_fmt_num(d$criterion_lower[i]),
                  .gs_fmt_num(d$criterion_upper[i]))
        else if (is.finite(d$diff_lower[i]) &&
                 is.finite(d$diff_upper[i]))
          sprintf(" Difference vs best = %s with fold-bootstrap interval [%s, %s]%s; criterion interval [%s, %s].",
                  .gs_fmt_num(d$diff_vs_best[i]),
                  .gs_fmt_num(d$diff_lower[i]),
                  .gs_fmt_num(d$diff_upper[i]),
                  if (d$diff_lower[i] <= 0 && d$diff_upper[i] >= 0)
                    " (compatible with zero difference; not proof of equivalence)"
                  else " (excludes zero; selection bias of the winner is not removed)",
                  .gs_fmt_num(d$criterion_lower[i]),
                  .gs_fmt_num(d$criterion_upper[i]))
        else sprintf(" Criterion interval (fold-cluster bootstrap): [%s, %s].",
                     .gs_fmt_num(d$criterion_lower[i]),
                     .gs_fmt_num(d$criterion_upper[i]))
      } else if (has_unc)
        sprintf(" No criterion uncertainty interval is stored for this candidate (status: %s), so the difference is not a significance statement.",
                d$criterion_uncertainty_status[i])
      else " No criterion uncertainty is stored, so the difference is not a significance statement."
      reading <- if (invalid[i])
        sprintf("Descriptive, non-causal: stored %s = %s is outside its domain (invalid, counted, excluded from the best); it cannot be ranked.", crit, .gs_fmt_num(vals[i]))
      else if (!is.finite(vals[i]))
        "Descriptive, non-causal: criterion is NA (failed/missing candidate, retained and counted); it cannot be ranked."
      else if (!is.null(delta) && is.finite(dist_best) && dist_best <= delta)
        paste0(sprintf("Descriptive, non-causal: %s = %s, within the declared delta (%s) of the best stored candidate (%s = %s; %s).",
                crit, .gs_fmt_num(vals[i]), .gs_fmt_num(delta),
                dist_lab, .gs_fmt_num(dist_best), spec$label), unc_note)
      else if (is.finite(dist_best) && dist_best == 0)
        paste0(sprintf("Descriptive, non-causal: %s = %s is the best stored candidate (%s)%s.",
                crit, .gs_fmt_num(vals[i]), spec$label,
                if (is.null(delta)) "; no delta declared" else ""), unc_note)
      else
        paste0(sprintf("Descriptive, non-causal: %s = %s; %s = %s (%s)%s.",
                crit, .gs_fmt_num(vals[i]), dist_lab,
                .gs_fmt_num(dist_best), spec$label,
                if (is.null(delta)) "; no delta declared"
                else sprintf("; declared delta = %s", .gs_fmt_num(delta))), unc_note)
      if (!is.null(threshold) && is.finite(vals[i]) && !invalid[i])
        reading <- paste0(reading, sprintf(
          " Point estimate is %s the user-declared threshold %s (descriptive only, no interval stored).",
          if (vals[i] <= threshold) "at or below" else "above",
          .gs_fmt_num(threshold)))
      .gs_interp_row(as.character(d[[id]][i]), vals[i],
                     lower = if (unc_ok) d$criterion_lower[i] else NA_real_,
                     upper = if (unc_ok) d$criterion_upper[i] else NA_real_,
                     mcse = if (has_unc) d$criterion_se[i] else NA_real_,
                     threshold = threshold %||% NA_real_,
                     delta = delta %||% NA_real_, n = nrow(d),
                     n_missing = sum(!is.finite(vals)),
                     source = sprintf("comparison criterion: %s (%s)%s",
                                      crit, spec$label,
                                      if (n_invalid > 0)
                                        sprintf("; invalid criterion values counted: %d", n_invalid)
                                      else ""),
                     status = if (invalid[i]) "invalid_criterion_value"
                              else if (is.finite(vals[i])) "ok"
                              else "criterion_na",
                     reading = reading)
    })
    out <- do.call(rbind, rows)
    attr(out, "criterion") <- crit
  } else if (.gs_is_s7(object, GeoStatVariogramFit)) {
    no_level("a variogram fit")
    model <- as.data.frame(object@model)
    st <- object@diagnostics$status %||% "unknown"
    emp <- as.data.frame(object@empirical@data)
    rows <- lapply(seq_len(nrow(model)), function(i) {
      fam <- as.character(model$model[i])
      invalid <- is.finite(model$psill[i]) && model$psill[i] < 0
      .gs_interp_row(
        paste0("component_", i, "_", fam),
        estimate = model$psill[i],
        threshold = threshold %||% NA_real_, delta = delta %||% NA_real_,
        n = nrow(emp),
        n_missing = sum(!is.finite(emp$gamma)),
        source = paste0("variogram fit (", object@engine, "); range = ",
                        .gs_fmt_num(model$range[i])),
        status = if (invalid) "invalid_negative_psill" else st,
        reading = sprintf("Descriptive, non-causal: partial sill of the %s component at fitted range %s; no parameter interval is stored, so parameter uncertainty is not represented here. Fit status: %s.%s",
                          fam, .gs_fmt_num(model$range[i]), st,
                          if (invalid) " Stored psill is negative (invalid covariance component, flagged, not treated as missing)." else ""))
    })
    total <- sum(model$psill[is.finite(model$psill)])
    if (!any(is.finite(model$psill))) total <- NA_real_
    env <- object@diagnostics$envelope
    if (!is.null(env) && is.data.frame(env) &&
        all(c("dist", "lower", "upper") %in% names(env))) {
      em <- object@diagnostics$envelope_meta
      # Empirical gamma at envelope distances (nearest stored lag).
      inside <- vapply(seq_len(nrow(env)), function(j) {
        k <- which.min(abs(emp$dist - env$dist[j]))
        is.finite(emp$gamma[k]) && emp$gamma[k] >= env$lower[j] &&
          emp$gamma[k] <= env$upper[j]
      }, logical(1))
      rows[[length(rows) + 1L]] <- .gs_interp_row(
        "envelope_empirical_inside_fraction", mean(inside),
        level = if (!is.null(em)) em$level else NA_real_,
        n = nrow(env), n_missing = sum(!is.finite(env$lower) |
                                       !is.finite(env$upper)),
        source = sprintf("calculated envelope: %s, estimator %s, nsim %s",
                         em$method %||% "stored",
                         em$estimator %||% "declared",
                         em$nsim %||% "stored"),
        status = "pointwise_envelope_not_simultaneous",
        reading = sprintf(paste0(
          "Descriptive, non-causal: fraction of empirical lags inside ",
          "the calculated %s pointwise envelope (%s). Pointwise ",
          "envelopes are not simultaneous bands and not confidence ",
          "intervals for the true variogram; isolated excursions ",
          "are expected by chance."),
          .gs_pct(em$level %||% NA_real_),
          em$interpretation %||% "stored envelope"))
    }
    rows[[length(rows) + 1L]] <- .gs_interp_row(
      "total_sill", total, threshold = threshold %||% NA_real_,
      delta = delta %||% NA_real_,
      n = nrow(emp), n_missing = sum(!is.finite(model$psill)),
      source = paste0("variogram fit (", object@engine, ")"),
      status = st,
      reading = "Descriptive, non-causal: nugget plus partial sills; compare with the empirical semivariance plateau, not with a causal effect.")
    out <- do.call(rbind, rows)
  } else if (.gs_is_s7(object, GeoStatSurface) ||
             inherits(object, c("sf", "stars")) ||
             (is.data.frame(object) && all(c("x", "y") %in% names(object)))) {
    no_level("a spatial surface summary")
    sf <- .gs_surface_frame(object)
    if (is.null(sf))
      .gs_abort("Surface object has no mappable x/y frame to interpret.",
                "agrigeostat_error_output")
    df <- sf$df; src <- .gs_source_label(object, sf$provenance)
    n_bad_pairs <- if (all(c("lower", "upper") %in% names(df)))
      sum(is.finite(df$lower) & is.finite(df$upper) &
          df$lower > df$upper) else 0L
    rows <- list()
    summ_row <- function(col, kind) {
      vals <- as.numeric(df[[col]])
      n_invalid <- .gs_domain_bad(vals, kind)
      clean <- vals
      if (kind == "probability")
        clean[is.finite(clean) & (clean < 0 | clean > 1)] <- NA_real_
      if (kind %in% c("se", "sd", "interval_width", "width"))
        clean[is.finite(clean) & clean < 0] <- NA_real_
      sm3 <- .gs_finite_summary(clean)
      pair_bad <- col %in% c("lower", "upper", "interval_width",
                             "width") && n_bad_pairs > 0L
      .gs_interp_row(
        col, sm3[["median"]], sm3[["lower"]], sm3[["upper"]],
        level = NA_real_,
        probability = if (kind == "probability") sm3[["median"]]
                      else NA_real_,
        threshold = if (kind == "probability")
          .gs_parse_prob_col(col)$threshold else threshold %||% NA_real_,
        delta = delta %||% NA_real_, n = length(vals),
        n_missing = sum(!is.finite(vals)), source = src,
        status = if (n_invalid > 0)
                   sprintf("invalid_%s_values_counted", kind)
                 else if (pair_bad) "invalid_interval_pairs_counted"
                 else "spatial_distribution_not_interval",
        reading = sprintf("Descriptive, non-causal: median and central 95%% range of stored %s over %d locations (%d missing/non-finite, counted and excluded from the quantiles%s). This spatial spread is not an interval estimate for any single location%s%s.%s",
                          col, length(vals), sum(!is.finite(vals)),
                          if (n_invalid > 0) sprintf(
                            "; %d value(s) outside their domain, counted in status and excluded, not treated as missing",
                            n_invalid) else "",
                          if (kind == "se")
                            "; SE is conditional on the fitted covariance" else "",
                          if (grepl("^(hdi|eti)_", col))
                            "; bounds are posterior HDI/ETI bounds per location (posterior statement, not ensemble frequency); this row summarises their spatial spread" else "",
                          if (pair_bad) sprintf(
                            " %d stored lower/upper pair(s) have lower > upper (invalid interval width, counted in status).",
                            n_bad_pairs) else ""))
    }
    for (col in intersect(c("prediction", "mean", "posterior_mean", "se",
                            "sd", "posterior_sd", "standard_error",
                            "stderr", "lower", "upper",
                            "hdi_lower", "hdi_upper",
                            "eti_lower", "eti_upper",
                            "interval_width", "width"),
                          names(df)))
      rows[[length(rows) + 1L]] <- summ_row(col, .gs_var_kind(col))
    for (col in .gs_prob_cols(names(df)))
      rows[[length(rows) + 1L]] <- summ_row(col, "probability")
    if ("AOA" %in% names(df)) {
      aoa <- as.numeric(df$AOA)
      ok_aoa <- is.finite(aoa)
      rows[[length(rows) + 1L]] <- .gs_interp_row(
        "aoa_fraction_inside",
        if (any(ok_aoa)) mean(aoa[ok_aoa] == 1) else NA_real_,
        probability = if (any(ok_aoa)) mean(aoa[ok_aoa] == 1)
                      else NA_real_,
        threshold = threshold %||% NA_real_,
        delta = delta %||% NA_real_, n = length(aoa),
        n_missing = sum(!ok_aoa), source = src,
        status = if (any(ok_aoa) && any(aoa[ok_aoa] == 0))
                   "locations_outside_aoa_counted" else "ok",
        reading = sprintf(paste0(
          "Descriptive, non-causal: %d of %d prediction locations ",
          "are inside the area of applicability (AOA = 1); %d are ",
          "outside and their predictions are extrapolations in ",
          "predictor space, counted here rather than silently ",
          "mapped as equally supported."),
          sum(aoa == 1, na.rm = TRUE), length(aoa),
          sum(aoa == 0, na.rm = TRUE)))
    }
    if (!is.null(threshold) && all(c("prediction", "se") %in% names(df))) {
      n_invalid_se <- .gs_domain_bad(df$se, "se")
      ok <- is.finite(df$prediction) & is.finite(df$se) & df$se > 0
      pr <- rep(NA_real_, nrow(df))
      pr[ok] <- if (identical(direction, "gt"))
        1 - stats::pnorm(threshold, df$prediction[ok], df$se[ok])
        else stats::pnorm(threshold, df$prediction[ok], df$se[ok])
      sm3 <- .gs_finite_summary(pr)
      rows[[length(rows) + 1L]] <- .gs_interp_row(
        paste0("gaussian_prob_", direction, "_threshold"),
        sm3[["median"]], sm3[["lower"]], sm3[["upper"]],
        probability = sm3[["median"]],
        threshold = threshold, delta = delta %||% NA_real_,
        n = length(pr), n_missing = sum(!is.finite(pr)),
        source = paste0(src, "; Gaussian plug-in from stored prediction/SE"),
        status = if (n_invalid_se > 0) "invalid_negative_se_counted"
                 else "model_assumption_declared",
        reading = sprintf("Descriptive, non-causal: median over locations of P(value %s %s) under a Gaussian plug-in using stored prediction and SE (conditional on the fitted covariance; parameter uncertainty excluded). Fraction of locations with probability > 0.5: %s.%s",
                          if (identical(direction, "gt")) ">" else "<=",
                          .gs_fmt_num(threshold),
                          .gs_fmt_num(if (any(is.finite(pr)))
                            mean(pr[is.finite(pr)] > 0.5) else NA_real_),
                          if (n_invalid_se > 0) sprintf(
                            " %d stored SE value(s) are negative (invalid, counted in status and excluded, not treated as missing).",
                            n_invalid_se) else ""))
    }
    if (!length(rows))
      .gs_abort(sprintf("Surface stores no prediction/SE/interval-width/probability column to interpret. Available: %s.",
                        paste(.gs_numeric_cols(df), collapse = ", ")),
                "agrigeostat_error_output")
    out <- do.call(rbind, rows)
  } else if (.gs_is_s7(object, GeoStatVariogram)) {
    no_level("an empirical variogram")
    d <- as.data.frame(object@data)
    out <- do.call(rbind, lapply(seq_len(nrow(d)), function(i) {
      np <- if ("np" %in% names(d)) d$np[i] else NA_real_
      np_invalid <- is.finite(np) && np < 0
      .gs_interp_row(paste0("lag_", i), d$gamma[i],
                     threshold = threshold %||% NA_real_,
                     delta = delta %||% NA_real_,
                     n = if (is.finite(np)) as.integer(np) else NA_integer_,
                     n_missing = as.integer(!is.finite(d$gamma[i])),
                     source = paste0("empirical variogram (",
                                     object@settings$estimator %||% "declared",
                                     "); dist = ", .gs_fmt_num(d$dist[i])),
                     status = if (np_invalid) "invalid_negative_np"
                              else if (is.finite(d$gamma[i])) "ok"
                              else "gamma_na",
                     reading = paste0(
                       "Descriptive, non-causal: empirical semivariance at this lag; pair count (n) shows how much data supports it.",
                       if (!is.finite(np))
                         " Pair count (np) is missing for this lag (counted here, n = NA)."
                       else if (np_invalid)
                         " Stored pair count (np) is negative (invalid, flagged)."
                       else ""))
    }))
  } else if (.gs_is_s7(object, GeoStatFit) &&
             !is.null(object@variogram_fit)) {
    out <- .gs_interpretation(object@variogram_fit, dots)
    return(out)
  }
  if (is.null(out))
    .gs_abort(sprintf("component = \"interpretation\" is not defined for class '%s'. Defined for uncertainty, bootstrap, simulation, CV, compare/auto, variogram (fit), surface and fit objects.",
                      class(object)[1]), "agrigeostat_error_output")
  # The declared rule states the level the rows actually carry:
  # the stored level for stored summaries, the re-summarization
  # level for replicates, or "not applicable" where rows have none.
  rule <- paste0(
    "Declared rule: each row compares the stored estimate/interval ",
    "with the user-declared threshold/delta only (threshold = ",
    if (is.null(threshold)) "not declared" else .gs_fmt_num(threshold),
    "; delta = ",
    if (is.null(delta)) "not declared" else .gs_fmt_num(delta),
    "; direction = ", direction, "; level = ",
    if (is.finite(eff_level)) .gs_pct(eff_level)
    else "not applicable (rows carry no interval level)",
    "). Readings are descriptive and non-causal; an interval crossing ",
    "the threshold is inconclusive; quantities not stored in the ",
    "object (CI/probability/MCSE) are NA, never invented.")
  attr(out, "rule") <- rule
  attr(out, "threshold") <- threshold
  attr(out, "delta") <- delta
  attr(out, "level") <- if (is.finite(eff_level)) eff_level else NULL
  out
}

# Is a declared-rule interpretation defined for this class at all?
# (Used by gs_report() to distinguish "not defined" from a defined
# interpretation that failed for a declared-rule reason.)
.gs_interpretation_defined <- function(object) {
  .gs_is_s7(object, GeoStatUncertainty) ||
    .gs_is_s7(object, GeoStatBootstrap) ||
    .gs_is_s7(object, GeoStatSimulation) ||
    .gs_is_s7(object, GeoStatCV) ||
    .gs_is_s7(object, GeoStatCompare) ||
    .gs_is_s7(object, GeoStatAuto) ||
    .gs_is_s7(object, GeoStatVariogramFit) ||
    .gs_is_s7(object, GeoStatVariogram) ||
    .gs_is_s7(object, GeoStatSurface) ||
    (.gs_is_s7(object, GeoStatFit) && !is.null(object@variogram_fit)) ||
    inherits(object, c("sf", "stars")) ||
    (is.data.frame(object) && all(c("x", "y") %in% names(object)))
}

# Criterion only when the comparison table stores exactly one
# plausible criterion column; otherwise the caller must declare it.
threshold_criterion <- function(d) {
  cand <- intersect(c("rmse", "mae", "crps", "aic", "bic"),
                    names(d))
  if (length(cand) == 1L) cand else NULL
}
