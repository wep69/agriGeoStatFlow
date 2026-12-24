# Object metadata extracted for reports: only what the object stores.
.gs_object_metadata <- function(object) {
  rows <- list()
  add <- function(item, value) {
    if (is.null(value) || !length(value)) return(invisible())
    value <- as.character(value[1])
    if (is.na(value) || !nzchar(value)) return(invisible())
    rows[[length(rows) + 1L]] <<- data.frame(
      item = item, value = value, stringsAsFactors = FALSE)
  }
  add("object_class", class(object)[1])
  add("package", paste0("agriGeoStatFlow ", .gs_package_version()))
  prop <- function(nm) tryCatch(S7::prop(object, nm),
                                error = function(e) NULL)
  add("engine", prop("engine"))
  add("method", prop("method"))
  add("response", prop("response"))
  add("type", prop("type"))
  add("uncertainty_source", .gs_source_label(object,
      if (.gs_is_s7(object, GeoStatSurface)) object@provenance else NULL))
  lvl <- prop("level")
  if (length(lvl)) add("level", .gs_pct(lvl))
  crit <- prop("criterion")
  if (length(crit)) add("criterion", crit)
  scheme <- prop("scheme"); if (length(scheme)) add("scheme", scheme)
  seed <- prop("seed")
  if (length(seed)) add("seed", format(seed))
  if (.gs_is_s7(object, GeoStatSimulation)) {
    add("nsim", object@nsim)
    add("conditional", object@conditional)
    add("support", object@support)
  }
  if (.gs_is_s7(object, GeoStatBootstrap)) {
    add("n_replicates_kept", object@n)
    add("n_requested", object@metadata$requested_n)
    add("n_failed_refits", object@metadata$n_failed)
    add("failure_rate", .gs_fmt_num(object@metadata$failure_rate %||%
                                     NA_real_))
    add("predictive", object@metadata$predictive)
    add("interpretation_stored", object@metadata$interpretation)
  }
  if (.gs_is_s7(object, GeoStatCV)) {
    add("validation_scheme", object@metadata$scheme)
    add("estimand_type", object@metadata$estimand_type)
    add("estimand_status", object@metadata$estimand_status)
    add("estimand", object@metadata$estimand)
    cs <- object@metadata$calibration_summary
    if (!is.null(cs)) {
      add("calibration_source", cs$source)
      add("crps", .gs_fmt_num(cs$crps %||% NA_real_))
      add("pit_mean", .gs_fmt_num(cs$pit_mean %||% NA_real_))
      add("pit_ks", .gs_fmt_num(cs$pit_ks %||% NA_real_))
    }
    nn <- object@metadata$nn_distances
    if (!is.null(nn) && is.data.frame(nn) && nrow(nn))
      add("train_test_nn_median", .gs_fmt_num(nn$median[1]))
    if (is.finite(object@metadata$nn_wasserstein1 %||% NA_real_))
      add("nn_wasserstein1", .gs_fmt_num(object@metadata$nn_wasserstein1))
    m <- as.data.frame(object@metrics)
    if ("n" %in% names(m)) add("n_held_out", m$n[1])
    if ("n_missing_prediction" %in% names(m))
      add("n_missing_prediction", m$n_missing_prediction[1])
  }
  if (.gs_is_s7(object, GeoStatVariogramFit)) {
    add("estimator", object@empirical@settings$estimator)
    em <- object@diagnostics$envelope_meta
    if (!is.null(em)) {
      add("envelope_method", em$method)
      add("envelope_level", .gs_pct(em$level))
      add("envelope_nsim", em$nsim)
      add("envelope_failures", em$n_failed)
    }
    add("fit_status", object@diagnostics$status)
    add("sserr", .gs_fmt_num(object@diagnostics$sserr %||% NA_real_))
    add("model", paste(as.character(as.data.frame(object@model)$model),
                       collapse = "+"))
  }
  if (.gs_is_s7(object, GeoStatSurface)) {
    sf <- .gs_surface_frame(object)
    if (!is.null(sf)) {
      add("n_locations", nrow(sf$df))
      add("support", sf$support)
      add("crs", sf$crs)
      for (col in intersect(c("prediction", "se", "mean", "lower",
                              "upper"), names(sf$df)))
        add(paste0("n_missing_", col),
            sum(!is.finite(sf$df[[col]])))
      for (col in .gs_prob_cols(names(sf$df)))
        add(paste0("n_missing_", col), sum(!is.finite(sf$df[[col]])))
    }
  }
  if (.gs_is_s7(object, GeoStatUncertainty)) {
    d <- object@data
    if (is.data.frame(d) &&
        !object@type %in% c("ccdf", "conformal")) {
      add("n_locations", nrow(d))
      if ("lower" %in% names(d))
        add("n_missing_interval",
            sum(!is.finite(d$lower) | !is.finite(d$upper)))
      if ("n_rep" %in% names(d))
        add("replicates_per_location_min", min(d$n_rep))
    }
    if (object@type == "calibration" && is.data.frame(d)) {
      cs <- object@metadata$calibration_summary
      if (!is.null(cs)) {
        add("crps", .gs_fmt_num(cs$crps %||% NA_real_))
        add("pit_mean", .gs_fmt_num(cs$pit_mean %||% NA_real_))
        add("pit_ks", .gs_fmt_num(cs$pit_ks %||% NA_real_))
      }
    }
    if (object@type == "coverage" && is.data.frame(d)) {
      add("coverage", .gs_fmt_num(d$coverage[1]))
      add("mcse_coverage", .gs_fmt_num(d$mcse_coverage[1]))
      add("n_used", d$n_used[1]); add("n_missing", d$n_missing[1])
    }
  }
  if (.gs_is_s7(object, GeoStatUncertainty) &&
      object@type %in% c("exceedance", "ccdf", "expected_loss",
                         "management_zones", "posterior_hdi",
                         "conformal")) {
    md <- object@metadata
    add("probability_type", md$probability_type)
    add("interval_type", md$interval_type)
    if (is.finite(md$threshold %||% NA_real_))
      add("threshold", .gs_fmt_num(md$threshold))
    add("direction", md$direction)
    add("weights_status", md$weights_status)
    add("n_zones", md$n_zones)
    add("conformal_method", md$method)
    add("conformal_guarantee", md$guarantee)
    add("exchangeability", md$exchangeability)
    add("estimand", md$estimand)
    add("n_calibration", md$n_calibration)
    add("n_missing_calibration", md$n_missing_calibration)
    if (is.data.frame(object@data)) {
      add("n_rows", nrow(object@data))
      if ("n_missing_rep" %in% names(object@data))
        add("max_missing_replicates_per_location",
            suppressWarnings(max(object@data$n_missing_rep,
                                 na.rm = TRUE)))
    }
  }
  if (.gs_is_s7(object, GeoStatFit) && object@method == "bayes") {
    add("prior_reference_empirical",
        object@provenance$prior_reference_empirical)
    add("diagnostics_status", object@provenance$diagnostics_status)
    pt <- object@provenance$prior_translation
    if (is.data.frame(pt))
      add("prior_translation",
          paste(sprintf("%s:%s", pt$component, pt$status),
                collapse = "; "))
    dg <- object@provenance$diagnostics
    if (!is.null(dg)) {
      add("convergence_ok", dg$convergence_ok)
      if (is.finite(dg$max_rhat %||% NA_real_))
        add("max_rhat", .gs_fmt_num(dg$max_rhat))
      if (is.finite(dg$min_ess_bulk %||% NA_real_))
        add("min_ess_bulk", .gs_fmt_num(dg$min_ess_bulk))
      add("divergences", dg$divergences)
      add("cpo_failures", dg$cpo_failures)
    }
  }
  if (.gs_is_s7(object, GeoStatSurface) &&
      grepl("posterior", object@type, ignore.case = TRUE)) {
    add("interval_type", object@provenance$interval_type)
    add("includes_observation_noise",
        object@provenance$includes_observation_noise)
    add("posterior_estimand", object@provenance$estimand)
    ex <- object@provenance$extrapolation
    if (!is.null(ex)) {
      add("prediction_nn_distance_max",
          .gs_fmt_num(ex$nn_distance_max))
      add("n_beyond_half_span", ex$n_beyond_half_span)
    }
  }
  if (!length(rows)) return(NULL)
  do.call(rbind, rows)
}

.gs_limitations <- function(object) {
  base <- c(
    "Readings are descriptive and non-causal; spatial association does not establish an agronomic cause.",
    "Uncertainty is only the labelled source: other sources (parameter, model-choice, measurement, support change) are excluded unless the stored object says otherwise.",
    "Extrapolation beyond the sampled domain/support is not validated by this object.")
  extra <- character()
  if (.gs_is_s7(object, GeoStatBootstrap) &&
      identical(object@metadata$predictive, FALSE))
    extra <- c(extra, "This bootstrap product is a sensitivity distribution of the refitted predictor, NOT a predictive interval: it omits conditional spatial uncertainty.")
  if (.gs_is_s7(object, GeoStatCV))
    extra <- c(extra, "Cross-validation estimates performance under the declared validation geometry only; a different target geometry (e.g. distant unsampled zones) needs its own design.")
  if (.gs_is_s7(object, GeoStatVariogramFit) &&
      !identical(object@diagnostics$status, "ok"))
    extra <- c(extra, sprintf("Variogram fit status is '%s'; inspect the empirical variogram before interpreting predictions.",
                              object@diagnostics$status %||% "unknown"))
  if (.gs_is_s7(object, GeoStatCompare) || .gs_is_s7(object, GeoStatAuto)) {
    d <- .gs_compare_table(object)
    has_unc <- "criterion_lower" %in% names(d) &&
      any(is.finite(d$criterion_lower))
    extra <- c(extra, if (has_unc)
      "Criterion intervals are fold-cluster bootstrap intervals with the best candidate fixed at the observed best; they do not remove selection bias from ranking on the same validation data, which remains optimistic as an external performance estimate."
      else
      "No criterion uncertainty is stored; ranking differences are not significance statements, and selection on the same validation data is optimistic.")
  }
  if (.gs_is_s7(object, GeoStatCV) &&
      identical(object@metadata$estimand_status,
                "declared_extrapolation_without_distance_matching"))
    extra <- c(extra, "Declared extrapolation estimand without NNDM/kNNDM distance matching: train-test distances may be far smaller than prediction-to-sample distances, so this score can be optimistic for new-area prediction.")
  if (.gs_is_s7(object, GeoStatVariogramFit) &&
      !is.null(object@diagnostics$envelope_meta))
    extra <- c(extra, object@diagnostics$envelope_meta$interpretation)
  if (.gs_is_s7(object, GeoStatUncertainty) &&
      object@type == "conformal")
    extra <- c(extra, object@metadata$caveats)
  if (.gs_is_s7(object, GeoStatUncertainty) &&
      object@type %in% c("exceedance", "ccdf", "expected_loss",
                         "management_zones"))
    extra <- c(extra, sprintf(
      "Decision probabilities are %s statements from the labelled source (%s); posterior probabilities and ensemble frequencies are different estimands and must not be averaged or compared as if identical. %s",
      gsub("_", " ", object@metadata$probability_type %||% "replicate"),
      object@source, object@metadata$interpretation %||% ""))
  if (.gs_is_s7(object, GeoStatUncertainty) &&
      object@type == "management_zones")
    extra <- c(extra, object@metadata$spatial_coherence,
               object@metadata$stability_method)
  if (.gs_is_s7(object, GeoStatUncertainty) &&
      object@type == "posterior_hdi")
    extra <- c(extra,
      "Posterior HDI/pd/ROPE statements are conditional on the declared prior translation and model; they are not ensemble frequencies, confidence intervals, or validation coverage.")
  if (.gs_is_s7(object, GeoStatFit) && object@method == "bayes") {
    extra <- c(extra,
      "Bayesian posterior statements are conditional on the prior translation stored in provenance$prior_translation; components marked approximate_translation or engine_default do not mean the same thing across engines.")
    if (isTRUE(object@provenance$prior_reference_empirical))
      extra <- c(extra,
        "The reference prior preset is data-scaled (empirical): the response informed the prior, so posterior statements are not prior-independent.")
    if (identical(object@provenance$diagnostics$convergence_ok, FALSE))
      extra <- c(extra, sprintf(
        "Bayesian diagnostics FAILED (%s): posterior statements from this fit are not trustworthy until resolved.",
        object@provenance$diagnostics_status %||% "see diagnostics"))
  }
  if (.gs_is_s7(object, GeoStatSurface) &&
      grepl("posterior", object@type, ignore.case = TRUE) &&
      identical(object@provenance$includes_observation_noise, FALSE))
    extra <- c(extra,
      "This posterior surface is the latent/response-mean posterior: it excludes observation noise, so its intervals are narrower than observation-predictive intervals and will under-cover observed values with nugget/measurement error.")
  c(base, extra)
}

#' Write an auditable geostatistical report
#'
#' The report is filled from the stored object: identity and
#' metadata, uncertainty source and level, missing-value counts,
#' the primary table and the declared-rule interpretation table
#' (see `gs_table(component = "interpretation")`), limitations and
#' provenance. It never invents a figure: no image is embedded or
#' referenced unless the user creates one with `gs_plot()` and
#' cites the file. Large tables are truncated only at the declared
#' `max_rows` (default 50) with shown/omitted counts stated; the
#' complete table is available from `gs_table()` without
#' `max_rows`. If a defined interpretation cannot be built for a
#' declared-rule reason (e.g. ambiguous criterion), the report
#' states the failure and how to declare the rule. Sections the
#' object cannot fill carry a detectable `<!-- TODO: ... -->`
#' marker.
#'
#' @param object agriGeoStatFlow object.
#' @param file Destination `.md` or `.qmd` file.
#' @param title Report title.
#' @param format Source format: `md` or `qmd`.
#' @param include_provenance Include provenance metadata and
#'   SHA-256 fingerprint.
#' @param ... Declared options: `max_rows` (default 50, whole
#'   number), `threshold`, `delta`, `direction`, `level`,
#'   `criterion`, `criterion_direction` (passed to the
#'   interpretation table),
#'   `include_interpretation` (default TRUE). Unknown arguments
#'   are an error.
#' @return Normalized output path invisibly.
#' @export
gs_report <- function(object, file, title = "agriGeoStatFlow analysis",
                      format = c("md", "qmd"),
                      include_provenance = TRUE, ...) {
  format <- match.arg(format)
  if (length(file) != 1L || !nzchar(file))
    .gs_abort("`file` must be a non-empty path.",
              "agrigeostat_error_output")
  if (tools::file_ext(file) != "" &&
      tolower(tools::file_ext(file)) != format)
    .gs_abort("`file` extension must agree with `format`.",
              "agrigeostat_error_output")
  if (!dir.exists(dirname(file)))
    .gs_abort("The report destination directory does not exist.",
              "agrigeostat_error_output")
  dots <- .gs_comm_dots(list(...),
    c("max_rows", "threshold", "delta", "direction", "level",
      "criterion", "criterion_direction", "include_interpretation"),
    "gs_report()")
  max_rows <- .gs_comm_count(dots$max_rows %||% 50L, "max_rows",
                             min = 0L)
  include_interpretation <- dots$include_interpretation %||% TRUE
  if (!is.logical(include_interpretation) ||
      length(include_interpretation) != 1L ||
      is.na(include_interpretation))
    .gs_abort("`include_interpretation` must be TRUE or FALSE.",
              "agrigeostat_error_output")
  interp_dots <- dots[intersect(names(dots),
    c("threshold", "delta", "direction", "level", "criterion",
      "criterion_direction"))]

  cls <- class(object)[1]
  prov <- if (isTRUE(include_provenance))
    tryCatch(gs_provenance(object, "list"), error = function(e) NULL)
  meta <- .gs_object_metadata(object)
  tab <- tryCatch(
    gs_table(object, format = "markdown", max_rows = max_rows),
    error = function(e) e)
  interp <- if (isTRUE(include_interpretation)) tryCatch(
    do.call(gs_table, c(list(object, component = "interpretation",
                             format = "markdown",
                             max_rows = max_rows), interp_dots)),
    error = function(e) e)

  header <- if (format == "qmd")
    c("---", paste0("title: ", encodeString(title, quote = "\"")),
      "format: html", "execute:", "  echo: true", "---", "")
  else c(paste0("# ", title), "")
  body <- c(
    "## Analysis identity", "",
    paste0("- Object class: `", cls, "`"),
    paste0("- Package: `agriGeoStatFlow ", .gs_package_version(), "`"),
    "",
    "## Object metadata (stored, not re-typed)", "")
  if (!is.null(meta))
    body <- c(body, .gs_markdown_table(.gs_format_df(meta, 4L)), "")
  else
    body <- c(body, "No stored metadata could be extracted.", "")
  body <- c(body,
    "## Scientific question and estimand", "",
    "<!-- TODO: state the agronomic target, spatial support, prediction domain, response scale, and whether the target is interpolation, extrapolation, design, or uncertainty quantification. -->",
    "",
    "## Data and spatial support", "",
    "<!-- TODO: document sampling units, CRS, coordinate units, duplicates, missingness, temporal/depth support and preprocessing. Missing-value counts stored in the object are in the metadata table above. -->",
    "",
    "## Model specification and engine", "",
    "<!-- TODO: report the specification, backend/engine, covariance or learner structure, neighbourhood, transformation, priors or resampling design. Engine/method stored in the object are in the metadata table above. -->",
    "",
    "## Validation and diagnostics", "",
    "<!-- TODO: report the validation design before interpreting any map, including leakage safeguards and residual/predictive diagnostics. -->",
    "",
    "## Uncertainty: source and level", "",
    paste0("- Source: `", .gs_source_label(object,
      if (.gs_is_s7(object, GeoStatSurface)) object@provenance
      else NULL), "`"))
  lvl <- tryCatch(S7::prop(object, "level"), error = function(e) NULL)
  if (length(lvl))
    body <- c(body, paste0("- Level: ", .gs_pct(lvl)))
  body <- c(body,
    "- Figures: none is embedded or referenced by this report. Create one explicitly with `gs_plot()` (declared `type`, e.g. prediction/SE/probability/calibration) and cite the saved file; do not describe a figure that was not produced.",
    "",
    "## Primary numerical output", "")
  if (!inherits(tab, "error")) body <- c(body, tab, "")
  else body <- c(body,
    sprintf("No generic authoritative table could be built for this object (%s). Select a component explicitly with `gs_table()`.",
            conditionMessage(tab)),
    "")
  if (isTRUE(include_interpretation)) {
    body <- c(body, "## Interpretation (declared rule)", "")
    if (!inherits(interp, "error")) body <- c(body, interp, "")
    else if (.gs_interpretation_defined(object)) body <- c(body,
      sprintf("A declared-rule interpretation IS defined for this object class, but it could not be built: %s Declare the missing rule explicitly (e.g. `gs_report(..., criterion = \"rmse\")`, `threshold =`, `delta =`) and rebuild; do not interpret the ranking without a declared criterion.",
              conditionMessage(interp)),
      "",
      "<!-- TODO: declare the interpretation rule (criterion/threshold/delta) and rebuild this report. -->",
      "")
    else body <- c(body,
      "No declared-rule interpretation table is defined for this object class; interpret the primary table descriptively and non-causally.",
      "")
  }
  body <- c(body, "## Interpretation and limitations", "",
            paste0("- ", .gs_limitations(object)), "",
            "<!-- TODO: add analysis-specific limitations and the agronomic decision context; separate model evidence from decisions. -->",
            "")
  if (!is.null(prov))
    body <- c(body, "## Reproducibility provenance", "",
      paste0("- Data signature: `",
             prov$data_signature %||% "NA (not extractable from this object)",
             "`"),
      paste0("- Provenance SHA-256: `", prov$sha256, "`"),
      paste0("- R version: `", prov$R_version, "`"), "")
  body <- c(body, "## Reproduction checklist", "",
    "- [ ] Seed(s) recorded where randomness is used",
    "- [ ] Package and engine versions recorded",
    "- [ ] Validation design stated",
    "- [ ] Raw data kept outside derived output when confidentiality requires it",
    "- [ ] Numerical validation status stated",
    "- [ ] `R CMD check --as-cran` status stated",
    "- [ ] Figures and tables trace to authoritative numeric objects",
    "- [ ] All `<!-- TODO -->` markers resolved before circulation",
    "")
  writeLines(c(header, body), file, useBytes = TRUE)
  invisible(normalizePath(file, mustWork = TRUE))
}
