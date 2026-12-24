# Helpers for publication-oriented output. These functions never
# refit a model and never truncate silently: row limiting happens
# only when `max_rows` is declared via `...`, and every presentation
# format then declares shown/omitted counts.
.gs_prop <- function(object, name) tryCatch(S7::prop(object, name),
                                            error = function(e) NULL)
.gs_df <- function(x) {
  if (is.null(x)) return(NULL)
  if (inherits(x, "sf")) return(as.data.frame(sf::st_drop_geometry(x)))
  if (inherits(x, "stars")) return(as.data.frame(x, xy = TRUE))
  if (is.data.frame(x)) return(as.data.frame(x))
  if (is.matrix(x)) return(as.data.frame(x))
  if (is.atomic(x) && !is.null(names(x)))
    return(as.data.frame(as.list(x), check.names = FALSE))
  if (is.list(x) && length(x) && !is.null(names(x)) &&
      all(vapply(x, function(z) is.atomic(z) && length(z) <= 1L,
                 logical(1))))
    return(as.data.frame(x, check.names = FALSE))
  NULL
}

.gs_table_components <- function(object) {
  if (.gs_is_s7(object, GeoStatVariogram))
    return(c("data", "empirical", "interpretation"))
  if (.gs_is_s7(object, GeoStatVariogramFit))
    return(c("model", "variogram", "fit", "empirical", "data",
             "diagnostics", "envelope", "interpretation"))
  if (.gs_is_s7(object, GeoStatCV))
    return(c("metrics", "predictions", "metadata", "calibration",
             "nn_distances", "interpretation"))
  if (.gs_is_s7(object, GeoStatCompare))
    return(c("table", "comparison", "interpretation"))
  if (.gs_is_s7(object, GeoStatDiagnostics))
    return(c("checks", "details"))
  if (.gs_is_s7(object, GeoStatSurface))
    return(c("data", "surface", "posterior", "interpretation"))
  if (.gs_is_s7(object, GeoStatVoxel)) return(c("data", "interpretation"))
  if (.gs_is_s7(object, GeoStatSimulation))
    return(c("data", "simulation", "interpretation"))
  if (.gs_is_s7(object, GeoStatBootstrap))
    return(c("predictions", "data", "interpretation"))
  if (.gs_is_s7(object, GeoStatUncertainty))
    return(c("data", "uncertainty", "decision", "conformal",
             "posterior_hdi", "interpretation"))
  if (.gs_is_s7(object, GeoStatExplain)) return(c("table", "data"))
  if (.gs_is_s7(object, GeoStatAuto))
    return(c("comparison", "ranking", "candidates", "failures",
             "interpretation"))
  if (.gs_is_s7(object, GeoStatDesign))
    return(c("sites", "diagnostics"))
  if (.gs_is_s7(object, GeoStatFit))
    return(c("summary", "variogram", "model", "provenance",
             "prior_translation", "bayes_diagnostics",
             "interpretation"))
  character()
}

.gs_table_data <- function(object, component = NULL, dots = list()) {
  if (!is.null(component) &&
      (length(component) != 1L || !is.character(component)))
    .gs_abort("`component` must be a single string.",
              "agrigeostat_error_output")
  direct <- .gs_df(object)
  if (!is.null(direct) && !inherits(object, "S7_object")) {
    if (is.null(component) || component %in% c("data", "table"))
      return(direct)
    if (component == "interpretation" &&
        all(c("x", "y") %in% names(direct)))
      return(.gs_interpretation(object, dots))
    .gs_abort(sprintf("Unsupported component \"%s\" for a tabular object. Use NULL or \"data\"%s.",
                      component,
                      if (all(c("x", "y") %in% names(direct)))
                        " or \"interpretation\"" else ""),
              "agrigeostat_error_output")
  }
  allowed <- .gs_table_components(object)
  if (!length(allowed))
    .gs_abort(sprintf("No tabular component is available for object class '%s'.",
                      class(object)[1]), "agrigeostat_error_output")
  if (!is.null(component) && !component %in% allowed)
    .gs_abort(sprintf("Unsupported component \"%s\" for %s. Available: %s.",
                      component, class(object)[1],
                      paste(allowed, collapse = ", ")),
              "agrigeostat_error_output")
  if (identical(component, "interpretation"))
    return(.gs_interpretation(object, dots))
  df <- NULL
  if (.gs_is_s7(object, GeoStatVariogram)) df <- .gs_df(object@data)
  else if (.gs_is_s7(object, GeoStatVariogramFit)) {
    df <- if (is.null(component) ||
              component %in% c("model", "variogram", "fit"))
      .gs_df(object@model)
    else if (component %in% c("empirical", "data"))
      .gs_df(object@empirical@data)
    else if (component == "envelope") {
      env <- object@diagnostics$envelope
      if (is.null(env))
        .gs_abort("No calculated/stored variogram envelope in this object; declare envelope = list(nsim, level, seed, method) in gs_fit_variogram() or gs_spec(..., variogram_envelope = ). Refusing to invent one.",
                  "agrigeostat_error_output")
      .gs_df(env)
    }
    else .gs_df(object@diagnostics)
  } else if (.gs_is_s7(object, GeoStatCV)) {
    df <- if (is.null(component) || component == "metrics")
      .gs_df(object@metrics)
    else if (component == "predictions") .gs_df(object@predictions)
    else if (component == "calibration") {
      cal <- object@metadata$calibration
      if (is.null(cal))
        .gs_abort(sprintf("No calibration table stored: %s",
                          object@metadata$calibration_summary$status %||%
                            "no stored SE for held-out rows."),
                  "agrigeostat_error_output")
      .gs_df(cal)
    }
    else if (component == "nn_distances")
      .gs_df(object@metadata$nn_distances)
    else .gs_df(object@metadata)
  } else if (.gs_is_s7(object, GeoStatCompare)) df <- .gs_df(object@table)
  else if (.gs_is_s7(object, GeoStatDiagnostics)) {
    df <- if (is.null(component) || component == "checks")
      .gs_df(object@checks) else .gs_df(object@details)
  } else if (.gs_is_s7(object, GeoStatSurface)) {
    if (identical(component, "posterior") &&
        !grepl("posterior", object@type, ignore.case = TRUE) &&
        is.null(object@provenance$draws) &&
        is.null(object@provenance$marginals))
      .gs_abort(sprintf(
        "Component \"posterior\" is not stored in this surface (stored type: \"%s\"); posterior summaries come from gs_posterior_predict(). Refusing to relabel a non-posterior surface.",
        object@type), "agrigeostat_error_output")
    sf <- .gs_surface_frame(object)
    df <- if (!is.null(sf)) sf$df else .gs_df(object@data)
  } else if (.gs_is_s7(object, GeoStatVoxel)) df <- .gs_df(object@data)
  else if (.gs_is_s7(object, GeoStatSimulation)) {
    df <- .gs_df(object@data)
    if (is.null(df) && is.matrix(object@data))
      df <- as.data.frame(object@data)
  } else if (.gs_is_s7(object, GeoStatBootstrap))
    df <- as.data.frame(object@predictions)
  else if (.gs_is_s7(object, GeoStatUncertainty)) {
    stored <- object@type
    want <- switch(component %||% "",
      decision = c("exceedance", "ccdf", "expected_loss",
                   "management_zones"),
      conformal = "conformal",
      posterior_hdi = "posterior_hdi",
      NULL)
    if (!is.null(want) && !stored %in% want)
      .gs_abort(sprintf(
        "Component \"%s\" is not stored in this uncertainty object (stored type: \"%s\"); refusing to relabel it. Compute it with gs_uncertainty(..., type = \"%s\").",
        component, stored, want[1]), "agrigeostat_error_output")
    df <- .gs_df(object@data)
    if (is.null(df)) {
      sf <- .gs_surface_frame(object@data)
      df <- if (!is.null(sf)) sf$df else as.data.frame(object@data)
    }
  } else if (.gs_is_s7(object, GeoStatExplain)) df <- .gs_df(object@table)
  else if (.gs_is_s7(object, GeoStatAuto)) {
    df <- if (is.null(component) ||
              component %in% c("comparison", "ranking"))
      .gs_compare_table(object)
    else if (component == "candidates") .gs_df(object@candidates)
    else .gs_df(object@failures)
  } else if (.gs_is_s7(object, GeoStatDesign)) {
    df <- if (is.null(component) || component == "sites")
      .gs_df(object@sites) else .gs_df(object@diagnostics)
  } else if (.gs_is_s7(object, GeoStatFit)) {
    df <- if (component %in% c("variogram", "model") &&
              !is.null(object@variogram_fit))
      .gs_df(object@variogram_fit@model)
    else if (identical(component, "provenance"))
      .gs_df(gs_provenance(object, "list"))
    else if (identical(component, "prior_translation")) {
      pt <- object@provenance$prior_translation
      if (is.null(pt))
        .gs_abort("No prior translation table stored: this is not a Bayesian fit from gs_bayes() (Phase 3B), or it predates the translation record. Refusing to invent one.",
                  "agrigeostat_error_output")
      .gs_df(pt)
    }
    else if (identical(component, "bayes_diagnostics")) {
      dg <- object@provenance$diagnostics
      if (is.null(dg))
        .gs_abort(sprintf(
          "No Bayesian diagnostics stored in this fit (diagnostics_status: %s). Run gs_bayes_diagnostics() on the fit.",
          object@provenance$diagnostics_status %||% "not a Bayesian fit"),
          "agrigeostat_error_output")
      data.frame(item = names(dg),
                 value = vapply(dg, function(z)
                   paste(as.character(z), collapse = ", "),
                   character(1)),
                 stringsAsFactors = FALSE)
    }
    else data.frame(engine = object@engine, method = object@method,
                    response = object@response, stringsAsFactors = FALSE)
  }
  if (is.null(df))
    .gs_abort(sprintf("Component \"%s\" of %s is empty or not tabular.",
                      component %||% "(default)", class(object)[1]),
              "agrigeostat_error_output")
  df
}

# Presentation formatting: significant digits everywhere (flextable
# included, via formatted strings), scientific notation outside
# [1e-4, 1e7), NA/Inf kept explicit and unpadded.
.gs_format_value <- function(x, digits) {
  vapply(x, function(v) {
    if (is.na(v)) return("NA")
    if (!is.finite(v)) return(if (v > 0) "Inf" else "-Inf")
    if (v == 0) return("0")
    if (v == trunc(v) && abs(v) < 1e7)
      return(formatC(v, format = "f", digits = 0))
    if (abs(v) < 1e-4 || abs(v) >= 1e7)
      return(formatC(v, digits = max(digits - 1L, 0L), format = "e"))
    formatC(v, digits = digits, format = "fg", flag = "#")
  }, character(1))
}

.gs_format_df <- function(df, digits) {
  out <- df
  for (nm in names(out)) {
    if (is.numeric(out[[nm]]))
      out[[nm]] <- .gs_format_value(out[[nm]], digits)
    else
      out[[nm]] <- ifelse(is.na(out[[nm]]), "NA",
                          as.character(out[[nm]]))
  }
  out
}

.gs_md_escape <- function(x) {
  x <- gsub("&", "&amp;", as.character(x), fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  x <- gsub("|", "\\|", x, fixed = TRUE)
  x <- gsub("\r\n|\r|\n", "<br>", x)
  x
}

.gs_markdown_table <- function(df) {
  if (!ncol(df)) return("")
  h <- paste0("| ", paste(.gs_md_escape(names(df)), collapse = " | "),
              " |")
  sep <- paste0("| ", paste(rep("---", ncol(df)), collapse = " | "),
                " |")
  rows <- if (nrow(df))
    apply(df, 1, function(z)
      paste0("| ", paste(.gs_md_escape(z), collapse = " | "), " |"))
    else character()
  paste(c(h, sep, rows), collapse = "\n")
}

.gs_html_escape <- function(x) {
  x <- gsub("&", "&amp;", as.character(x), fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  x <- gsub('"', "&quot;", x, fixed = TRUE)
  x
}

.gs_html_table <- function(df) {
  h <- paste0("<thead><tr>",
              paste0("<th>", .gs_html_escape(names(df)), "</th>",
                     collapse = ""), "</tr></thead>")
  body <- if (!nrow(df)) "" else paste(
    apply(df, 1, function(z) paste0(
      "<tr>", paste0("<td>", .gs_html_escape(z), "</td>",
                     collapse = ""), "</tr>")), collapse = "")
  paste0("<table>", h, "<tbody>", body, "</tbody></table>")
}

.gs_csv_table <- function(df) {
  con <- textConnection("csv_lines", "w", local = TRUE)
  utils::write.csv(df, con, row.names = FALSE, na = "NA")
  close(con)
  paste(csv_lines, collapse = "\n")
}

#' Publication-ready table without numerical recomputation
#'
#' `component = "interpretation"` returns the declared-rule
#' interpretation table for uncertainty, bootstrap, simulation, CV,
#' compare/auto, variogram (fit), surface and fit objects: estimate,
#' interval or probability, the user-declared `threshold`/`delta`
#' (via `...`), MCSE, `n`/`n_missing`, source, status and a
#' descriptive, non-causal reading. Quantities the object does not
#' store stay `NA`. The `delta` column is the user-declared delta
#' (distance to the best candidate is named in the reading; `me`
#' is optimal at 0, `rms_std` at 1). A stored interval/coverage
#' level is never relabelled. The declared rule is in the `rule`
#' attribute and as a footnote in presentation formats, together
#' with bootstrap failed-refit counts where applicable.
#'
#' Presentation formats never truncate silently: all rows are shown
#' unless `max_rows` is declared via `...`, in which case the
#' shown/omitted counts are declared in the output (footnote or
#' leading comment) and in the `truncation` attribute.
#'
#' @param object agriGeoStatFlow object or a tabular object.
#' @param component Named component (class-aware; unsupported
#'   components are an error listing the available ones), including
#'   `"interpretation"` where defined.
#' @param format Output format. `data.frame` preserves numeric
#'   columns exactly; `markdown`/`html`/`csv`/`flextable` format
#'   displayed numbers only.
#' @param digits Displayed significant digits (whole number >= 1)
#'   in every presentation format (scientific notation outside
#'   \[1e-4, 1e7)).
#' @param ... Declared options: `threshold`, `delta`, `direction`
#'   (`"le"`/`"gt"`), `level`, `criterion`, `criterion_direction`
#'   (`"lower"`/`"higher"`, interpretation only), and `max_rows`
#'   (declared whole-number row limit). Unknown or inapplicable
#'   arguments are an error.
#' @return A data.frame, character table, or flextable.
#' @export
gs_table <- function(object, component = NULL,
                     format = c("data.frame", "markdown", "html",
                                "csv", "flextable"),
                     digits = 3, ...) {
  format <- match.arg(format)
  digits <- .gs_comm_count(digits, "digits", min = 1L)
  dots <- .gs_comm_dots(list(...),
    c("threshold", "delta", "direction", "level", "criterion",
      "criterion_direction", "max_rows"), "gs_table()")
  # Declared-rule options only apply to the interpretation table;
  # anywhere else they would be silently ignored.
  if (!identical(component, "interpretation"))
    .gs_reject_dots(dots, c("threshold", "delta", "direction", "level",
                            "criterion", "criterion_direction"),
                    sprintf("component = %s (they declare the interpretation rule)",
                            if (is.null(component)) "NULL (default table)"
                            else sprintf("\"%s\"", component)))
  df <- .gs_table_data(object, component, dots)
  rule <- attr(df, "rule")
  failures_note <- attr(df, "failures_note")
  interp_attrs <- lapply(c("failures", "failures_note", "threshold",
                           "delta", "level", "criterion"),
                         function(at) attr(df, at))
  names(interp_attrs) <- c("failures", "failures_note", "threshold",
                           "delta", "level", "criterion")
  n_total <- nrow(df)
  max_rows <- dots$max_rows %||% NULL
  truncation <- list(shown = n_total, omitted = 0L, total = n_total)
  if (!is.null(max_rows)) {
    max_rows <- .gs_comm_count(max_rows, "max_rows", min = 0L)
    if (n_total > max_rows) {
      df <- df[seq_len(max_rows), , drop = FALSE]
      truncation <- list(shown = max_rows,
                         omitted = n_total - max_rows, total = n_total)
    }
  }
  trunc_note <- if (truncation$omitted > 0L)
    sprintf("Truncated as declared: showing %d of %d rows; %d omitted. Use gs_table() without `max_rows` for the complete table.",
            truncation$shown, truncation$total, truncation$omitted)
  if (format == "data.frame") {
    # Attributes only when something was actually declared/limited,
    # so the default return stays identical to the stored table.
    if (truncation$omitted > 0L) attr(df, "truncation") <- truncation
    if (!is.null(rule)) attr(df, "rule") <- rule
    for (at in names(interp_attrs))
      if (!is.null(interp_attrs[[at]])) attr(df, at) <- interp_attrs[[at]]
    return(df)
  }
  shown <- .gs_format_df(df, digits)
  notes <- c(rule, failures_note, trunc_note)
  if (format == "markdown") {
    out <- .gs_markdown_table(shown)
    if (length(notes))
      out <- paste0(out, "\n\n", paste0("_", notes, "_", collapse = "\n\n"))
    attr(out, "truncation") <- truncation
    return(out)
  }
  if (format == "html") {
    out <- .gs_html_table(shown)
    if (length(notes))
      out <- paste0(out, paste0("<p><em>", .gs_html_escape(notes),
                                "</em></p>", collapse = ""))
    attr(out, "truncation") <- truncation
    return(out)
  }
  if (format == "csv") {
    out <- .gs_csv_table(shown)
    if (length(notes))
      out <- paste0(paste0("# ", notes, collapse = "\n"), "\n", out)
    attr(out, "truncation") <- truncation
    return(out)
  }
  .gs_require("flextable", "flextable output")
  ft <- flextable::flextable(shown)
  if (length(notes))
    ft <- flextable::add_footer_lines(ft, values = notes)
  attr(ft, "truncation") <- truncation
  ft
}
