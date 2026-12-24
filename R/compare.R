#' Compare fitted/CV objects
#'
#' Criterion uncertainty is estimated by a fold-cluster bootstrap
#' over the stored cross-validation predictions (paired across
#' models when fold keys and held-out rows coincide): columns
#' `criterion_se`, `criterion_lower/upper` (percentile interval at
#' `level`), `diff_vs_best` with `diff_se`/`diff_lower/upper`
#' (best candidate fixed at the observed best), `n_folds` and
#' `criterion_uncertainty_status`. The criterion the uncertainty
#' refers to is stored in `uncertainty_criterion` (the declared
#' `criterion`, or `"rmse"`). When the criterion cannot be
#' recomputed from stored rows, there are fewer than three folds, or
#' held-out predictions are missing, uncertainty stays `NA` with the
#' reason in the status column: no significance is faked. Ranking
#' respects the declared direction/target of the criterion
#' (`me` optimal at 0, `rms_std` at 1, `coverage_50/80/90/95` at
#' their nominal level, `interval_score_95`/`crps` lower-is-better).
#' Ranking by a criterion with no declared direction is an error,
#' never a silent ascending sort.
#' @export
gs_compare <- function(..., criterion = NULL, rank = FALSE,
                       level = 0.95, n_boot = 999L,
                       seed = 20261224L) {
  xs <- list(...)
  if (!length(xs)) .gs_abort("Supply models.", "agrigeostat_error_compare")
  nm <- names(xs)
  if (is.null(nm)) nm <- rep("", length(xs))
  nm[!nzchar(nm)] <- paste0("model", which(!nzchar(nm)))
  cvs <- lapply(xs, function(x) {
    if (.gs_is_s7(x, GeoStatFit)) x <- gs_cv(x)
    if (!.gs_is_s7(x, GeoStatCV))
      .gs_abort("Inputs must be fit or CV.", "agrigeostat_error_compare")
    x
  })
  rows <- lapply(seq_along(cvs), function(i) {
    x <- cvs[[i]]
    cbind(model = nm[i], engine = x@engine, method = x@method,
          x@metrics, stringsAsFactors = FALSE)
  })
  all_cols <- unique(unlist(lapply(rows, names)))
  rows <- lapply(rows, function(r) {
    for (cc in setdiff(all_cols, names(r))) r[[cc]] <- NA
    r[, all_cols, drop = FALSE]
  })
  tab <- tibble::as_tibble(do.call(rbind, rows))
  for (n in setdiff(names(tab), c("model", "engine", "method")))
    tab[[n]] <- as.numeric(tab[[n]])
  eff_criterion <- criterion %||% "rmse"
  unc <- .gs_criterion_uncertainty(
    lapply(cvs, function(x) x@predictions), eff_criterion,
    level = level, n_boot = n_boot, seed = seed)
  tab <- cbind(tab, uncertainty_criterion = eff_criterion, unc$table)
  if (rank) {
    criterion <- criterion %||% "rmse"
    if (!criterion %in% names(tab))
      .gs_abort("Criterion unavailable.", "agrigeostat_error_compare")
    spec <- .gs_criterion_spec(criterion)
    if (is.null(spec))
      .gs_abort(sprintf(paste0(
        "Criterion '%s' has no declared direction/target, so ",
        "ranking by it would be an arbitrary ascending sort. ",
        "Rank by a criterion with a declared direction ",
        "(rmse/mae/crps/interval_score_95 lower; me at 0; ",
        "rms_std at 1; coverage_50/80/90/95 at nominal; ",
        "r2 higher), or read the unranked table."),
        criterion), "agrigeostat_error_compare")
    score <- .gs_criterion_score(tab[[criterion]], spec)
    tab <- tab[order(score, na.last = TRUE), , drop = FALSE]
  }
  GeoStatCompare(table = tibble::as_tibble(tab),
    criterion = if (is.null(criterion)) character() else criterion,
    metadata = list(ranked = rank,
      uncertainty_criterion = eff_criterion,
      criterion_uncertainty_method = unc$method,
      criterion_uncertainty_paired = unc$paired,
      models = lapply(cvs, function(x) list(
        estimand_type = x@metadata$estimand_type,
        estimand_status = x@metadata$estimand_status,
        scheme = x@metadata$scheme,
        calibration_summary = x@metadata$calibration_summary))))
}
