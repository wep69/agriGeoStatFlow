#' Publication-oriented plot and export wrapper
#'
#' Figures are views over stored objects: they never refit, never
#' choose the plotted variable by column order, and draw the stored
#' uncertainty with its source and level in the subtitle/caption.
#' Missing/non-finite values are counted and either shown (x marker
#' / grey, where a marker can be placed) or declared not plotted,
#' never dropped silently. Domain-invalid stored values
#' (probability outside \[0, 1\], negative SE/SD/width) are errors,
#' not missing values. A stored interval/coverage level is never
#' relabelled: a differing `level` is an error. Palettes are colourblind-safe
#' (cividis by default, viridis on request) with shape/linetype
#' redundancy; probability scales are fixed to \[0, 1\], SE scales
#' start at 0, and difference/residual scales diverge around 0.
#'
#' @param object agriGeoStatFlow object.
#' @param type Plot type. Class-aware: surfaces accept
#'   `"prediction"`, `"se"`, `"probability"` (threshold probability;
#'   disambiguate with `threshold =`/`variable =` via `...`),
#'   `"lower"`, `"upper"`, `"interval_width"` or an exact column
#'   name; CV accepts `"observed_predicted"`, `"residuals"`,
#'   `"std_residuals"`, `"calibration"`, `"pit"`; uncertainty/bootstrap/
#'   simulation accept `"interval"`, `"mean"`, `"median"`, `"sd"`,
#'   `"probability"` (replicates only), `"map"` (stored coordinates
#'   only), and a coverage summary accepts only `"coverage"`;
#'   Phase 3B decision/conformal/posterior summaries accept their
#'   stored type (`"exceedance"`, `"ccdf"`, `"expected_loss"`,
#'   `"management_zones"`/`"stability"`, `"posterior_hdi"`,
#'   `"conformal"`) with source and guarantee labelled;
#'   variograms
#'   accept `"variogram"`; compare/auto accept a criterion name.
#'   An unsupported or ambiguous `type` is an error, never ignored.
#' @param file Optional output path. Raster output uses `dpi`;
#'   PDF/SVG remain vector.
#' @param width,height Plot size in inches.
#' @param dpi Raster resolution; default 600.
#' @param ... Declared options: `variable` (exact column),
#'   `threshold`, `direction` (`"le"`/`"gt"`), `level` (stored
#'   level for stored summaries; re-summarization level for
#'   replicates), `units`
#'   (response units), `coord_units` (coordinate/distance units),
#'   `palette` (`"cividis"`/`"viridis"`), `envelope`
#'   (data.frame dist/lower/upper for a variogram), `title`,
#'   `subtitle`, `caption` (appended to the source caption).
#'   Unknown arguments, and declared options that do not apply to
#'   the requested view, are errors.
#' @return A ggplot object when `file` is NULL, otherwise the
#'   normalized file path invisibly.
#' @export
gs_plot <- function(object, type = NULL, file = NULL, width = 7,
                    height = 5, dpi = 600, ...) {
  if (!is.numeric(width) || length(width) != 1L || !is.finite(width) ||
      width <= 0 || !is.numeric(height) || length(height) != 1L ||
      !is.finite(height) || height <= 0)
    .gs_abort("`width` and `height` must be positive finite numbers.",
              "agrigeostat_error_output")
  if (!is.numeric(dpi) || length(dpi) != 1L || !is.finite(dpi) || dpi < 72)
    .gs_abort("`dpi` must be a finite number >= 72.",
              "agrigeostat_error_output")
  dots <- .gs_comm_dots(list(...),
    c("variable", "threshold", "direction", "level", "units",
      "coord_units",
      "palette", "envelope", "title", "subtitle", "caption"),
    "gs_plot()")
  palette <- dots$palette %||% "cividis"
  if (!palette %in% c("cividis", "viridis"))
    .gs_abort("`palette` must be \"cividis\" or \"viridis\" (colourblind-safe).",
              "agrigeostat_error_output")
  dots$palette <- palette
  dots$plot_width <- width
  # `envelope` is a variogram-only declaration; anywhere else it
  # would be silently ignored.
  if (!is.null(dots$envelope) &&
      !(.gs_is_s7(object, GeoStatVariogram) ||
        .gs_is_s7(object, GeoStatVariogramFit)))
    .gs_abort("`envelope` applies only to variogram objects; refusing to ignore it silently.",
              "agrigeostat_error_output")
  if (!is.null(type) && (length(type) != 1L || !is.character(type) ||
                         !nzchar(type)))
    .gs_abort("`type` must be a single non-empty string.",
              "agrigeostat_error_output")

  p <- if (.gs_is_s7(object, GeoStatVariogram) ||
           .gs_is_s7(object, GeoStatVariogramFit)) {
    .gs_plot_variogram(object, type, dots)
  } else if (.gs_is_s7(object, GeoStatCV)) {
    .gs_plot_cv(object, type, dots)
  } else if (.gs_is_s7(object, GeoStatCompare) ||
             (.gs_is_s7(object, GeoStatAuto))) {
    .gs_plot_compare(object, type, dots)
  } else if (.gs_is_s7(object, GeoStatUncertainty) ||
             .gs_is_s7(object, GeoStatBootstrap) ||
             .gs_is_s7(object, GeoStatSimulation)) {
    .gs_plot_uncertainty(object, type, dots)
  } else if (.gs_is_s7(object, GeoStatExplain)) {
    .gs_plot_explain(object, type, dots)
  } else if (.gs_is_s7(object, GeoStatSurface) ||
             .gs_is_s7(object, GeoStatVoxel) ||
             inherits(object, c("sf", "stars")) ||
             (is.data.frame(object) &&
              all(c("x", "y") %in% names(object)))) {
    .gs_plot_surface(object, type, dots)
  } else {
    .gs_abort(sprintf("No supported plot representation is available for class '%s'. Supported: variogram (fit), CV, compare/auto, uncertainty/bootstrap/simulation, explain, surface/sf/stars/x-y data.frame.",
                      class(object)[1]), "agrigeostat_error_output")
  }
  p <- p + ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(plot.title.position = "plot",
                   plot.caption.position = "plot",
                   plot.caption = ggplot2::element_text(hjust = 0),
                   plot.subtitle = ggplot2::element_text(
                     margin = ggplot2::margin(b = 14)))
  if (is.null(file)) return(p)
  if (length(file) != 1L || !nzchar(file))
    .gs_abort("`file` must be a non-empty path.", "agrigeostat_error_output")
  if (!dir.exists(dirname(file)))
    .gs_abort("The plot destination directory does not exist.",
              "agrigeostat_error_output")
  ext <- tolower(tools::file_ext(file))
  if (!ext %in% c("png", "tif", "tiff", "jpg", "jpeg", "pdf", "svg"))
    .gs_abort("Unsupported plot extension. Use png, tif/tiff, jpg/jpeg, pdf, or svg.",
              "agrigeostat_error_output")
  args <- list(filename = file, plot = p, width = width, height = height,
               units = "in")
  if (ext %in% c("png", "tif", "tiff", "jpg", "jpeg")) args$dpi <- dpi
  do.call(ggplot2::ggsave, args)
  invisible(normalizePath(file, mustWork = TRUE))
}

.gs_labs <- function(dots, title, subtitle, caption, x = NULL, y = NULL,
                     fill = NULL, colour = NULL, shape = NULL,
                     size = NULL, linetype = NULL) {
  # Wrap to the declared figure width so subtitles/captions (and
  # the NA counts inside them) are not cut at the panel edge.
  wrap_width <- max(42L, as.integer(floor(
    ((dots$plot_width %||% 7) - 0.5) / 0.082)))
  wrap <- function(txt) paste(vapply(strsplit(txt, "\n", fixed = TRUE)[[1]],
    function(part) paste(strwrap(part, width = wrap_width),
                         collapse = "\n"),
    character(1)), collapse = "\n")
  ggplot2::labs(
    title = dots$title %||% title,
    subtitle = wrap(dots$subtitle %||% subtitle),
    caption = wrap(paste(c(caption, dots$caption), collapse = " ")),
    x = x, y = y, fill = fill, colour = colour, shape = shape,
    size = size, linetype = linetype)
}

.gs_fill_scale <- function(kind, palette, values) {
  if (kind == "probability")
    return(ggplot2::scale_fill_viridis_c(
      option = palette, limits = c(0, 1),
      breaks = c(0, 0.25, 0.5, 0.75, 1), na.value = "grey85"))
  if (kind == "se" || kind == "interval_width") {
    mx <- suppressWarnings(max(values, na.rm = TRUE))
    return(ggplot2::scale_fill_viridis_c(
      option = palette, limits = c(0, if (is.finite(mx) && mx > 0) mx else 1),
      na.value = "grey85"))
  }
  if (kind == "difference") {
    mx <- suppressWarnings(max(abs(values), na.rm = TRUE))
    if (!is.finite(mx) || mx == 0) mx <- 1
    return(ggplot2::scale_fill_gradient2(
      low = "#0072B2", mid = "white", high = "#D55E00",
      midpoint = 0, limits = c(-mx, mx), na.value = "grey85"))
  }
  ggplot2::scale_fill_viridis_c(option = palette, na.value = "grey85")
}

# ---- Map -------------------------------------------------------------
.gs_plot_surface <- function(object, type, dots) {
  sf <- .gs_surface_frame(object)
  if (is.null(sf))
    .gs_abort("Spatial product has no x/y frame to map.",
              "agrigeostat_error_output")
  df <- sf$df
  sel <- .gs_resolve_map_var(df, type, dots, sf$type)
  vals <- if (sel$col == "..width..") df$upper - df$lower
          else as.numeric(df[[sel$col]])
  # Domain-invalid stored values are errors, never censored to the
  # grey of missing values.
  if (sel$kind %in% c("lower", "upper", "interval_width") &&
      all(c("lower", "upper") %in% names(df))) {
    n_bad <- sum(is.finite(df$lower) & is.finite(df$upper) &
                 df$lower > df$upper)
    if (n_bad > 0L)
      .gs_abort(sprintf("%d stored lower/upper pair(s) have lower > upper (negative interval width). Invalid intervals are not missing values; fix the stored object.", n_bad),
                "agrigeostat_error_output")
  }
  .gs_domain_check(vals, sel$kind, "this spatial product")
  # threshold/direction only declare a probability column.
  if (sel$kind != "probability")
    .gs_reject_dots(dots, c("threshold", "direction"),
                    sprintf("a %s map", sel$kind))
  parsed <- .gs_parse_prob_col(sel$col)
  if (sel$kind == "probability") {
    if (!is.null(dots$direction) && !dots$direction %in% c("le", "gt"))
      .gs_abort("`direction` must be \"le\" or \"gt\".",
                "agrigeostat_error_output")
    if (!is.null(dots$threshold) && is.finite(parsed$threshold) &&
        abs(.gs_comm_scalar(dots$threshold, "threshold") -
            parsed$threshold) > 1e-9)
      .gs_abort(sprintf("Declared `threshold = %s` disagrees with the stored probability column \"%s\" (threshold %s); refusing to relabel it.",
                        .gs_fmt_num(dots$threshold), sel$col,
                        .gs_fmt_num(parsed$threshold)),
                "agrigeostat_error_output")
    if (!is.null(dots$direction) && !is.na(parsed$direction) &&
        !identical(dots$direction, parsed$direction))
      .gs_abort(sprintf("Declared `direction = \"%s\"` disagrees with the stored probability column \"%s\"; refusing to relabel it.",
                        dots$direction, sel$col),
                "agrigeostat_error_output")
  }
  units <- .gs_units_label(dots, sf$provenance)
  # Interval level: stored provenance level wins and a differing
  # request errors; a user-declared level is labelled as declared;
  # with neither, no level is invented.
  stored_level <- sf$provenance$level %||% NULL
  is_interval <- sel$kind %in% c("lower", "upper", "interval_width")
  level <- NULL; level_note <- NULL
  if (is_interval) {
    if (!is.null(stored_level)) {
      level <- .gs_check_stored_level(dots$level, stored_level,
                                      "stored interval bounds")
      level_note <- paste0("level ", .gs_pct(level), " (stored)")
    } else if (!is.null(dots$level)) {
      level <- .gs_comm_level(dots$level)
      level_note <- paste0("level ", .gs_pct(level),
                           " (declared by user, not stored in object)")
    } else {
      level_note <- "interval level not stored in object"
    }
  } else {
    .gs_reject_dots(dots, "level", sprintf("a %s map", sel$kind))
  }
  kind_lab <- switch(sel$kind,
    prediction = "Prediction",
    se = "Standard error (conditional on fitted covariance)",
    probability = if (is.finite(parsed$threshold))
      sprintf("P(value %s %s)", if (parsed$direction == "gt") ">" else "<=",
              .gs_fmt_num(parsed$threshold)) else "Threshold probability",
    interval_width = if (!is.null(level))
      sprintf("%s interval width", .gs_pct(level)) else "Interval width",
    lower = if (!is.null(level))
      sprintf("%s interval lower bound", .gs_pct(level))
      else "Interval lower bound",
    upper = if (!is.null(level))
      sprintf("%s interval upper bound", .gs_pct(level))
      else "Interval upper bound",
    sel$col)
  n <- length(vals); n_na <- sum(!is.finite(vals))
  d <- data.frame(x = df$x, y = df$y, value = vals)
  # Regular complete grid -> raster; otherwise points. NA cells are
  # overlaid with an x marker and a legend entry either way.
  ux <- sort(unique(d$x)); uy <- sort(unique(d$y))
  regular <- length(ux) * length(uy) == nrow(d) && length(ux) > 1L &&
    length(uy) > 1L
  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$x, y = .data$y,
                                       fill = .data$value))
  p <- if (regular) p + ggplot2::geom_raster()
       else p + ggplot2::geom_point(shape = 21, size = 2.2,
                                    colour = "grey20", stroke = 0.3)
  if (n_na > 0L) {
    dna <- d[!is.finite(d$value), , drop = FALSE]
    dna$missing <- "Missing (NA)"
    p <- p + ggplot2::geom_point(
      data = dna, ggplot2::aes(x = .data$x, y = .data$y,
                               shape = .data$missing),
      inherit.aes = FALSE, colour = "black", size = 2.4, stroke = 0.7) +
      ggplot2::scale_shape_manual(values = c("Missing (NA)" = 4))
  }
  subtitle <- paste(c(
    paste0("Uncertainty source: ", .gs_source_label(object, sf$provenance),
           if (is_interval) paste0("; ", level_note) else ""),
    .gs_na_note(n, n_na, how = "shown_x_grey"),
    if (!is.null(sf$crs)) paste0("CRS: ", sf$crs),
    paste0("Support: ", sf$support)), collapse = "\n")
  p + .gs_fill_scale(sel$kind, dots$palette, vals) +
    ggplot2::coord_equal() +
    .gs_labs(dots, kind_lab, subtitle,
             .gs_caption(object, sf$provenance,
                         "Palette: cividis/viridis (colourblind-safe); x = missing."),
             x = .gs_axis_lab("x", dots$coord_units),
             y = .gs_axis_lab("y", dots$coord_units),
             fill = .gs_axis_lab(
               switch(sel$kind, se = "SE", prediction = "Prediction",
                      probability = kind_lab,
                      interval_width = "Interval width", sel$col),
               if (sel$kind == "probability") NULL else units),
             shape = NULL)
}

# ---- Variogram -------------------------------------------------------
.gs_plot_variogram <- function(object, type, dots) {
  if (!is.null(type) && type != "variogram")
    .gs_abort(sprintf("Unsupported `type = \"%s\"` for a variogram object. Use \"variogram\" (empirical points, fitted curve and envelope are drawn together, each declared in the subtitle).",
                      type), "agrigeostat_error_output")
  .gs_reject_dots(dots, c("variable", "threshold", "direction", "level"),
                  "a variogram plot")
  fit <- if (.gs_is_s7(object, GeoStatVariogramFit)) object else NULL
  emp <- if (!is.null(fit)) fit@empirical else object
  d <- as.data.frame(emp@data)
  if (!all(c("dist", "gamma") %in% names(d)))
    .gs_abort("Empirical variogram stores no dist/gamma columns.",
              "agrigeostat_error_output")
  if (!"np" %in% names(d)) d$np <- NA_real_
  if (any(is.finite(d$np) & d$np < 0))
    .gs_abort(sprintf("%d stored pair count(s) (np) are negative (invalid, not missing); fix the stored object.",
                      sum(is.finite(d$np) & d$np < 0)),
              "agrigeostat_error_output")
  if (any(is.finite(d$gamma) & d$gamma < 0))
    .gs_abort(sprintf("%d stored semivariance value(s) (gamma) are negative (invalid, not missing); fix the stored object.",
                      sum(is.finite(d$gamma) & d$gamma < 0)),
              "agrigeostat_error_output")
  d$direction <- if ("dir.hor" %in% names(d) &&
                     length(unique(d$dir.hor)) > 1L)
    factor(d$dir.hor) else factor("isotropic/declared")
  n <- nrow(d)
  n_na <- sum(!is.finite(d$gamma) | !is.finite(d$dist))
  n_np_na <- sum(is.finite(d$gamma) & is.finite(d$dist) &
                 !is.finite(d$np))
  env <- .gs_envelope_frame(object, dots)
  if (is.null(env) && all(c("lower", "upper") %in% names(d)))
    env <- data.frame(dist = d$dist, lower = d$lower, upper = d$upper)
  n_env_na <- 0L
  if (!is.null(env)) {
    n_env_na <- sum(!is.finite(env$dist) | !is.finite(env$lower) |
                    !is.finite(env$upper))
    n_env_bad <- sum(is.finite(env$lower) & is.finite(env$upper) &
                     env$lower > env$upper)
    if (n_env_bad > 0L)
      .gs_abort(sprintf("%d stored envelope row(s) have lower > upper (invalid, not missing); fix the stored envelope.", n_env_bad),
                "agrigeostat_error_output")
  }
  units <- .gs_units_label(dots, NULL)
  coord_units <- dots$coord_units %||% emp@settings$coord_units
  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$dist, y = .data$gamma))
  if (!is.null(env)) {
    env$series <- "Envelope (stored)"
    p <- p + ggplot2::geom_ribbon(
      data = env, ggplot2::aes(x = .data$dist, ymin = .data$lower,
                               ymax = .data$upper, fill = .data$series),
      inherit.aes = FALSE, alpha = 0.25) +
      ggplot2::scale_fill_manual(values = c("Envelope (stored)" = "#0072B2"))
  }
  status <- "empirical only (no fitted model stored)"
  curve_note <- NULL
  if (!is.null(fit)) {
    maxd <- suppressWarnings(max(d$dist, na.rm = TRUE))
    ln <- NULL
    if (inherits(fit@backend_fit, "variogramModel") &&
        requireNamespace("gstat", quietly = TRUE))
      ln <- tryCatch(as.data.frame(
        gstat::variogramLine(fit@backend_fit, maxdist = maxd, n = 200)),
        error = function(e) NULL)
    if (is.null(ln)) ln <- .gs_vgm_curve(as.data.frame(fit@model), maxd)
    model <- as.data.frame(fit@model)
    if (!is.null(ln)) {
      ln$series <- "Fitted model"
      p <- p + ggplot2::geom_line(
        data = ln, ggplot2::aes(x = .data$dist, y = .data$gamma,
                                linetype = .data$series),
        inherit.aes = FALSE, colour = "#D55E00", linewidth = 0.9) +
        ggplot2::scale_linetype_manual(values = c("Fitted model" = "solid"))
    } else {
      # Never omit the fitted curve silently: name the families the
      # manual curve cannot draw and warn programmatically too.
      fams <- paste(as.character(model$model), collapse = "+")
      curve_note <- sprintf(
        "WARNING: fitted curve NOT drawn for model %s (family outside Nug/Sph/Exp/Gau/Lin or invalid parameters, and no usable backend fit stored); empirical points only.",
        fams)
      .gs_warn(curve_note, "agrigeostat_warning_output")
    }
    status <- sprintf("fit status: %s; model: %s; total sill: %s; SSErr: %s",
                      fit@diagnostics$status %||% "unknown",
                      paste(as.character(model$model), collapse = "+"),
                      .gs_fmt_num(sum(model$psill[is.finite(model$psill)])),
                      .gs_fmt_num(fit@diagnostics$sserr %||% NA_real_))
  }
  # Points with a missing pair count keep a fixed-size x marker at
  # their stored gamma (size = NA would make ggplot drop them).
  d_np <- d[is.finite(d$gamma) & is.finite(d$dist) & is.finite(d$np), ,
            drop = FALSE]
  d_np_na <- d[is.finite(d$gamma) & is.finite(d$dist) & !is.finite(d$np), ,
               drop = FALSE]
  p <- p + ggplot2::geom_point(
    data = d_np,
    ggplot2::aes(size = .data$np, shape = .data$direction),
    colour = "grey15", fill = "#56B4E9", stroke = 0.5) +
    ggplot2::scale_size_continuous(range = c(1.6, 6)) +
    ggplot2::scale_shape_manual(
      values = stats::setNames(rep(c(21, 24, 22, 23, 25),
                                   length.out = nlevels(d$direction)),
                               levels(d$direction)))
  if (nrow(d_np_na))
    p <- p + ggplot2::geom_point(
      data = d_np_na, ggplot2::aes(x = .data$dist, y = .data$gamma),
      inherit.aes = FALSE, shape = 4, colour = "black", size = 3,
      stroke = 0.8)
  if (n_na > 0L) {
    dna <- d[!is.finite(d$gamma) & is.finite(d$dist), , drop = FALSE]
    if (nrow(dna)) {
      dna$gamma <- 0
      p <- p + ggplot2::geom_point(
        data = dna, ggplot2::aes(x = .data$dist, y = .data$gamma),
        inherit.aes = FALSE, shape = 4, colour = "black", size = 3)
    }
  }
  subtitle <- paste(c(
    paste0("Response: ", emp@response %||% "declared",
           "; estimator: ", emp@settings$estimator %||% "declared",
           "; ", status),
    curve_note,
    .gs_na_note(n, n_na, "lags", how = "counted_not_plotted"),
    if (n_np_na > 0L) sprintf(
      "missing pair count (np) = %d (shown as x at stored gamma, fixed size, counted)",
      n_np_na),
    if (is.null(env))
      "No simulation envelope stored; point size = number of pairs (np). Declare envelope in gs_fit_variogram() to calculate one."
    else {
      em <- if (!is.null(fit)) fit@diagnostics$envelope_meta else NULL
      lab <- if (!is.null(em))
        sprintf("Ribbon = calculated %s pointwise envelope (%s, estimator %s, nsim %d; not simultaneous)",
                em$method, .gs_pct(em$level), em$estimator, em$nsim)
      else "Ribbon = stored envelope"
      if (n_env_na > 0L)
        sprintf("%s (%d envelope row(s) missing/non-finite, counted; ribbon breaks there); point size = number of pairs (np)",
                lab, n_env_na)
      else paste0(lab, "; point size = number of pairs (np)")
    }),
    collapse = "\n")
  p + ggplot2::expand_limits(y = 0) +
    .gs_labs(dots, "Variogram", subtitle,
             .gs_caption(object, NULL,
                         "Empirical points are stored values; fitted line is the stored model; x = missing gamma or missing np."),
             x = .gs_axis_lab("Distance", coord_units),
             y = .gs_axis_lab("Semivariance",
                              if (is.null(units)) NULL else paste0(units, "^2")),
             size = "Pairs (np)", shape = "Direction",
             fill = NULL, linetype = NULL)
}

# ---- CV --------------------------------------------------------------
.gs_plot_cv <- function(object, type, dots) {
  tp <- type %||% "observed_predicted"
  if (tp == "prediction") tp <- "observed_predicted"
  if (!tp %in% c("observed_predicted", "residuals", "std_residuals",
                 "calibration", "coverage", "pit"))
    .gs_abort(sprintf("Unsupported `type = \"%s\"` for GeoStatCV. Use \"observed_predicted\", \"residuals\", \"std_residuals\", \"calibration\" or \"pit\".",
                      tp), "agrigeostat_error_output")
  .gs_reject_dots(dots, c("variable", "threshold", "direction"),
                  "a cross-validation plot")
  if (tp %in% c("calibration", "coverage", "pit"))
    .gs_reject_dots(dots, "level",
                    "a calibration/PIT plot (all nominal levels are shown)")
  d <- as.data.frame(object@predictions)
  if (!all(c("observed", "predicted") %in% names(d)))
    .gs_abort("CV object stores no observed/predicted columns to plot.",
              "agrigeostat_error_output")
  level <- .gs_comm_level(dots$level, 0.95)
  z <- stats::qnorm(1 - (1 - level) / 2)
  units <- .gs_units_label(dots, object@metadata)
  n <- nrow(d)
  if ("se" %in% names(d)) .gs_domain_check(d$se, "se", "this CV object")
  has_se <- "se" %in% names(d) && any(is.finite(d$se))
  # Rows that can be placed but have no usable SE get no bar; that
  # count is declared separately from missing observed/predicted.
  usable_se <- if ("se" %in% names(d)) is.finite(d$se) & d$se > 0
               else rep(FALSE, n)
  scheme <- object@metadata$scheme %||% object@metadata$estimand %||%
    "declared scheme"
  if (tp == "pit") {
    pit <- if ("pit" %in% names(d)) d$pit
           else if (has_se) .gs_pit_gaussian(d$observed, d$predicted, d$se)
           else NULL
    if (is.null(pit) || !any(is.finite(pit)))
      .gs_abort("PIT plot needs stored PIT values or prediction SE in the CV object; none is stored.",
                "agrigeostat_error_output")
    if (any(is.finite(pit) & (pit < 0 | pit > 1)))
      .gs_abort("Stored PIT values lie outside [0, 1] (invalid, not missing); fix the stored object.",
                "agrigeostat_error_output")
    pd <- data.frame(pit = pit[is.finite(pit)])
    ps <- .gs_pit_summary(pd$pit)
    return(ggplot2::ggplot(pd, ggplot2::aes(x = .data$pit)) +
      ggplot2::geom_histogram(breaks = seq(0, 1, by = 0.1),
                              fill = "#56B4E9", colour = "grey20") +
      ggplot2::geom_hline(yintercept = nrow(pd) / 10,
                          linetype = "dashed", colour = "#D55E00") +
      ggplot2::scale_x_continuous(limits = c(0, 1),
                                  breaks = seq(0, 1, by = 0.2)) +
      .gs_labs(dots, "PIT histogram (cross-validation)",
        paste0("Uncertainty source: ", .gs_source_label(object),
               "; scheme: ", scheme,
               if (!is.null(object@metadata$estimand_type))
                 paste0("; estimand: ",
                        object@metadata$estimand_type) else "",
               "\nDashed line = uniform expectation; PIT mean = ",
               .gs_fmt_num(ps$pit_mean), " (target 0.5), SD = ",
               .gs_fmt_num(ps$pit_sd), " (target ",
               .gs_fmt_num(1 / sqrt(12)), "), KS = ",
               .gs_fmt_num(ps$pit_ks),
               " (descriptive)\n",
               .gs_na_note(n, n - nrow(pd), "rows without PIT",
                           how = "counted_excluded")),
        .gs_caption(object, object@metadata,
                    "U-shape = overconfident; dome = underconfident; slope = bias."),
        x = "PIT = F(observed)", y = "Held-out rows"))
  }
  if (tp %in% c("calibration", "coverage")) {
    if (!has_se)
      .gs_abort("Calibration needs stored prediction SE in the CV object; none is stored.",
                "agrigeostat_error_output")
    ok <- is.finite(d$observed) & is.finite(d$predicted) & usable_se
    if (!any(ok))
      .gs_abort("Calibration has no held-out row with finite observed/predicted and usable (positive) SE.",
                "agrigeostat_error_output")
    cal <- object@metadata$calibration
    if (!is.null(cal) && is.data.frame(cal) && nrow(cal)) {
      cd <- data.frame(nominal = cal$level, empirical = cal$coverage,
                       lower = pmax(0, cal$coverage -
                                      1.96 * cal$mcse_coverage),
                       upper = pmin(1, cal$coverage +
                                      1.96 * cal$mcse_coverage),
                       series = "Empirical coverage")
      cal_note <- "stored calibration table; bars = +/- 1.96 binomial MCSE (fold correlation ignored)"
    } else {
      nominal <- seq(0.1, 0.95, by = 0.05)
      empirical <- vapply(nominal, function(lv)
        mean(abs(d$predicted[ok] - d$observed[ok]) <=
               stats::qnorm(1 - (1 - lv) / 2) * d$se[ok]), numeric(1))
      mcse <- sqrt(empirical * (1 - empirical) / sum(ok))
      cd <- data.frame(nominal = nominal, empirical = empirical,
                       lower = pmax(0, empirical - 1.96 * mcse),
                       upper = pmin(1, empirical + 1.96 * mcse),
                       series = "Empirical coverage")
      cal_note <- "recomputed from stored SE; bars = +/- 1.96 binomial MCSE (fold correlation ignored)"
    }
    estimand_note <- if (!is.null(object@metadata$estimand_type))
      paste0("; estimand: ", object@metadata$estimand_type) else ""
    nn_note <- if ("nn_dist" %in% names(d) &&
                   any(is.finite(d$nn_dist)))
      sprintf("; median train-test NN distance = %s",
              .gs_fmt_num(stats::median(d$nn_dist, na.rm = TRUE)))
      else ""
    return(ggplot2::ggplot(cd, ggplot2::aes(x = .data$nominal,
                                            y = .data$empirical)) +
      ggplot2::geom_abline(slope = 1, intercept = 0, linetype = "dashed",
                           colour = "grey40") +
      ggplot2::geom_errorbar(ggplot2::aes(ymin = .data$lower,
                                          ymax = .data$upper),
                             width = 0.015, colour = "#0072B2") +
      ggplot2::geom_line(colour = "#0072B2", linewidth = 0.9) +
      ggplot2::geom_point(ggplot2::aes(shape = .data$series),
                          size = 2.6, colour = "#0072B2") +
      ggplot2::scale_shape_manual(values = c("Empirical coverage" = 16)) +
      ggplot2::coord_fixed(xlim = c(0, 1), ylim = c(0, 1)) +
      .gs_labs(dots, "Interval calibration (cross-validation)",
        paste0("Uncertainty source: ", .gs_source_label(object),
               "; scheme: ", scheme, estimand_note, nn_note, "\n",
               cal_note, "\n",
               .gs_na_note(n, n - sum(ok),
                           "rows without usable SE",
                           how = "counted_excluded")),
        .gs_caption(object, object@metadata,
                    "Dashed line = nominal coverage; points below it are overconfident."),
        x = "Nominal level", y = "Empirical coverage", shape = NULL))
  }
  n_na <- sum(!is.finite(d$observed) | !is.finite(d$predicted))
  placeable <- is.finite(d$observed) & is.finite(d$predicted)
  n_no_bar <- sum(placeable & !usable_se)
  bar_note <- if (!has_se)
      "no SE stored, so no interval bars are drawn"
    else if (n_no_bar > 0L) sprintf(
      "%d placeable row(s) have no usable SE (missing/zero), so no bar is drawn for them (counted)",
      n_no_bar)
    else NULL
  if (tp == "observed_predicted") {
    lim <- range(c(d$observed, d$predicted,
                   if (has_se) c(d$predicted - z * d$se,
                                 d$predicted + z * d$se)),
                 na.rm = TRUE, finite = TRUE)
    d$lower <- if (has_se) d$predicted - z * d$se else NA_real_
    d$upper <- if (has_se) d$predicted + z * d$se else NA_real_
    p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$observed,
                                         y = .data$predicted))
    if (has_se)
      p <- p + ggplot2::geom_errorbar(
        ggplot2::aes(ymin = .data$lower, ymax = .data$upper),
        width = 0, colour = "#0072B2", alpha = 0.55)
    p <- p + ggplot2::geom_abline(slope = 1, intercept = 0,
                                  linetype = "dashed", colour = "grey40") +
      ggplot2::geom_point(shape = 21, size = 2.4, fill = "#56B4E9",
                          colour = "grey15")
    return(p + ggplot2::coord_fixed(xlim = lim, ylim = lim) +
      .gs_labs(dots, "Observed vs predicted (cross-validation)",
        paste(c(
          paste0("Uncertainty source: ", .gs_source_label(object)),
          paste0("Scheme: ", scheme,
                 if (has_se) sprintf("; bars = %s interval (predicted +/- %.2f SE)",
                                     .gs_pct(level), z) else ""),
          bar_note,
          .gs_na_note(n, n_na, "held-out rows")), collapse = "\n"),
        .gs_caption(object, object@metadata,
                    "Dashed line = 1:1; common equal limits."),
        x = .gs_axis_lab("Observed", units),
        y = .gs_axis_lab("Predicted", units)))
  }
  # residuals / std_residuals
  if (tp == "std_residuals") {
    if (!"std_error" %in% names(d) || !any(is.finite(d$std_error)))
      .gs_abort("Standardized residuals need stored `std_error`; none is stored.",
                "agrigeostat_error_output")
    d$value <- d$std_error; ylab <- "Standardized error ((predicted-observed)/SE)"
    band <- z
  } else {
    d$value <- if ("error" %in% names(d)) d$error
               else d$predicted - d$observed
    ylab <- .gs_axis_lab("Prediction error (predicted - observed)", units)
    band <- NULL
  }
  n_na <- sum(!is.finite(d$predicted) | !is.finite(d$value))
  placeable <- is.finite(d$predicted) & is.finite(d$value)
  n_no_bar <- sum(placeable & !usable_se)
  bar_note <- if (tp == "residuals" && !has_se)
      "no SE stored, so no uncertainty band is drawn"
    else if (tp == "residuals" && n_no_bar > 0L) sprintf(
      "%d placeable row(s) have no usable SE (missing/zero), so no bar is drawn for them (counted)",
      n_no_bar)
    else NULL
  if (tp == "residuals" && has_se) {
    d$lower <- -z * d$se; d$upper <- z * d$se
  }
  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$predicted,
                                       y = .data$value))
  if (tp == "residuals" && has_se) {
    p <- p + ggplot2::geom_errorbar(
      ggplot2::aes(ymin = .data$lower, ymax = .data$upper),
      width = 0, colour = "#0072B2", alpha = 0.45)
  }
  if (!is.null(band))
    p <- p + ggplot2::geom_hline(yintercept = c(-band, band),
                                 linetype = "dotted", colour = "#D55E00")
  p + ggplot2::geom_hline(yintercept = 0, linetype = "dashed",
                          colour = "grey40") +
    ggplot2::geom_point(shape = 21, size = 2.4, fill = "#56B4E9",
                        colour = "grey15") +
    .gs_labs(dots, if (tp == "std_residuals")
               "Standardized residuals (cross-validation)"
             else "Residuals (cross-validation)",
      paste(c(
        paste0("Uncertainty source: ", .gs_source_label(object)),
        paste0("Scheme: ", scheme,
               if (tp == "residuals" && has_se)
                 sprintf("; bars = +/- %.2f SE (%s)", z, .gs_pct(level))
               else if (tp == "std_residuals")
                 sprintf("; dotted lines = +/- %.2f (%s)", z, .gs_pct(level))
               else ""),
        bar_note,
        .gs_na_note(n, n_na, "held-out rows")), collapse = "\n"),
      .gs_caption(object, object@metadata),
      x = .gs_axis_lab("Predicted", units), y = ylab)
}

# ---- Compare ---------------------------------------------------------
.gs_plot_compare <- function(object, type, dots) {
  .gs_reject_dots(dots, c("threshold", "direction", "level"),
                  "a comparison plot")
  if (!is.null(type) && !is.null(dots$variable) &&
      !identical(type, dots$variable))
    .gs_abort("`type` and `variable` declare different criteria; declare one.",
              "agrigeostat_error_output")
  d <- .gs_compare_table(object)
  crit <- type %||% dots$variable %||%
    (if (.gs_is_s7(object, GeoStatCompare) && length(object@criterion))
       object@criterion else NULL) %||% threshold_criterion(d)
  if (is.null(crit) || length(crit) != 1L || !crit %in% names(d) ||
      !is.numeric(d[[crit]]))
    .gs_abort(sprintf("Declare the criterion to plot with `type = \"<criterion>\"`; numeric columns are %s. Column order is never used.",
                      paste(.gs_numeric_cols(d, character()),
                            collapse = ", ")),
              "agrigeostat_error_output")
  vals <- as.numeric(d[[crit]])
  n_invalid <- sum(.gs_criterion_invalid(crit, vals))
  if (n_invalid > 0L)
    .gs_abort(sprintf("%d stored %s value(s) lie outside their domain (invalid, not missing); fix the stored comparison table.", n_invalid, crit),
              "agrigeostat_error_output")
  id <- if ("candidate_id" %in% names(d)) "candidate_id"
        else if ("model" %in% names(d)) "model" else names(d)[1]
  dd <- data.frame(id = factor(as.character(d[[id]]),
                               levels = as.character(d[[id]])),
                   value = vals)
  has_unc <- all(c("uncertainty_criterion", "criterion_lower",
                   "criterion_upper") %in% names(d)) &&
    all(d$uncertainty_criterion == crit) &&
    any(is.finite(d$criterion_lower) & is.finite(d$criterion_upper))
  if (has_unc) {
    dd$lower <- d$criterion_lower; dd$upper <- d$criterion_upper
  }
  n_na <- sum(!is.finite(dd$value))
  spec <- .gs_criterion_spec(crit)
  p <- ggplot2::ggplot(dd, ggplot2::aes(x = .data$id, y = .data$value)) +
    ggplot2::geom_col(fill = "#56B4E9", colour = "grey20", width = 0.65)
  if (has_unc)
    p <- p + ggplot2::geom_errorbar(
      ggplot2::aes(ymin = .data$lower, ymax = .data$upper),
      width = 0.25, colour = "#D55E00", linewidth = 0.8)
  if (n_na > 0L) {
    dna <- dd[!is.finite(dd$value), , drop = FALSE]
    dna$value <- 0; dna$missing <- "Missing / failed (NA)"
    p <- p + ggplot2::geom_point(
      data = dna, ggplot2::aes(x = .data$id, y = .data$value,
                               shape = .data$missing),
      inherit.aes = FALSE, colour = "black", size = 3.2, stroke = 0.8) +
      ggplot2::scale_shape_manual(values = c("Missing / failed (NA)" = 4))
  }
  p + ggplot2::coord_flip() +
    .gs_labs(dots, paste0("Model comparison: ", crit),
      paste0(if (!is.null(spec))
               paste0(toupper(substr(spec$label, 1, 1)),
                      substr(spec$label, 2, nchar(spec$label)), ". ")
             else
               "Direction of improvement is not declared for this criterion. ",
             if (has_unc)
               "Bars = fold-cluster bootstrap criterion intervals (selection bias of the winner not removed).\n"
             else
               "No criterion uncertainty is stored, so bar differences are not significance statements.\n",
             .gs_na_note(nrow(dd), n_na, "candidates",
                         how = "shown_x_grey")),
      .gs_caption(object, NULL,
                  "Stored order retained; x = failed/missing candidate."),
      x = NULL, y = crit, shape = NULL)
}

# ---- Uncertainty / bootstrap / simulation ----------------------------
.gs_unc_coords <- function(object, sm) {
  if (all(c("x", "y") %in% names(sm)))
    return(data.frame(x = sm$x, y = sm$y))
  dat <- if (.gs_is_s7(object, GeoStatSimulation)) object@data else NULL
  if (inherits(dat, "sf") && requireNamespace("sf", quietly = TRUE)) {
    xy <- tryCatch(sf::st_coordinates(dat), error = function(e) NULL)
    if (!is.null(xy) && nrow(xy) == nrow(sm))
      return(data.frame(x = xy[, 1], y = xy[, 2]))
  }
  if (inherits(dat, "stars")) {
    df <- as.data.frame(dat, xy = TRUE)
    if (nrow(df) == nrow(sm) && all(c("x", "y") %in% names(df)))
      return(data.frame(x = df$x, y = df$y))
  }
  if (is.data.frame(dat) && all(c("x", "y") %in% names(dat)) &&
      nrow(dat) == nrow(sm))
    return(data.frame(x = dat$x, y = dat$y))
  NULL
}

.gs_plot_uncertainty <- function(object, type, dots) {
  src <- .gs_source_label(object)
  units <- .gs_units_label(dots,
    if (.gs_is_s7(object, GeoStatUncertainty)) object@metadata else NULL)
  .gs_reject_dots(dots, "variable", "an uncertainty plot")
  failures_note <- if (.gs_is_s7(object, GeoStatBootstrap) &&
                       !is.null(object@metadata$n_failed))
    sprintf("bootstrap refits failed: %d of %d (counted, excluded)",
            object@metadata$n_failed,
            object@metadata$requested_n %||% object@n)
  stored_type <- if (.gs_is_s7(object, GeoStatUncertainty)) object@type
                 else NULL

  # ---- Calibration summary: coverage by level, or PIT histogram.
  if (identical(stored_type, "calibration")) {
    if (!is.null(type) && !type %in% c("coverage", "calibration", "pit"))
      .gs_abort(sprintf("Unsupported `type = \"%s\"` for a calibration uncertainty object. Use \"calibration\" or \"pit\".",
                        type), "agrigeostat_error_output")
    .gs_reject_dots(dots, c("threshold", "direction", "level"),
                    "a calibration plot (stored levels are shown)")
    if (identical(type, "pit")) {
      pit <- object@metadata$pit
      if (is.null(pit) || !any(is.finite(pit)))
        .gs_abort("Calibration object stores no PIT values to plot.",
                  "agrigeostat_error_output")
      pd <- data.frame(pit = pit[is.finite(pit)])
      ps <- .gs_pit_summary(pd$pit)
      return(ggplot2::ggplot(pd, ggplot2::aes(x = .data$pit)) +
        ggplot2::geom_histogram(breaks = seq(0, 1, by = 0.1),
                                fill = "#56B4E9", colour = "grey20") +
        ggplot2::geom_hline(yintercept = nrow(pd) / 10,
                            linetype = "dashed", colour = "#D55E00") +
        ggplot2::scale_x_continuous(limits = c(0, 1),
                                    breaks = seq(0, 1, by = 0.2)) +
        .gs_labs(dots, "PIT histogram (calibration)",
          paste0("Uncertainty source: ", src,
                 "\nDashed line = uniform expectation; PIT mean = ",
                 .gs_fmt_num(ps$pit_mean), ", SD = ",
                 .gs_fmt_num(ps$pit_sd), ", KS = ",
                 .gs_fmt_num(ps$pit_ks), " (descriptive)\n",
                 .gs_na_note(length(pit), length(pit) - nrow(pd),
                             "locations without PIT",
                             how = "counted_excluded")),
          .gs_caption(object, object@metadata),
          x = "PIT = F(truth)", y = "Locations"))
    }
    d <- as.data.frame(object@data)
    cd <- data.frame(nominal = d$level, empirical = d$coverage,
                     lower = pmax(0, d$coverage - 1.96 * d$mcse_coverage),
                     upper = pmin(1, d$coverage + 1.96 * d$mcse_coverage),
                     series = "Empirical coverage")
    cs <- object@metadata$calibration_summary
    return(ggplot2::ggplot(cd, ggplot2::aes(x = .data$nominal,
                                            y = .data$empirical)) +
      ggplot2::geom_abline(slope = 1, intercept = 0, linetype = "dashed",
                           colour = "grey40") +
      ggplot2::geom_errorbar(ggplot2::aes(ymin = .data$lower,
                                          ymax = .data$upper),
                             width = 0.015, colour = "#0072B2") +
      ggplot2::geom_line(colour = "#0072B2", linewidth = 0.9) +
      ggplot2::geom_point(ggplot2::aes(shape = .data$series),
                          size = 2.6, colour = "#0072B2") +
      ggplot2::scale_shape_manual(values = c("Empirical coverage" = 16)) +
      ggplot2::coord_fixed(xlim = c(0, 1), ylim = c(0, 1)) +
      .gs_labs(dots, "Interval calibration",
        paste0("Uncertainty source: ", src,
               "; bars = +/- 1.96 binomial MCSE\n",
               if (!is.null(cs))
                 sprintf("Ensemble CRPS = %s (MCSE %s); PIT mean = %s, KS = %s",
                         .gs_fmt_num(cs$crps), .gs_fmt_num(cs$mcse_crps),
                         .gs_fmt_num(cs$pit_mean),
                         .gs_fmt_num(cs$pit_ks)) else ""),
        .gs_caption(object, object@metadata,
                    "Dashed line = nominal coverage; points below it are overconfident."),
        x = "Nominal level", y = "Empirical coverage", shape = NULL))
  }

  # ---- Coverage summary: only a coverage plot is defined. Any
  # other type would treat the one-row summary as replicates.
  if (identical(stored_type, "coverage")) {
    if (!is.null(type) && !type %in% c("coverage", "calibration", "pit"))
      .gs_abort(sprintf("Unsupported `type = \"%s\"` for a coverage uncertainty object. Use \"coverage\"; the stored one-row coverage summary is not a replicate matrix and cannot be drawn as %s.",
                        type, type), "agrigeostat_error_output")
    .gs_reject_dots(dots, c("threshold", "direction"),
                    "a coverage plot (declare threshold in gs_table(component = \"interpretation\"))")
    if (identical(type, "pit")) {
      pit <- object@metadata$pit
      if (is.null(pit) || !any(is.finite(pit)))
        .gs_abort("Coverage object stores no PIT values; recompute with gs_uncertainty(type = 'calibration', truth = ).",
                  "agrigeostat_error_output")
      pd <- data.frame(pit = pit[is.finite(pit)])
      return(ggplot2::ggplot(pd, ggplot2::aes(x = .data$pit)) +
        ggplot2::geom_histogram(breaks = seq(0, 1, by = 0.1),
                                fill = "#56B4E9", colour = "grey20") +
        ggplot2::geom_hline(yintercept = nrow(pd) / 10,
                            linetype = "dashed", colour = "#D55E00") +
        ggplot2::scale_x_continuous(limits = c(0, 1),
                                    breaks = seq(0, 1, by = 0.2)) +
        .gs_labs(dots, "PIT histogram (coverage)",
          paste0("Uncertainty source: ", src, "\n",
                 .gs_na_note(length(pit), length(pit) - nrow(pd),
                             "locations without PIT",
                             how = "counted_excluded")),
          .gs_caption(object, object@metadata),
          x = "PIT = F(truth)", y = "Locations"))
    }
    lvl <- .gs_check_stored_level(dots$level, object@level,
                                  "coverage summary")
    d <- as.data.frame(object@data)
    if (!all(c("coverage", "mcse_coverage", "n_used", "n_missing") %in%
             names(d)) || !nrow(d))
      .gs_abort("Coverage object stores no coverage/mcse_coverage/n_used/n_missing summary to plot.",
                "agrigeostat_error_output")
    cov <- d$coverage[1]; mcse <- d$mcse_coverage[1]
    if (is.finite(cov) && (cov < 0 || cov > 1))
      .gs_abort(sprintf("Stored coverage = %s lies outside [0, 1] (invalid, not missing); fix the stored object.", .gs_fmt_num(cov)),
                "agrigeostat_error_output")
    if (is.finite(mcse) && mcse < 0)
      .gs_abort("Stored mcse_coverage is negative (invalid, not missing); fix the stored object.",
                "agrigeostat_error_output")
    lo <- if (is.finite(cov) && is.finite(mcse))
      max(0, cov - 1.96 * mcse) else NA_real_
    hi <- if (is.finite(cov) && is.finite(mcse))
      min(1, cov + 1.96 * mcse) else NA_real_
    cd <- data.frame(nominal = lvl, empirical = cov,
                     lower = lo, upper = hi, series = "Empirical coverage")
    return(ggplot2::ggplot(cd, ggplot2::aes(x = .data$nominal,
                                            y = .data$empirical)) +
      ggplot2::geom_abline(slope = 1, intercept = 0, linetype = "dashed",
                           colour = "grey40") +
      ggplot2::geom_errorbar(ggplot2::aes(ymin = .data$lower,
                                          ymax = .data$upper),
                             width = 0.02, colour = "#0072B2") +
      ggplot2::geom_point(ggplot2::aes(shape = .data$series),
                          size = 3, colour = "#0072B2") +
      ggplot2::scale_shape_manual(values = c("Empirical coverage" = 16)) +
      ggplot2::coord_fixed(xlim = c(0, 1), ylim = c(0, 1)) +
      .gs_labs(dots, "Empirical coverage",
        paste0("Uncertainty source: ", src, "; nominal level ",
               .gs_pct(lvl), "; bar = +/- 1.96 MCSE (",
               .gs_fmt_num(mcse), ")\n",
               sprintf("n_used = %d; n_missing = %d (counted)",
                       d$n_used[1], d$n_missing[1])),
        .gs_caption(object, object@metadata),
        x = "Nominal level", y = "Empirical coverage", shape = NULL))
  }

  # ---- SE summary: only the SE map is defined.
  if (identical(stored_type, "se")) {
    if (!is.null(type) && !type %in% c("se", "map"))
      .gs_abort(sprintf("Unsupported `type = \"%s\"` for an SE uncertainty object. Use \"se\".",
                        type), "agrigeostat_error_output")
    .gs_reject_dots(dots, c("threshold", "direction", "level"),
                    "an SE map (SE carries no interval level)")
    return(.gs_plot_surface(object@data, "se", dots))
  }
  # ---- Phase 3B decision / conformal / posterior products.
  if (!is.null(stored_type) && stored_type %in%
      c("exceedance", "ccdf", "expected_loss", "management_zones",
        "posterior_hdi", "conformal")) {
    allowed_types <- switch(stored_type,
      exceedance = c("exceedance", "probability"),
      ccdf = c("ccdf"),
      expected_loss = c("expected_loss", "loss"),
      management_zones = c("management_zones", "zones", "stability"),
      posterior_hdi = c("posterior_hdi", "interval", "hdi"),
      conformal = c("conformal", "interval"))
    if (!is.null(type) && !type %in% allowed_types)
      .gs_abort(sprintf(
        "Unsupported `type = \"%s\"` for a %s uncertainty object. Use %s; the stored product is not redrawn as a different quantity.",
        type, stored_type,
        paste(sprintf("\"%s\"", allowed_types), collapse = " or ")),
        "agrigeostat_error_output")
    .gs_reject_dots(dots, c("threshold", "direction"),
                    sprintf("a stored %s plot (threshold/direction are stored in the product)", stored_type))
    if (stored_type %in% c("posterior_hdi", "conformal", "ccdf") &&
        is.finite(object@level))
      .gs_check_stored_level(dots$level, object@level,
                             paste0(stored_type, " summary"))
    else
      .gs_reject_dots(dots, "level",
                      sprintf("a %s plot (no interval level is stored)", stored_type))
    d <- as.data.frame(object@data)
    meta <- object@metadata
    if (stored_type == "exceedance") {
      return(ggplot2::ggplot(d, ggplot2::aes(x = .data$location,
                                             y = .data$probability)) +
        ggplot2::geom_line(colour = "#0072B2", linewidth = 0.8) +
        ggplot2::geom_point(shape = 21, size = 2.2, fill = "#56B4E9",
                            colour = "grey15") +
        ggplot2::scale_y_continuous(limits = c(0, 1),
          breaks = c(0, 0.25, 0.5, 0.75, 1)) +
        .gs_labs(dots, sprintf("P(value %s %s) by location",
            if (identical(meta$direction, "gt")) ">" else "<=",
            .gs_fmt_num(meta$threshold)),
          paste0("Uncertainty source: ", src, " (",
                 gsub("_", " ", meta$probability_type),
                 ")\n", .gs_na_note(nrow(d),
                   sum(!is.finite(d$probability)), "locations")),
          .gs_caption(object, meta), x = "Location index",
          y = "Probability"))
    }
    if (stored_type == "ccdf") {
      return(ggplot2::ggplot(d, ggplot2::aes(
          x = .data$threshold, y = .data$prob_block_mean_gt)) +
        ggplot2::geom_line(colour = "#0072B2", linewidth = 0.9) +
        ggplot2::geom_point(shape = 21, size = 2.2, fill = "#56B4E9",
                            colour = "grey15") +
        ggplot2::scale_y_continuous(limits = c(0, 1),
          breaks = c(0, 0.25, 0.5, 0.75, 1)) +
        .gs_labs(dots, "Block/field mean ccdf",
          paste0("Uncertainty source: ", src, " (joint ",
                 gsub("_", " ", meta$probability_type),
                 "); weights: ", meta$weights_status,
                 "\nP(block mean > t) from per-replicate weighted means"),
          .gs_caption(object, meta),
          x = .gs_axis_lab("Threshold t", units),
          y = "P(block mean > t)"))
    }
    if (stored_type == "expected_loss") {
      return(ggplot2::ggplot(d, ggplot2::aes(x = .data$location,
                                             y = .data$expected_loss)) +
        ggplot2::geom_line(colour = "#0072B2", linewidth = 0.8) +
        ggplot2::geom_point(shape = 21, size = 2.2, fill = "#56B4E9",
                            colour = "grey15") +
        ggplot2::expand_limits(y = 0) +
        .gs_labs(dots, sprintf("Expected %s loss by location",
            if (identical(meta$direction, "le")) "deficit" else "excess"),
          paste0("Uncertainty source: ", src, " (",
                 gsub("_", " ", meta$probability_type),
                 "); threshold = ", .gs_fmt_num(meta$threshold),
                 ", unit cost = ", .gs_fmt_num(meta$unit_cost),
                 "\n", .gs_na_note(nrow(d),
                   sum(!is.finite(d$expected_loss)), "locations")),
          .gs_caption(object, meta), x = "Location index",
          y = "Expected loss"))
    }
    if (stored_type == "management_zones") {
      d$zone_f <- factor(d$zone_label,
                         levels = paste0("zone_", sort(unique(d$zone))))
      ycol <- if (identical(type, "stability"))
        "assignment_stability" else "mean"
      p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$location,
          y = .data[[ycol]], colour = .data$zone_f,
          shape = .data$zone_f)) +
        ggplot2::geom_point(size = 2.4)
      if (ycol == "assignment_stability")
        p <- p + ggplot2::scale_y_continuous(limits = c(0, 1)) +
          ggplot2::geom_hline(yintercept = 0.5, linetype = "dashed",
                              colour = "#D55E00")
      return(p + .gs_labs(dots,
          if (ycol == "assignment_stability")
            "Zone assignment stability by location"
          else "Management zones by location",
          paste0("Uncertainty source: ", src,
                 "; zones ordered by mean value\n",
                 meta$spatial_coherence,
                 if (ycol == "assignment_stability")
                   "\nDashed line = 0.5 (majority of resamples elsewhere below it)"
                 else ""),
          .gs_caption(object, meta), x = "Location index",
          y = if (ycol == "assignment_stability")
            "Assignment stability" else .gs_axis_lab("Mean", units),
          colour = "Zone", shape = "Zone"))
    }
    if (stored_type == "posterior_hdi") {
      d$index <- seq_len(nrow(d))
      return(ggplot2::ggplot(d, ggplot2::aes(x = .data$index,
                                             y = .data$posterior_median)) +
        ggplot2::geom_ribbon(ggplot2::aes(ymin = .data$hdi_lower,
                                          ymax = .data$hdi_upper,
                                          fill = "Posterior HDI"),
                             alpha = 0.3) +
        ggplot2::scale_fill_manual(values = c("Posterior HDI" = "#0072B2")) +
        ggplot2::geom_line(colour = "#0072B2", linewidth = 0.9) +
        ggplot2::geom_point(shape = 21, size = 2, fill = "#56B4E9",
                            colour = "grey15") +
        .gs_labs(dots, sprintf("%s posterior HDI by location",
                               .gs_pct(object@level)),
          paste0("Uncertainty source: ", src,
                 " (posterior statement, not ensemble frequency)\n",
                 .gs_na_note(nrow(d),
                   sum(!is.finite(d$hdi_lower) | !is.finite(d$hdi_upper)),
                   "locations without finite HDI")),
          .gs_caption(object, meta,
            "Ribbon = highest density interval of the posterior."),
          x = "Location index", y = .gs_axis_lab("Value", units),
          fill = NULL))
    }
    # conformal
    d$index <- seq_len(nrow(d))
    finite_width <- is.finite(d$width)
    return(ggplot2::ggplot(d, ggplot2::aes(x = .data$index,
                                           y = .data$prediction)) +
      ggplot2::geom_ribbon(ggplot2::aes(ymin = .data$lower,
                                        ymax = .data$upper,
                                        fill = "Conformal interval"),
                           alpha = 0.3) +
      ggplot2::scale_fill_manual(
        values = c("Conformal interval" = "#0072B2")) +
      ggplot2::geom_line(colour = "#0072B2", linewidth = 0.9) +
      ggplot2::geom_point(shape = 21, size = 2, fill = "#56B4E9",
                          colour = "grey15") +
      .gs_labs(dots, sprintf("%s conformal interval by prediction",
                             .gs_pct(object@level)),
        paste0("Method: ", meta$method, "; marginal estimand: ",
               meta$estimand, "\nExchangeability: ",
               meta$exchangeability, "; guarantee: ", meta$guarantee,
               "\nCoverage is marginal, not conditional on location",
               if (any(!finite_width))
                 sprintf("; %d unbounded interval(s) counted",
                         sum(!finite_width)) else ""),
        .gs_caption(object, meta),
        x = "Prediction index", y = .gs_axis_lab("Value", units),
        fill = NULL))
  }

  if (!is.null(stored_type) && !stored_type %in% c("interval", "simulation"))
    .gs_abort(sprintf("No plot is defined for a GeoStatUncertainty of stored type \"%s\". Defined stored types: \"interval\", \"coverage\", \"calibration\", \"simulation\", \"se\", \"exceedance\", \"ccdf\", \"expected_loss\", \"management_zones\", \"posterior_hdi\", \"conformal\".",
                      stored_type), "agrigeostat_error_output")

  tp <- type %||% "interval"
  if (!tp %in% c("interval", "mean", "median", "sd", "probability",
                 "map"))
    .gs_abort(sprintf("Unsupported `type = \"%s\"` for %s. Use \"interval\", \"mean\", \"median\", \"sd\", \"probability\" (with `threshold =`, replicates only) or \"map\" (stored coordinates only).",
                      tp,
                      if (identical(stored_type, "interval"))
                        "an interval uncertainty summary"
                      else "a simulation/bootstrap object"),
              "agrigeostat_error_output")
  if (tp != "probability")
    .gs_reject_dots(dots, c("threshold", "direction"),
                    sprintf("a \"%s\" uncertainty plot", tp))
  if (!is.null(dots$direction) && !dots$direction %in% c("le", "gt"))
    .gs_abort("`direction` must be \"le\" or \"gt\".",
              "agrigeostat_error_output")

  # Interval summary frame, from the stored summary (level fixed)
  # or from stored replicates (level re-summarized on request).
  probs <- NULL
  if (identical(stored_type, "interval")) {
    level <- .gs_check_stored_level(dots$level, object@level,
                                    "interval summary")
    if (tp == "probability")
      .gs_abort("`type = \"probability\"` needs stored replicates and `threshold =` via `...`; an interval summary alone does not define a probability.",
                "agrigeostat_error_output")
    sm <- as.data.frame(object@data)
    if (!all(c("lower", "upper") %in% names(sm)))
      .gs_abort("Interval uncertainty object stores no lower/upper columns to plot.",
                "agrigeostat_error_output")
  } else {
    M <- if (identical(stored_type, "simulation"))
      as.matrix(object@data) else .gs_sim_matrix(object)
    level <- .gs_comm_level(dots$level,
      if (.gs_is_s7(object, GeoStatBootstrap)) object@level
      else if (identical(stored_type, "simulation")) object@level
      else 0.95)
    sm <- as.data.frame(.gs_interval_summary(M, level))
    if (tp == "probability") {
      if (is.null(dots$threshold))
        .gs_abort("`type = \"probability\"` needs `threshold =` via `...`.",
                  "agrigeostat_error_output")
      probs <- .gs_sim_probs(M, .gs_comm_scalar(dots$threshold, "threshold"),
                             dots$direction %||% "le")
    }
  }
  if ("sd" %in% names(sm)) .gs_domain_check(sm$sd, "sd", "this uncertainty object")
  n_bad_int <- sum(is.finite(sm$lower) & is.finite(sm$upper) &
                   sm$lower > sm$upper)
  if (n_bad_int > 0L)
    .gs_abort(sprintf("%d stored interval(s) have lower > upper (invalid, not missing); fix the stored object.", n_bad_int),
              "agrigeostat_error_output")
  centre_col <- if ("median" %in% names(sm)) "median"
                else if ("mean" %in% names(sm)) "mean" else NULL
  if (tp %in% c("mean", "median") && !tp %in% names(sm))
    .gs_abort(sprintf("No stored `%s` column to plot. Available summary columns: %s.",
                      tp, paste(names(sm), collapse = ", ")),
              "agrigeostat_error_output")
  if (tp == "sd" && !"sd" %in% names(sm))
    .gs_abort("No stored `sd` column to plot.",
              "agrigeostat_error_output")
  if (is.null(centre_col))
    .gs_abort("Uncertainty summary stores no mean/median centre column to plot.",
              "agrigeostat_error_output")

  coords <- .gs_unc_coords(object, sm)
  if (tp == "map" && is.null(coords))
    .gs_abort("`type = \"map\"` needs stored coordinates; this object stores none, so no map can be drawn (refusing to substitute an interval-by-location plot). Use \"interval\", \"mean\", \"median\" or \"sd\".",
              "agrigeostat_error_output")

  # Map when coordinates are stored and a spatial summary was asked.
  if (!is.null(coords) && tp != "interval") {
    md <- coords
    col <- switch(tp, mean = "mean", median = "median", sd = "sd",
                  map = centre_col, probability = "prob_threshold")
    md[[col]] <- if (tp == "probability") probs else sm[[col]]
    title <- switch(tp,
      mean = "Replicate mean (map)", median = "Replicate median (map)",
      sd = "Replicate standard deviation (map)",
      map = sprintf("%s interval centre (%s, map)", .gs_pct(level),
                    centre_col),
      probability = sprintf("P(value %s %s) (map)",
        if (identical(dots$direction, "gt")) ">" else "<=",
        .gs_fmt_num(dots$threshold)))
    mdots <- dots
    mdots$level <- NULL; mdots$threshold <- NULL; mdots$direction <- NULL
    mdots$title <- dots$title %||% title
    mdots$subtitle <- dots$subtitle %||% paste(c(
      paste0("Uncertainty source: ", src, "; level ", .gs_pct(level)),
      .gs_na_note(nrow(md), sum(!is.finite(md[[col]])), "locations",
                  how = "shown_x_grey"),
      failures_note), collapse = "\n")
    surf <- GeoStatSurface(data = md, type = "prediction",
      provenance = list(uncertainty_source = src, units = units))
    return(.gs_plot_surface(surf, col, mdots))
  }

  sm$index <- seq_len(nrow(sm))
  sm$centre <- sm[[centre_col]]
  if (tp == "probability") {
    sm$value <- probs
    th <- .gs_comm_scalar(dots$threshold, "threshold")
    return(ggplot2::ggplot(sm, ggplot2::aes(x = .data$index,
                                            y = .data$value)) +
      ggplot2::geom_line(colour = "#0072B2", linewidth = 0.8) +
      ggplot2::geom_point(shape = 21, size = 2.2, fill = "#56B4E9",
                          colour = "grey15") +
      ggplot2::scale_y_continuous(limits = c(0, 1),
                                  breaks = c(0, 0.25, 0.5, 0.75, 1)) +
      .gs_labs(dots, sprintf("P(value %s %s) by location",
                             if (identical(dots$direction, "gt")) ">" else "<=",
                             .gs_fmt_num(th)),
        paste(c(paste0("Uncertainty source: ", src),
                .gs_na_note(nrow(sm), sum(!is.finite(probs)), "locations"),
                failures_note), collapse = "\n"),
        .gs_caption(object, NULL), x = "Location index",
        y = "Probability"))
  }
  if (tp %in% c("mean", "median", "sd")) {
    sm$value <- sm[[tp]]
    lab <- switch(tp, mean = "Replicate mean", median = "Replicate median",
                  sd = "Replicate standard deviation")
    p <- ggplot2::ggplot(sm, ggplot2::aes(x = .data$index,
                                          y = .data$value)) +
      ggplot2::geom_line(colour = "#0072B2", linewidth = 0.8) +
      ggplot2::geom_point(shape = 21, size = 2.2, fill = "#56B4E9",
                          colour = "grey15")
    if (tp == "sd") p <- p + ggplot2::expand_limits(y = 0)
    return(p +
      .gs_labs(dots, paste0(lab, " by location"),
        paste(c(paste0("Uncertainty source: ", src,
                       "; stored summary level ", .gs_pct(level),
                       " (centre/SD only, no interval drawn)"),
                .gs_na_note(nrow(sm), sum(!is.finite(sm$value)),
                            "locations"),
                failures_note), collapse = "\n"),
        .gs_caption(object, NULL), x = "Location index",
        y = .gs_axis_lab(switch(tp, mean = "Mean", median = "Median",
                                sd = "SD"), units)))
  }
  # interval ribbon by location
  n_na <- sum(!is.finite(sm$lower) | !is.finite(sm$upper))
  ggplot2::ggplot(sm, ggplot2::aes(x = .data$index, y = .data$centre)) +
    ggplot2::geom_ribbon(ggplot2::aes(ymin = .data$lower,
                                      ymax = .data$upper,
                                      fill = "Interval"),
                         alpha = 0.3) +
    ggplot2::scale_fill_manual(values = c(Interval = "#0072B2")) +
    ggplot2::geom_line(colour = "#0072B2", linewidth = 0.9) +
    ggplot2::geom_point(shape = 21, size = 2, fill = "#56B4E9",
                        colour = "grey15") +
    .gs_labs(dots, sprintf("%s interval by location", .gs_pct(level)),
      paste(c(paste0("Uncertainty source: ", src, "; level ",
                     .gs_pct(level), "; centre = ", centre_col),
              .gs_na_note(nrow(sm), n_na,
                          "locations without finite interval"),
              failures_note), collapse = "\n"),
      .gs_caption(object, NULL,
                  "Ribbon = stored/replicate interval; not a causal effect."),
      x = "Location index", y = .gs_axis_lab("Value", units),
      fill = NULL)
}

# ---- Explain (PDP/ALE/permutation) -----------------------------------
.gs_plot_explain <- function(object, type, dots) {
  d <- as.data.frame(object@table)
  .gs_reject_dots(dots, c("variable", "threshold", "direction", "level"),
                  "an explain plot")
  if (!is.null(type) && !type %in% c("pdp", "ale", "permutation",
                                     object@method))
    .gs_abort(sprintf("Unsupported `type = \"%s\"` for GeoStatExplain (stored method: %s).",
                      type, object@method), "agrigeostat_error_output")
  if (all(c("variable", "value", "effect") %in% names(d))) {
    n_na <- sum(!is.finite(d$effect))
    return(ggplot2::ggplot(d, ggplot2::aes(x = .data$value,
                                           y = .data$effect,
                                           colour = .data$variable,
                                           linetype = .data$variable)) +
      ggplot2::geom_line(linewidth = 0.9) +
      ggplot2::geom_point(size = 1.8) +
      ggplot2::scale_colour_viridis_d(option = dots$palette) +
      .gs_labs(dots, paste0(toupper(object@method), " (model explanation)"),
        paste0("Associational explanation of the fitted model; ",
               "spatial confounding is not removed and no causal ",
               "reading is licensed.\n",
               .gs_na_note(nrow(d), n_na, "effect values")),
        .gs_caption(object, object@metadata),
        x = "Predictor value", y = "Effect", colour = "Variable",
        linetype = "Variable"))
  }
  .gs_abort("Explain object stores no variable/value/effect table to plot.",
            "agrigeostat_error_output")
}
