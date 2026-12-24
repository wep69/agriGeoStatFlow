# Cross-validation metrics never hide missing predictions: when any
# prediction/observation is non-finite the headline metrics are NA and
# the counts are reported; complete-case values are kept in *_complete
# columns for diagnosis only and are never used for ranking.
.gs_metrics <- function(obs, pred, se = NULL) {
  obs <- as.numeric(obs); pred <- as.numeric(pred)
  e <- pred - obs
  ok <- is.finite(obs) & is.finite(pred)
  n <- length(obs); n_ok <- sum(ok); n_miss <- n - n_ok
  has_se <- !is.null(se) && length(se) == n && any(is.finite(se))
  se_ok <- if (has_se) ok & is.finite(se) & se > 0 else rep(FALSE, n)
  comp <- function(v) if (n_ok) v else NA_real_
  # Phase 3A probabilistic scores (Gaussian plug-in from stored SE).
  # They obey the same headline rule: any missing prediction, or any
  # row without a usable SE, makes them NA rather than a
  # complete-case score that could reward missingness. Without SE
  # they are NA with the reason in metadata$calibration, never
  # invented from point predictions.
  prob_ok <- has_se && n_miss == 0L && all(se_ok)
  crps_rows <- if (has_se) .gs_crps_gaussian(obs, pred, se) else rep(NA_real_, n)
  pit <- if (has_se) .gs_pit_gaussian(obs, pred, se) else rep(NA_real_, n)
  zz <- stats::qnorm(0.975)
  iscore <- if (has_se) .gs_interval_score(obs, pred - zz * se,
                                           pred + zz * se, 0.95)
            else rep(NA_real_, n)
  pit_s <- .gs_pit_summary(pit[se_ok])
  cov_at <- function(level) if (prob_ok)
    mean(abs(e) <= stats::qnorm(1 - (1 - level) / 2) * se) else NA_real_
  tibble::tibble(
    me = if (n_miss == 0L) mean(e) else NA_real_,
    rmse = if (n_miss == 0L) sqrt(mean(e^2)) else NA_real_,
    mae = if (n_miss == 0L) mean(abs(e)) else NA_real_,
    mean_se = if (has_se && all(is.finite(se[ok]))) mean(se[ok]) else NA_real_,
    rms_std = if (prob_ok) sqrt(mean((e / se)^2)) else NA_real_,
    coverage_50 = cov_at(0.5),
    coverage_80 = cov_at(0.8),
    coverage_90 = cov_at(0.9),
    coverage_95 = cov_at(0.95),
    crps = if (prob_ok) mean(crps_rows) else NA_real_,
    mcse_crps = if (prob_ok && n > 1L) stats::sd(crps_rows) / sqrt(n)
                else NA_real_,
    interval_score_95 = if (prob_ok) mean(iscore) else NA_real_,
    pit_mean = if (prob_ok) pit_s$pit_mean else NA_real_,
    pit_sd = if (prob_ok) pit_s$pit_sd else NA_real_,
    pit_ks = if (prob_ok) pit_s$pit_ks else NA_real_,
    me_complete = comp(mean(e[ok])),
    rmse_complete = comp(sqrt(mean(e[ok]^2))),
    crps_complete = if (any(is.finite(crps_rows)))
      mean(crps_rows[is.finite(crps_rows)]) else NA_real_,
    n = n, n_used = n_ok, n_missing_prediction = n_miss,
    n_missing_se = if (has_se) sum(ok & !se_ok) else n_ok
  )
}

# Attach per-row probabilistic scores and train-test NN distances to
# a CV predictions frame, and build the calibration/estimand/NN
# metadata. `nn` is a data.frame(row_id, rep, fold, nn_dist) or NULL.
.gs_cv_enrich <- function(p, levels = c(0.5, 0.8, 0.9, 0.95),
                          source = "gaussian_plugin_se_from_cv_se",
                          nn = NULL, prediction_nn = NULL) {
  p <- as.data.frame(p)
  has_se <- "se" %in% names(p) && any(is.finite(p$se))
  if (has_se) {
    p$pit <- .gs_pit_gaussian(p$observed, p$predicted, p$se)
    p$crps <- .gs_crps_gaussian(p$observed, p$predicted, p$se)
    zz <- stats::qnorm(0.975)
    p$interval_score_95 <- .gs_interval_score(
      p$observed, p$predicted - zz * p$se, p$predicted + zz * p$se, 0.95)
    cal <- .gs_calibration_gaussian(p$observed, p$predicted, p$se,
                                    levels = levels, source = source)
  } else {
    p$pit <- NA_real_; p$crps <- NA_real_; p$interval_score_95 <- NA_real_
    cal <- list(table = NULL,
                summary = list(source = "none_no_stored_se",
                               status = paste0(
                                 "No prediction SE is stored for these ",
                                 "held-out rows, so CRPS/interval ",
                                 "score/PIT/coverage are not computed; ",
                                 "point-error metrics only.")))
  }
  if (!is.null(nn) && nrow(nn)) {
    key_p <- paste(p$row_id, p$rep %||% 1L, p$fold %||% 1L)
    key_n <- paste(nn$row_id, nn$rep, nn$fold)
    p$nn_dist <- nn$nn_dist[match(key_p, key_n)]
  } else if (!"nn_dist" %in% names(p)) p$nn_dist <- NA_real_
  # MCSE basis declared with the actual counts: rows can repeat a
  # location (reps, duplicated coordinates), so the binomial/row
  # MCSE is optimistic beyond fold correlation alone.
  if (is.list(cal$summary)) {
    cal$summary$n_rows <- nrow(p)
    cal$summary$n_unique_locations <- if ("row_id" %in% names(p))
      length(unique(p$row_id)) else nrow(p)
    cal$summary$n_reps <- if ("rep" %in% names(p))
      length(unique(p$rep)) else 1L
  }
  nn_sum <- .gs_nn_summary(p$nn_dist, prediction_nn,
                           weighting = "held_out_rows")
  list(predictions = tibble::as_tibble(p), calibration = cal$table,
       calibration_summary = cal$summary, nn_distances = nn_sum,
       nn_wasserstein1 = attr(nn_sum, "wasserstein1"),
       nn_wasserstein1_weighting = "held_out_rows")
}

.gs_cv_metrics_checked <- function(p, metrics, context = "gs_cv()") {
  met <- .gs_metrics(p$observed, p$predicted,
                     if ("se" %in% names(p) && !all(is.na(p$se))) p$se else NULL)
  unknown <- setdiff(metrics, names(met))
  if (length(unknown))
    .gs_abort(paste0("Unknown metric(s): ", paste(unknown, collapse = ", "),
                     ". Available: ", paste(names(met), collapse = ", "), "."),
              "agrigeostat_error_cv")
  if (met$n_missing_prediction > 0L)
    .gs_warn(sprintf("%s: %d of %d held-out predictions are missing/non-finite; headline metrics are NA (complete-case values are in *_complete columns) so missing predictions can never improve a score.",
                     context, met$n_missing_prediction, met$n),
             "agrigeostat_warning_cv")
  keep <- unique(c(metrics, "n", "n_used", "n_missing_prediction"))
  list(metrics = met[, keep, drop = FALSE], full = met)
}

# The fold refit is faithful to the declared specification: same method,
# covariates, neighborhood and options; the variogram family, kappa and
# anisotropy come from the declared spec and are re-estimated on the
# training fold only (fit = FALSE keeps the declared fixed parameters).
# An automatic (NULL) variogram is re-selected inside the fold. Nothing
# estimated on the full data leaks into a fold.
.gs_fold_variogram_spec <- function(object, train) {
  v <- object@spec@variogram
  if (.gs_is_s7(v, VariogramSpec)) {
    if (isTRUE(object@spec@options$auto_anisotropy)) {
      aa <- .gs_auto_aniso(train, object@response)
      if (is.null(aa))
        .gs_abort("Automatic anisotropy estimation failed inside a CV fold.",
                  "agrigeostat_error_cv")
      v <- vgm_spec(v@models, nugget = if (length(v@nugget)) v@nugget else NULL,
                    psill = if (length(v@psill)) v@psill else NULL,
                    range = if (length(v@range)) v@range else NULL,
                    kappa = if (length(v@kappa)) v@kappa else NULL,
                    anisotropy = aa$spec, fit = v@fit)
    }
    return(v)
  }
  if (.gs_is_s7(v, GeoStatVariogramFit)) {
    # A fitted variogram supplied by the user: refit its spec on the fold
    # when it was declared fittable; a fixed (fit = FALSE) model is used
    # as declared, which is recorded in the CV estimand.
    if (isTRUE(v@spec@fit)) return(v@spec)
    return(v)
  }
  NULL
}

.gs_refit_fold <- function(object, train, test, test_idx = NULL) {
  fold_options <- object@spec@options
  fold_options$variogram_envelope <- NULL
  sp <- GeoStatSpec(data = train, response = object@spec@response,
                    covariates = object@spec@covariates,
                    geometry = object@spec@geometry,
                    variogram = .gs_fold_variogram_spec(object, train),
                    neighborhood = object@spec@neighborhood,
                    transform = object@spec@transform,
                    engine = object@spec@engine,
                    options = fold_options)
  fit <- suppressWarnings(gs_fit(sp))
  pr <- suppressWarnings(gs_predict(fit, test))
  pred <- as.numeric(pr$prediction)
  se <- if ("se" %in% names(pr)) as.numeric(pr$se) else rep(NA_real_, nrow(test))
  obs <- as.numeric(test[[object@response]])
  xy <- .gs_coords(test)
  tibble::tibble(row_id = if (is.null(test_idx)) seq_len(nrow(test)) else as.integer(test_idx),
                 x = xy[,1], y = xy[,2],
                 observed = obs, predicted = pred, se = se,
                 error = pred - obs,
                 std_error = ifelse(is.finite(se) & se > 0, (pred - obs) / se, NA_real_))
}

.gs_cv_spatial <- function(object, scheme, seed) {
  folds <- .gs_spatial_folds(object@data, scheme, seed)
  ans <- vector("list", length(folds))
  for (i in seq_along(folds)) {
    f <- folds[[i]]
    z <- .gs_refit_fold(object, object@data[f$train,], object@data[f$test,], f$test)
    z$fold <- f$fold; z$rep <- f$rep
    z$n_train <- length(f$train); z$n_test <- length(f$test)
    ans[[i]] <- z
  }
  list(predictions = do.call(rbind, ans),
       nn = .gs_fold_nn(.gs_coords(object@data), folds),
       nndm_diagnostics = attr(folds, "nndm_diagnostics"))
}

# Leave-one-location-out: duplicated coordinates leave together and the
# variogram is re-estimated without the held-out location.
.gs_cv_loo <- function(object) {
  key <- .gs_coord_key(object@data)
  groups <- split(seq_len(nrow(object@data)), key)
  ans <- vector("list", length(groups))
  for (i in seq_along(groups)) {
    test_idx <- groups[[i]]
    train_idx <- setdiff(seq_len(nrow(object@data)), test_idx)
    if (length(train_idx) < 5L && object@method != "idw")
      .gs_abort("Leave-one-out training folds have fewer than five observations.",
                "agrigeostat_error_cv")
    z <- .gs_refit_fold(object, object@data[train_idx,], object@data[test_idx,], test_idx)
    z$fold <- i; z$rep <- 1L
    z$n_train <- length(train_idx); z$n_test <- length(test_idx)
    ans[[i]] <- z
  }
  folds <- lapply(seq_along(groups), function(i)
    list(train = setdiff(seq_len(nrow(object@data)), groups[[i]]),
         test = groups[[i]], rep = 1L, fold = i))
  list(predictions = do.call(rbind, ans),
       nn = .gs_fold_nn(.gs_coords(object@data), folds),
       nndm_diagnostics = NULL)
}

.gs_cv_estimand <- function(object, scheme_label, estimand_info = NULL) {
  fixed <- .gs_is_s7(object@spec@variogram, GeoStatVariogramFit) &&
    !isTRUE(object@spec@variogram@spec@fit)
  paste0(scheme_label,
         " refit cross-validation: the declared model (method, variogram family, ",
         "kappa, anisotropy, neighborhood, options) is refitted on training folds only; ",
         if (fixed) "the user-supplied fixed variogram (fit = FALSE) is held at its declared values in every fold."
         else "variogram parameters (and automatic family/anisotropy selection, when declared) are re-estimated inside each training fold, so no full-data estimate leaks into held-out predictions.",
         " Duplicated coordinates share a fold. The estimand is out-of-fold prediction error at held-out locations under this refit protocol, not the error of the full-data fit.",
         if (!is.null(estimand_info)) paste0(" ", estimand_info$text) else "")
}

.gs_cv_ltlo <- function(object, scheme) {
  if(object@method!="st") .gs_abort("`spcv_ltlo()` requires a fitted spatiotemporal model.","agrigeostat_error_resampling")
  original<-object@variogram_fit@data; st<-object@provenance$st_spec; cov<-object@provenance$covariance; folds<-.gs_ltlo_folds(original,st,scheme); ans<-vector("list",length(folds))
  for(i in seq_along(folds)){f<-folds[[i]];tr<-original[f$train,];te<-original[f$test,];emp<-gs_variogram_st(tr,object@response,st);fit<-gs_fit_st(emp,covariance=cov);pr<-gs_predict_st(fit,te);se<-tryCatch(gs_predict_st(fit,te,type="se")$se,error=function(e)rep(NA_real_,nrow(te)));xy_te<-tryCatch(sf::st_coordinates(te)[,1:2,drop=FALSE],error=function(e)matrix(NA_real_,nrow(te),2L));ans[[i]]<-tibble::tibble(row_id=as.integer(f$test),x=xy_te[,1],y=xy_te[,2],observed=te[[object@response]],predicted=pr$prediction,se=se,error=pr$prediction-te[[object@response]],std_error=(pr$prediction-te[[object@response]])/se,fold=i,rep=1L,n_train=length(f$train),n_test=length(f$test))};do.call(rbind,ans)
}

.gs_cv_ml_object <- function(object, scheme, seed = NULL) {
  if (!.gs_is_s7(scheme, SpatialCVSpec))
    .gs_abort("Geo-ML cross-validation requires a SpatialCVSpec. To retrieve the validation already run by gs_ml(), use `scheme = 'stored'`.", "agrigeostat_error_ml")
  cv <- .gs_ml_cv(object@data, object@response, object@provenance$predictors, object@spec, scheme, seed)
  p <- cv$predictions
  p$se <- NA_real_
  p$std_error <- NA_real_
  list(predictions = p, nn = cv$nn,
       nndm_diagnostics = attr(cv$folds, "nndm_diagnostics"))
}

.gs_cv_rk_object <- function(object, scheme, seed = NULL) {
  if (!.gs_is_s7(scheme, SpatialCVSpec) || scheme@method == "ltlo")
    .gs_abort("Residual-kriging validation requires a 2D SpatialCVSpec.", "agrigeostat_error_ml")
  folds <- .gs_spatial_folds(object@data, scheme, seed)
  base_ml <- object@engine_fit$ml_fit
  ans <- vector("list", length(folds))
  for (i in seq_along(folds)) {
    f <- folds[[i]]
    train <- object@data[f$train, ]
    test <- object@data[f$test, ]
    inner_seed <- if (is.null(seed)) NULL else seed + 1000L + i
    ml_i <- gs_ml(train, object@response, base_ml@provenance$predictors, learner = base_ml@spec, resampling = scheme, seed = inner_seed)
    rk_i <- gs_residual_kriging(ml_i, crossfit = TRUE)
    pr <- gs_predict(rk_i, test, type = "prediction",
                     aoa = "skip_declared",
                     aoa_skip_reason = "internal CV fold prediction; AOA is assessed on the final fitted model, not per fold")
    pred <- as.numeric(pr$prediction)
    obs <- as.numeric(test[[object@response]])
    ans[[i]] <- tibble::tibble(row_id = as.integer(f$test), x = .gs_coords(test)[,1], y = .gs_coords(test)[,2], observed = obs, predicted = pred, se = NA_real_, error = pred - obs, std_error = NA_real_, fold = f$fold, rep = f$rep, n_train = length(f$train), n_test = length(f$test))
  }
  list(predictions = do.call(rbind, ans),
       nn = .gs_fold_nn(.gs_coords(object@data), folds),
       nndm_diagnostics = attr(folds, "nndm_diagnostics"))
}

#' Cross-validate a fitted geostatistical model
#'
#' The declared model is refitted inside each training fold: variogram
#' family, kappa, anisotropy, neighborhood and method options come from
#' the specification, and variogram parameters are re-estimated without
#' the held-out data (a user-supplied `fit = FALSE` variogram is held at
#' its declared values, recorded in `metadata$estimand`). Duplicated
#' coordinates share a fold. `predictions` carry `row_id` (row in the
#' fitted data), coordinates `x`/`y`, per-row probabilistic scores
#' (`pit`, `crps`, `interval_score_95`, Gaussian plug-in from the
#' stored SE; NA when no SE is stored) and `nn_dist` (distance from
#' each held-out row to its nearest training location) for every
#' held-out row. Metrics are NA, with counts reported, when any
#' held-out prediction is missing; probabilistic metrics
#' (`coverage_50/80/90/95`, `crps`, `interval_score_95`, `pit_mean`,
#' `pit_sd`, `pit_ks`) are additionally NA when any row lacks a usable
#' SE. `metadata$calibration` stores coverage/interval score by level
#' with binomial MCSE, and `metadata$nn_distances` the train-test
#' nearest-neighbour distance distribution.
#'
#' The validation estimand is declared in `metadata$estimand_type`
#' (`"interpolation"`, `"held_out_blocks"` or
#' `"extrapolation_new_area"`) and `metadata$estimand`. Declare
#' `estimand =` via `...` or in the `spcv_*()` spec; declaring
#' extrapolation without NNDM/kNNDM distance matching
#' (`nndm = list(mode = "knndm", prediction_xy = ...)` in the spec)
#' warns and is recorded, because block holdout at short train-test
#' distances does not by itself estimate new-area error. Calibration
#' levels are declared with `levels =` via `...`. The seed declared
#' in a `spcv_*()` spec is honoured when `seed` is not supplied, and
#' the same seed yields identical (paired) folds across compared
#' models.
#' @export
gs_cv <- function(object,scheme="loo",metrics=c("me","rmse","mean_se","rms_std"),seed=NULL,...){
  if(!.gs_is_s7(object,GeoStatFit)) .gs_abort("`object` must be GeoStatFit.","agrigeostat_error_cv")
  dots<-list(...)
  unknown<-setdiff(names(dots),c("levels","estimand"))
  if(length(unknown)) .gs_abort(paste0("Unknown gs_cv() argument(s): ",paste(unknown,collapse=", "),". Declare `levels`/`estimand` here; fold construction (including `nndm`) is declared in the spcv_*() spec."),"agrigeostat_error_cv")
  levels<-.gs_check_levels(dots$levels %||% c(0.5,0.8,0.9,0.95))
  declared_estimand<-dots$estimand %||% NULL
  finish<-function(res, scheme_label, estimand_info, eff_seed,
                   prediction_nn=NULL, extra=list()){
    enr<-.gs_cv_enrich(res$predictions, levels=levels, nn=res$nn,
                       prediction_nn=prediction_nn)
    p<-enr$predictions
    mc<-.gs_cv_metrics_checked(p,metrics)
    # Condition the estimand status on realised matching quality:
    # relaxed folds / large relative Wasserstein-1 warn and the
    # status stops claiming distance matching.
    old_text<-estimand_info$text
    estimand_info<-.gs_estimand_finalize(estimand_info,
                                         res$nndm_diagnostics)
    if(!is.null(estimand_info$matching_warning))
      .gs_warn(estimand_info$matching_warning,"agrigeostat_warning_cv")
    if(!is.null(extra$estimand) && !identical(old_text,estimand_info$text))
      extra$estimand<-sub(old_text,estimand_info$text,extra$estimand,
                          fixed=TRUE)
    GeoStatCV(predictions=p,metrics=mc$metrics,engine=object@engine,
      method=object@method,
      metadata=c(list(scheme=scheme_label,seed=eff_seed,n=nrow(p),
        folds=length(unique(interaction(p$rep %||% 1L,p$fold %||% 1L))),
        paired_folds=TRUE,
        estimand_type=estimand_info$type,
        estimand_status=estimand_info$status,
        calibration=enr$calibration,
        calibration_summary=enr$calibration_summary,
        nn_distances=enr$nn_distances,
        nn_wasserstein1=enr$nn_wasserstein1,
        nn_wasserstein1_weighting=enr$nn_wasserstein1_weighting,
        nn_wasserstein1_unique_location=
          if(!is.null(res$nndm_diagnostics))
            res$nndm_diagnostics$wasserstein1 else NA_real_,
        estimand_matching_quality=estimand_info$matching_quality,
        nndm_diagnostics=res$nndm_diagnostics),extra))
  }
  if(identical(scheme,"stored")){
    if(object@method!="ml") .gs_abort("`scheme = 'stored'` is available for pure gs_ml() fits only.","agrigeostat_error_ml")
    p<-object@provenance$cv_predictions
    if(is.null(p)||!nrow(p)) .gs_abort("Stored Geo-ML cross-validation predictions are unavailable.","agrigeostat_error_ml")
    if(!"se" %in% names(p)) p$se<-NA_real_
    if(!"std_error" %in% names(p)) p$std_error<-NA_real_
    rs<-object@provenance$resampling
    nndm<-if(.gs_is_s7(rs,SpatialCVSpec)) .gs_parse_nndm(rs@options$nndm) else NULL
    info<-.gs_estimand_info(if(.gs_is_s7(rs,SpatialCVSpec)) rs@method else "blocks",
      declared_estimand %||% (if(.gs_is_s7(rs,SpatialCVSpec)) rs@options$estimand else NULL),
      if(!is.null(nndm)) nndm$mode else NULL)
    if(identical(info$status,"declared_extrapolation_without_distance_matching"))
      .gs_warn(info$text,"agrigeostat_warning_cv")
    nn<-if(all(c("row_id","nn_dist") %in% names(p)))
      data.frame(row_id=p$row_id,rep=p$rep %||% 1L,fold=p$fold %||% 1L,
                 nn_dist=p$nn_dist) else NULL
    pred_nn<-if(!is.null(nndm))
      .gs_nn_dist(nndm$prediction_xy,.gs_coords(object@data)) else NULL
    return(finish(list(predictions=p,nn=nn,
      nndm_diagnostics=object@provenance$nndm_diagnostics),
      "stored_spatial",info,object@provenance$seed,
      prediction_nn=pred_nn,
      extra=list(resampling=rs,
        estimand=paste0("Stored spatial cross-validation from gs_ml(); ",
                        info$text))))
  }
  if(.gs_is_s7(scheme,SpatialCVSpec)){
    eff_seed <- if(!is.null(seed)) seed else if(length(scheme@seed)) scheme@seed else NULL
    nndm<-.gs_parse_nndm(scheme@options$nndm)
    info<-.gs_estimand_info(scheme@method,
      declared_estimand %||% scheme@options$estimand,
      if(!is.null(nndm)) nndm$mode else NULL)
    if(identical(info$status,"declared_extrapolation_without_distance_matching"))
      .gs_warn(info$text,"agrigeostat_warning_cv")
    if(object@method=="ml") res<-.gs_cv_ml_object(object,scheme,eff_seed)
    else if(object@method=="rk") res<-.gs_cv_rk_object(object,scheme,eff_seed)
    else if(scheme@method=="ltlo"){
      if(object@method!="st") .gs_abort("`spcv_ltlo()` requires a fitted spatiotemporal model.","agrigeostat_error_resampling")
      res<-list(predictions=.gs_cv_ltlo(object,scheme),nn=NULL,
                nndm_diagnostics=NULL)
    } else {
      if(object@method=="st") .gs_abort("Spatial-only CV specifications are not applied to ST fits; use spcv_ltlo().","agrigeostat_error_resampling")
      if(!object@method%in%c("ok","sk","uk","block","idw"))
        .gs_abort(paste0("`gs_cv()` does not cross-validate `",object@method,"` fits. Use `gs_validate()` with a partition from `gs_subset()` for a held-out, refit-based estimate."),"agrigeostat_error_cv")
      res<-.gs_cv_spatial(object,scheme,eff_seed)
    }
    pred_nn<-if(!is.null(nndm))
      .gs_nn_dist(nndm$prediction_xy,.gs_coords(object@data)) else NULL
    return(finish(res,scheme@method,info,eff_seed,
      prediction_nn=pred_nn,
      extra=list(estimand=if(object@method %in% c("ml","rk"))
        paste0("Spatial (",scheme@method,") refit cross-validation of the declared learner/residual-kriging protocol; preprocessing and tuning declared in the learner spec are refit inside folds. ",info$text)
        else .gs_cv_estimand(object,paste0("Spatial (",scheme@method,")"),info))))
  }
  if(object@method%in%c("ml","rk")) .gs_abort("Geo-ML and residual-kriging fits require spatial validation. Use a SpatialCVSpec; for pure gs_ml() fits, `scheme = 'stored'` retrieves the validation already performed.","agrigeostat_error_ml")
  if(!identical(scheme,"loo")) .gs_abort("Use `scheme = 'loo'`, `scheme = 'stored'` for gs_ml(), or a SpatialCVSpec created by spcv_*().","agrigeostat_error_cv")
  if(object@method=="st") .gs_abort("LOO through gs_cv() is not enabled for ST fits; use spcv_ltlo().","agrigeostat_error_cv")
  if(!object@method%in%c("ok","sk","uk","block","idw"))
    .gs_abort(paste0("`gs_cv()` does not cross-validate `",object@method,"` fits. Use `gs_validate()` with a partition from `gs_subset()` for a held-out, refit-based estimate."),"agrigeostat_error_cv")
  if(object@method=="block") .gs_warn("Block-fit cross-validation evaluates point-support predictions at held-out locations, not block averages.","agrigeostat_warning_cv")
  info<-.gs_estimand_info("loo",declared_estimand)
  if(identical(info$status,"declared_extrapolation_without_distance_matching"))
    .gs_warn(info$text,"agrigeostat_warning_cv")
  finish(.gs_cv_loo(object),"loo",info,seed,
    extra=list(estimand=.gs_cv_estimand(object,"Leave-one-location-out",info)))
}
