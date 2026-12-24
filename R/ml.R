
# Phase 3A anti-leakage guard (strengthened in 1.2.0.9002 after
# blind verification). Errors are explicit and named; the returned
# guard record travels in the fit provenance. The guard is a set of
# declared checks, NOT a proof of no leakage: the status never
# reads "passed" absolutely, and the limitation (a sufficiently
# noised/non-monotone derivation, or leakage through an unobserved
# channel, cannot be detected from the training frame alone) is
# recorded in the guard and in NEWS/Rd.
#
# Response-copy checks per numeric predictor: |Pearson| and
# |Spearman| against the response (Spearman catches exact monotone
# derivations such as log/rank/square-root of a positive response,
# which Pearson at 0.9999 missed), plus Pearson against y^2 and
# |y - median(y)| for simple non-monotone derivations. Error above
# 0.999, warning/record above 0.99.
# Coordinate checks per numeric predictor: declared names, exact
# values, |Pearson|/|Spearman| against each coordinate (affine
# rescaling/shift and rank transforms), and R^2 of the predictor
# regressed on (x, y) (rotations and other exact linear coordinate
# combinations; noisy coordinates with small noise). Error above
# the declared thresholds unless allow_coordinate_predictors.
.gs_ml_leakage_guard <- function(data, response, predictors, learner) {
  d <- sf::st_drop_geometry(data)
  y <- as.numeric(d[[response]])
  xy <- .gs_coords(data)
  has_pp <- !is.null(learner@options$preprocess)
  guard <- list(
    response_copy_check = "no_copy_detected_by_declared_checks",
    response_copy_limitation = paste0(
      "Declared checks only (Pearson/Spearman vs response, ",
      "Pearson vs y^2 and |y-median|, coordinate name/value/",
      "correlation/linear-R2): a sufficiently noised or ",
      "non-monotone derivation of the response or coordinates, ",
      "or leakage through an unobserved channel, cannot be ",
      "detected from the training frame alone. ",
      "'no_copy_detected_by_declared_checks' is not a proof ",
      "that no leakage exists."),
    coordinate_predictors = character(),
    suspected_coordinate_predictors = character(),
    suspected_response_copies = character(),
    duplicate_predictors = character(),
    preprocess = if (has_pp)
      "declared_function_called_inside_folds_transductive_use_of_test_predictors_not_preventable"
    else "none",
    preprocess_limitation = if (has_pp) paste0(
      "preprocess(train, test) receives the test predictors, so ",
      "the package cannot prevent transductive use of the test ",
      "distribution (e.g. centring by the test mean). The CV ",
      "estimand is inductive only if the function uses ",
      "training-fold statistics exclusively; a batch-dependence ",
      "probe is recorded in preprocess_batch_probe. Row count, ",
      "row order (when the injected row-id column or rownames ",
      "are retained) and an unchanged training response are ",
      "validated on every call.") else NULL,
    tuning = "declared_in_learner_spec; gs_ml_tune() selection is not external performance")
  safe_cor <- function(a, b, method = "pearson") {
    if (stats::sd(a) == 0 || stats::sd(b) == 0) return(0)
    r <- suppressWarnings(stats::cor(a, b, method = method))
    if (is.finite(r)) r else 0
  }
  checks <- list()
  coord_names <- c("x", "y", "lon", "lat", "longitude", "latitude",
                   "easting", "northing", "coord_x", "coord_y",
                   "X", "Y")
  for (pr in predictors) {
    v <- d[[pr]]
    if (!is.numeric(v)) {
      checks[[pr]] <- list(type = class(v)[1],
                           checked = "name_only_non_numeric")
      if (pr %in% coord_names)
        guard$coordinate_predictors <-
          c(guard$coordinate_predictors, pr)
      next
    }
    v <- as.numeric(v)
    r_pear <- safe_cor(v, y)
    r_spear <- safe_cor(v, y, "spearman")
    r_y2 <- safe_cor(v, (y - mean(y))^2)
    r_yabs <- safe_cor(v, abs(y - stats::median(y)))
    copy_stat <- max(abs(c(r_pear, r_spear, r_y2, r_yabs)))
    # Coordinate derivation statistics.
    r_x <- safe_cor(v, xy[, 1]); r_y <- safe_cor(v, xy[, 2])
    rho_x <- safe_cor(v, xy[, 1], "spearman")
    rho_y <- safe_cor(v, xy[, 2], "spearman")
    coord_r2 <- 0
    if (stats::sd(v) > 0 && nrow(xy) > 3L) {
      fit <- tryCatch(stats::lm.fit(cbind(1, xy), v),
                      error = function(e) NULL)
      if (!is.null(fit))
        coord_r2 <- 1 - sum(fit$residuals^2) /
          sum((v - mean(v))^2)
    }
    coord_stat <- max(abs(c(r_x, r_y, rho_x, rho_y)))
    exact_coord <- isTRUE(all.equal(v, xy[, 1], tolerance = 1e-9,
                                    check.attributes = FALSE)) ||
      isTRUE(all.equal(v, xy[, 2], tolerance = 1e-9,
                       check.attributes = FALSE))
    checks[[pr]] <- list(
      pearson_response = r_pear, spearman_response = r_spear,
      pearson_response_sq = r_y2, pearson_response_absdev = r_yabs,
      pearson_x = r_x, pearson_y = r_y,
      spearman_x = rho_x, spearman_y = rho_y,
      coordinate_linear_r2 = coord_r2)
    if (copy_stat > 0.999)
      .gs_abort(sprintf(paste0(
        "Predictor '%s' is (numerically) derived from the ",
        "response '%s' (max |Pearson|/|Spearman|/transformed-",
        "response correlation = %.6f > 0.999): target leakage, ",
        "including monotone (log/rank) and lightly noised ",
        "copies. Remove it; a predictor derived from the ",
        "response cannot be validated honestly."),
        pr, response, copy_stat), "agrigeostat_error_ml")
    if (copy_stat > 0.99) {
      guard$suspected_response_copies <-
        c(guard$suspected_response_copies, pr)
      .gs_warn(sprintf(paste0(
        "Predictor '%s' correlates with the response '%s' at ",
        "%.4f (> 0.99 by Pearson/Spearman/transformed-response ",
        "checks): possible lightly noised or transformed ",
        "response copy. It is not refused at this level, but ",
        "the suspicion is recorded in the leakage guard; ",
        "verify its provenance before trusting validation."),
        pr, response, copy_stat), "agrigeostat_warning_ml")
    }
    is_coord <- pr %in% coord_names || exact_coord ||
      coord_stat > 0.999 || coord_r2 > 0.9999
    if (is_coord)
      guard$coordinate_predictors <-
        c(guard$coordinate_predictors, pr)
    else if (coord_stat > 0.99 || coord_r2 > 0.99) {
      guard$suspected_coordinate_predictors <-
        c(guard$suspected_coordinate_predictors, pr)
      if (!isTRUE(learner@options$allow_coordinate_predictors))
        .gs_warn(sprintf(paste0(
          "Predictor '%s' is almost a function of the ",
          "coordinates (max |correlation| with x/y = %.4f, ",
          "linear R2 on (x, y) = %.4f): possible transformed/",
          "noised coordinate. It is not refused at this level, ",
          "but the suspicion is recorded in the leakage guard."),
          pr, coord_stat, coord_r2), "agrigeostat_warning_ml")
    }
  }
  guard$predictor_checks <- checks
  if (length(predictors) > 1L) {
    for (i in seq_len(length(predictors) - 1L))
      for (j in (i + 1L):length(predictors)) {
        a <- d[[predictors[i]]]; b <- d[[predictors[j]]]
        if (identical(a, b))
          .gs_abort(sprintf(paste0(
            "Predictors '%s' and '%s' are identical columns ",
            "(duplicated predictor). Drop one explicitly."),
            predictors[i], predictors[j]), "agrigeostat_error_ml")
        if (is.numeric(a) && is.numeric(b) &&
            abs(safe_cor(as.numeric(a), as.numeric(b),
                         "spearman")) > 0.9999)
          .gs_warn(sprintf(paste0(
            "Predictors '%s' and '%s' are monotone transforms ",
            "of each other (|Spearman| > 0.9999): duplicated ",
            "information recorded in the leakage guard."),
            predictors[i], predictors[j]), "agrigeostat_warning_ml")
      }
  }
  if (length(guard$coordinate_predictors)) {
    if (!isTRUE(learner@options$allow_coordinate_predictors))
      .gs_abort(sprintf(paste0(
        "Coordinate predictor(s) %s are refused by default ",
        "(by name, exact value, correlation/monotone transform ",
        "of a coordinate, or exact linear combination of ",
        "coordinates): coordinates encode location identity, ",
        "inflate spatial validation for new-area estimands and ",
        "extrapolate arbitrarily outside the sample. If the ",
        "declared estimand is interpolation and AOA control is ",
        "applied, declare ml_ranger(..., ",
        "allow_coordinate_predictors = TRUE)."),
        paste(guard$coordinate_predictors, collapse = ", ")),
        "agrigeostat_error_ml")
    .gs_warn(sprintf(paste0(
      "Coordinate predictor(s) %s declared with ",
      "allow_coordinate_predictors = TRUE: validation estimates ",
      "interpolation geometry only; AOA control on prediction is ",
      "required before any new-area reading."),
      paste(guard$coordinate_predictors, collapse = ", ")),
      "agrigeostat_warning_ml")
  }
  if (has_pp) {
    guard$preprocess_batch_probe <-
      .gs_ml_preprocess_probe(learner, d, response, predictors)
    if (identical(guard$preprocess_batch_probe$status,
                  "batch_dependent"))
      .gs_warn(paste0(
        "Declared `preprocess` is batch-dependent (probe: the ",
        "transformed value of a row changes with the other rows ",
        "in the test batch): it uses test-distribution ",
        "information (transductive), so cross-validation does ",
        "not estimate inductive prediction error and single-row ",
        "prediction differs from batch prediction. Recorded in ",
        "the leakage guard; rewrite it to use training-fold ",
        "statistics only for an inductive estimand."),
        "agrigeostat_warning_ml")
  }
  dup <- .gs_duplicate_status(data, response)
  guard$duplicates <- dup
  if (dup$n_duplicated_rows > 0L && isTRUE(dup$conflicting))
    .gs_warn(sprintf(paste0(
      "gs_ml(): %d row(s) share coordinates at %d location(s) with ",
      "conflicting response values. Duplicated locations are kept ",
      "together in CV folds (no location is in train and test at ",
      "once); consider replicate aggregation/measurement-error ",
      "declaration."), dup$n_duplicated_rows,
      dup$n_duplicated_locations), "agrigeostat_warning_ml")
  guard
}

# Batch-dependence (transduction) probe for a declared preprocess:
# transform a small probe batch and its first row alone, with the
# same training frame; if the first row's transformed predictors
# differ, the function uses test-batch information. Probe failures
# are recorded, not hidden, and do not by themselves block fitting
# (the per-call contract validation still applies in folds).
.gs_ml_preprocess_probe <- function(learner, d, response, predictors) {
  train_df <- d[, c(response, predictors), drop = FALSE]
  k <- min(10L, nrow(d))
  probe <- d[seq_len(k), predictors, drop = FALSE]
  ans <- tryCatch({
    batch <- .gs_ml_preprocess(learner, train_df, probe,
                               predictors, response)$test
    single <- .gs_ml_preprocess(learner, train_df,
                                probe[1, , drop = FALSE],
                                predictors, response)$test
    num <- predictors[vapply(batch[predictors], is.numeric,
                             logical(1))]
    if (!length(num))
      list(status = "not_probed_no_numeric_predictors")
    else {
      dif <- max(abs(as.numeric(batch[1, num]) -
                       as.numeric(single[1, num])))
      scale <- max(1, max(abs(as.numeric(batch[1, num]))))
      list(status = if (is.finite(dif) && dif > 1e-8 * scale)
             "batch_dependent" else "no_batch_dependence_detected",
           max_first_row_difference = dif, probe_rows = k)
    }
  }, error = function(e)
    list(status = "probe_failed", message = conditionMessage(e)))
  ans
}

# Declared preprocessing, called inside every fold (and on the full
# data for prediction). Contract, validated on EVERY call with
# named errors: data.frame outputs, exact row counts (no recycling
# of a short output across a fold), row order preserved (checked
# via an injected character row-id column and via rownames when
# retained), declared predictor columns present, finite, and the
# training response present and UNCHANGED (a transformed training
# response would be compared against raw held-out values; response
# transformation without a declared inverse is refused). The test
# output must not introduce the response column. What cannot be
# validated is declared: if the function drops both the row-id
# column and rownames, row order is unverifiable; and transductive
# use of test predictors cannot be prevented (see guard).
.gs_ml_preprocess <- function(learner, train_df, test_df, predictors,
                              response = NULL) {
  pp <- learner@options$preprocess
  if (is.null(pp)) return(list(train = train_df, test = test_df))
  id_col <- ".agri_row_id"
  if (id_col %in% c(names(train_df), names(test_df)))
    .gs_abort(sprintf("Column name '%s' is reserved for preprocess row-order validation; rename it.",
                      id_col), "agrigeostat_error_ml")
  train_in <- train_df; test_in <- test_df
  train_in[[id_col]] <- sprintf("train_%06d", seq_len(nrow(train_df)))
  test_in[[id_col]] <- sprintf("test_%06d", seq_len(nrow(test_df)))
  out <- pp(train_in, test_in)
  if (!is.list(out) || is.null(out$train) || is.null(out$test))
    .gs_abort("`preprocess(train, test)` must return list(train=, test=).",
              "agrigeostat_error_ml")
  expected <- list(train = train_df, test = test_df)
  for (nm in c("train", "test")) {
    got <- out[[nm]]; exp <- expected[[nm]]
    if (!is.data.frame(got))
      .gs_abort(sprintf("`preprocess` %s output must be a data.frame (got %s).",
                        nm, class(got)[1]), "agrigeostat_error_ml")
    if (nrow(got) != nrow(exp))
      .gs_abort(sprintf(paste0(
        "`preprocess` %s output has %d row(s), expected exactly ",
        "%d: rows must not be dropped, added, or recycled ",
        "across the fold."), nm, nrow(got), nrow(exp)),
        "agrigeostat_error_ml")
    # Row order: injected id column first, rownames second.
    if (id_col %in% names(got)) {
      want <- sprintf("%s_%06d", nm, seq_len(nrow(exp)))
      if (!identical(as.character(got[[id_col]]), want))
        .gs_abort(sprintf(paste0(
          "`preprocess` %s output rows are reordered or ",
          "relabelled (row-id column does not match the input ",
          "order): predictions would be attributed to the wrong ",
          "locations. Return rows in the input order."), nm),
          "agrigeostat_error_ml")
      got[[id_col]] <- NULL
    } else if (!identical(rownames(got), rownames(exp)) &&
               !identical(rownames(got),
                          as.character(seq_len(nrow(exp))))) {
      # Rownames were carried but permuted (a fresh 1..n sequence
      # after dropping ids is unverifiable, declared in the guard).
      if (setequal(rownames(got), rownames(exp)))
        .gs_abort(sprintf(paste0(
          "`preprocess` %s output rows are reordered ",
          "(rownames permuted): return rows in the input order."),
          nm), "agrigeostat_error_ml")
    }
    miss <- setdiff(predictors, names(got))
    if (length(miss))
      .gs_abort(sprintf("`preprocess` %s output lacks predictor column(s): %s.",
                        nm, paste(miss, collapse = ", ")),
                "agrigeostat_error_ml")
    bad_type <- predictors[!vapply(got[predictors], function(x)
      is.numeric(x) || is.factor(x), logical(1))]
    if (length(bad_type))
      .gs_abort(sprintf("`preprocess` %s output predictor(s) %s are not numeric/factor after preprocessing.",
                        nm, paste(bad_type, collapse = ", ")),
                "agrigeostat_error_ml")
    if (anyNA(got[, predictors, drop = FALSE]))
      .gs_abort(sprintf("`preprocess` %s output contains missing predictor values; imputation must be complete and fold-local.", nm),
                "agrigeostat_error_ml")
    num <- predictors[vapply(got[predictors], is.numeric, logical(1))]
    if (length(num) &&
        any(!is.finite(as.matrix(got[, num, drop = FALSE]))))
      .gs_abort(sprintf("`preprocess` %s output contains non-finite predictor values.", nm),
                "agrigeostat_error_ml")
    out[[nm]] <- got
  }
  if (!is.null(response)) {
    if (!response %in% names(out$train))
      .gs_abort("`preprocess` train output must keep the response column.",
                "agrigeostat_error_ml")
    y_in <- as.numeric(train_df[[response]])
    y_out <- out$train[[response]]
    if (!is.numeric(y_out) || any(!is.finite(y_out)) ||
        !isTRUE(all.equal(as.numeric(y_out), y_in,
                          tolerance = 1e-10,
                          check.attributes = FALSE)))
      .gs_abort(paste0(
        "`preprocess` changed the training response values. ",
        "Response transformation inside preprocess is refused: ",
        "predictions would be on the transformed scale while ",
        "held-out observations are raw, with no declared inverse ",
        "transform. Transform predictors only, or declare the ",
        "response transformation through the model spec."),
        "agrigeostat_error_ml")
    if (!response %in% names(test_df) &&
        response %in% names(out$test))
      .gs_abort(paste0(
        "`preprocess` test output introduces the response ",
        "column, which the test input did not carry: held-out ",
        "response information must not enter preprocessing."),
        "agrigeostat_error_ml")
  }
  out
}

.gs_ml_predictor_frame <- function(data, predictors) {
  if (inherits(data,"sf")) out <- sf::st_drop_geometry(data) else if (inherits(data,"stars")) out <- as.data.frame(data, xy=FALSE) else out <- data
  if (!inherits(out,"data.frame")) .gs_abort("ML predictors must be available in a data.frame, sf, or stars object.","agrigeostat_error_ml")
  miss <- setdiff(predictors,names(out)); if(length(miss)) .gs_abort(paste0("Missing ML predictor(s): ",paste(miss,collapse=", "),"."),"agrigeostat_error_ml")
  out <- out[,predictors,drop=FALSE]
  if(anyNA(out)) .gs_abort("Missing predictor values are not silently imputed during ML prediction.","agrigeostat_error_ml")
  out
}
.gs_ml_validate <- function(data,response,predictors,learner,resampling) {
  data<-.gs_point_sf(data,"gs_ml()");gs_crs_check(data,require_projected=TRUE,action="error")
  if(!response%in%names(data)||!is.numeric(data[[response]])) .gs_abort("`response` must name a numeric column for the 0.8.0 regression ML route.","agrigeostat_error_ml")
  predictors<-unique(as.character(predictors));if(!length(predictors)).gs_abort("Declare at least one predictor.","agrigeostat_error_ml")
  if(response%in%predictors).gs_abort("The response cannot also be used as an ML predictor.","agrigeostat_error_ml")
  miss<-setdiff(predictors,names(data));if(length(miss)).gs_abort(paste0("Unknown predictor(s): ",paste(miss,collapse=", "),"."),"agrigeostat_error_ml")
  d<-sf::st_drop_geometry(data)[,c(response,predictors),drop=FALSE]
  if(anyNA(d)).gs_abort("Missing response or predictor values are not silently removed in gs_ml().","agrigeostat_error_ml")
  bad<-predictors[!vapply(d[predictors],function(x)is.numeric(x)||is.factor(x),logical(1))]
  if(length(bad)).gs_abort(paste0("Unsupported predictor type(s): ",paste(bad,collapse=", "),". Convert categorical predictors explicitly to factors before fitting."),"agrigeostat_error_ml")
  if(!.gs_is_s7(learner,MLSpec)).gs_abort("`learner` must be created by ml_ranger().","agrigeostat_error_ml")
  if(!.gs_is_s7(resampling,SpatialCVSpec)).gs_abort("Spatial resampling is mandatory for gs_ml(); use spcv_blocks(), spcv_kmeans(), or spcv_buffer().","agrigeostat_error_ml")
  if(resampling@method=="ltlo").gs_abort("Use a spatial-only resampling specification for 2D Geo-ML in 0.8.0.","agrigeostat_error_ml")
  guard<-.gs_ml_leakage_guard(data,response,predictors,learner)
  list(data=data,response=response,predictors=predictors,leakage_guard=guard)
}
.gs_ranger_fit <- function(data,response,predictors,learner,seed=NULL) {
  .gs_require("ranger","Geo-Machine Learning")
  df<-sf::st_drop_geometry(data)[,c(response,predictors),drop=FALSE]
  df<-.gs_ml_preprocess(learner,df,df,predictors,response)$train
  args<-list(dependent.variable.name=response,data=df[,c(response,predictors),drop=FALSE],
    num.trees=learner@num_trees,quantreg=TRUE,importance=learner@importance,num.threads=learner@num_threads,
    replace=learner@replace,sample.fraction=learner@sample_fraction,seed=seed)
  if(length(learner@mtry))args$mtry<-as.integer(learner@mtry)
  if(length(learner@min_node_size))args$min.node.size<-as.integer(learner@min_node_size)
  extra_opts<-learner@options;extra_opts$preprocess<-NULL;extra_opts$allow_coordinate_predictors<-NULL
  if(length(extra_opts))args<-c(args,extra_opts)
  do.call(ranger::ranger,args)
}
.gs_ranger_mean <- function(model,newdata,predictors,num_threads=1L){df<-.gs_ml_predictor_frame(newdata,predictors);as.numeric(predict(model,data=df,num.threads=num_threads)$predictions)}
.gs_ml_cv <- function(data,response,predictors,learner,resampling,seed=NULL) {
  folds<-.gs_spatial_folds(data,resampling,seed);out<-vector("list",length(folds))
  xy<-.gs_coords(data)
  for(i in seq_along(folds)){
    f<-folds[[i]]
    train_df<-sf::st_drop_geometry(data[f$train,])[,c(response,predictors),drop=FALSE]
    test_df<-sf::st_drop_geometry(data[f$test,])[,predictors,drop=FALSE]
    pp<-.gs_ml_preprocess(learner,train_df,test_df,predictors,response)
    # Fit on the fold-local preprocessed training frame: rebuild a
    # minimal sf carrier so .gs_ranger_fit sees identical columns
    # without re-applying preprocessing.
    carrier<-data[f$train,]
    for(nm in predictors) carrier[[nm]]<-pp$train[[nm]]
    carrier[[response]]<-pp$train[[response]]
    learner_nopp<-learner
    opts_nopp<-learner@options;opts_nopp$preprocess<-NULL
    learner_nopp@options<-opts_nopp
    m<-.gs_ranger_fit(carrier,response,predictors,learner_nopp,if(is.null(seed))NULL else seed+i)
    pr<-as.numeric(predict(m,data=pp$test,num.threads=learner@num_threads)$predictions)
    out[[i]]<-tibble::tibble(row_id=f$test,x=xy[f$test,1],y=xy[f$test,2],observed=as.numeric(data[[response]][f$test]),predicted=pr,error=pr-as.numeric(data[[response]][f$test]),fold=f$fold,rep=f$rep,n_train=length(f$train),n_test=length(f$test))
  }
  pred<-do.call(rbind,out)
  list(predictions=pred,metrics=.gs_metrics(pred$observed,pred$predicted,NULL),folds=folds,nn=.gs_fold_nn(xy,folds))
}

#' Fit a spatially validated Geo-Machine-Learning model
#' @export
gs_ml <- function(data,response,predictors,learner=ml_ranger(),resampling=spcv_blocks(k=5),seed=NULL,...) {
  dots<-list(...)
  if(length(dots)) .gs_abort(paste0("Unknown gs_ml() argument(s): ",paste(names(dots),collapse=", "),". Preprocessing is declared in ml_ranger(..., preprocess = ) so it can be refit inside folds; the estimand/NNDM declaration lives in the spcv_*() resampling spec."),"agrigeostat_error_ml")
  q<-rlang::enquo(response);resp<-.gs_col_name(data,q);v<-.gs_ml_validate(data,resp,predictors,learner,resampling)
  cv<-.gs_ml_cv(v$data,v$response,v$predictors,learner,resampling,seed)
  fit<-.gs_ranger_fit(v$data,v$response,v$predictors,learner,seed)
  nndm<-.gs_parse_nndm(resampling@options$nndm)
  estimand_info<-.gs_estimand_info(resampling@method,resampling@options$estimand,if(!is.null(nndm)) nndm$mode else NULL)
  if(identical(estimand_info$status,"declared_extrapolation_without_distance_matching")) .gs_warn(estimand_info$text,"agrigeostat_warning_ml")
  estimand_info<-.gs_estimand_finalize(estimand_info,attr(cv$folds,"nndm_diagnostics"))
  if(!is.null(estimand_info$matching_warning)) .gs_warn(estimand_info$matching_warning,"agrigeostat_warning_ml")
  cv_enr<-.gs_cv_enrich(cv$predictions,nn=cv$nn,prediction_nn=if(!is.null(nndm)) .gs_nn_dist(nndm$prediction_xy,.gs_coords(v$data)) else NULL)
  pr<-list(package_version=.gs_package_version(),R_version=as.character(getRversion()),engine="ranger",engine_version=as.character(utils::packageVersion("ranger")),method="ml",timestamp=as.character(Sys.time()),seed=seed,predictors=v$predictors,resampling=resampling,cv_predictions=cv_enr$predictions,cv_metrics=cv$metrics,cv_folds=cv$folds,quantiles=learner@quantiles,uncertainty="QRF conditional quantiles; not kriging standard errors",leakage_guard=v$leakage_guard,estimand_type=estimand_info$type,estimand_status=estimand_info$status,estimand=estimand_info$text,nn_distances=cv_enr$nn_distances,nn_wasserstein1=cv_enr$nn_wasserstein1,nn_wasserstein1_weighting=cv_enr$nn_wasserstein1_weighting,nn_wasserstein1_unique_location=if(!is.null(attr(cv$folds,"nndm_diagnostics"))) attr(cv$folds,"nndm_diagnostics")$wasserstein1 else NA_real_,estimand_matching_quality=estimand_info$matching_quality,nndm_diagnostics=attr(cv$folds,"nndm_diagnostics"),calibration_summary=cv_enr$calibration_summary,aoa=list(default="auto",status="computed_on_predict_when_CAST_available",skip="only_with_declared_reason",threshold_source="CAST cross-validation DI threshold unless declared"))
  GeoStatFit(spec=learner,engine_fit=fit,engine="ranger",method="ml",data=v$data,response=v$response,variogram_fit=NULL,provenance=pr)
}
.gs_ml_product <- function(newdata, values, names_out, type, provenance) {
  values<-as.matrix(values);if(is.null(colnames(values)))colnames(values)<-names_out
  if(inherits(newdata,"sf")){out<-newdata;for(j in seq_along(names_out))out[[names_out[j]]]<-values[,j];return(out)}
  if(inherits(newdata,"stars")){dims<-dim(newdata[[1]]);out<-newdata[0];for(j in seq_along(names_out))out[[names_out[j]]]<-array(values[,j],dim=dims);return(GeoStatSurface(data=out,type=type,provenance=provenance))}
  .gs_abort("Unsupported ML prediction container.","agrigeostat_error_ml")
}
.gs_predict_ml <- function(object,newdata,type,quantiles=NULL,aoa_opts=list()) {
  p<-object@provenance$predictors;df<-.gs_ml_predictor_frame(newdata,p)
  if(!is.null(object@spec@options$preprocess)){
    train_df<-sf::st_drop_geometry(object@data)[,c(object@response,p),drop=FALSE]
    df<-.gs_ml_preprocess(object@spec,train_df,df,p,object@response)$test
  }
  if(type=="prediction"){z<-predict(object@engine_fit,data=df,num.threads=object@spec@num_threads)$predictions;return(.gs_aoa_attach(object,newdata,.gs_ml_product(newdata,matrix(as.numeric(z),ncol=1L),"prediction","prediction",object@provenance),aoa_opts))}
  if(type=="quantile"){q<-quantiles%||%object@spec@quantiles;if(any(!is.finite(q)|q<=0|q>=1)).gs_abort("ML quantiles must lie in (0,1).","agrigeostat_error_ml");z<-predict(object@engine_fit,data=df,type="quantiles",quantiles=q,num.threads=object@spec@num_threads)$predictions;if(is.null(dim(z)))z<-matrix(z,ncol=1L);nms<-paste0("q",sprintf("%02d",round(100*q)));return(.gs_aoa_attach(object,newdata,.gs_ml_product(newdata,z,nms,"quantile",object@provenance),aoa_opts))}
  if(type=="se").gs_abort("`ranger` standard-error estimates are not treated as predictive uncertainty in 0.8.0. Use `type = 'quantile'` for QRF conditional quantiles.","agrigeostat_error_ml")
  .gs_abort("Probability/indicator outputs are not defined for the 0.8.0 regression ML route.","agrigeostat_error_ml")
}
.gs_predict_rk <- function(object,newdata,type,quantiles=NULL,aoa_opts=list()) {
  if(type=="quantile").gs_abort("Residual-kriging quantiles are not reported in 0.8.0 because adding a kriged residual to QRF quantiles does not propagate joint model uncertainty.","agrigeostat_error_ml")
  ml<-object@engine_fit$ml_fit;rf<-.gs_predict_ml(ml,newdata,"prediction",quantiles,aoa_opts=list(aoa="skip_declared",aoa_skip_reason="AOA attached once on the residual-kriging product"));rp<-gs_predict(object@engine_fit$residual_fit,newdata,type=if(type=="se")"se" else "prediction")
  if(type=="se") return(.gs_aoa_attach(object,newdata,rp,aoa_opts))
  if(inherits(newdata,"sf")){rf$prediction<-as.numeric(rf$prediction)+as.numeric(rp$prediction);return(.gs_aoa_attach(object,newdata,rf,aoa_opts))}
  if(inherits(rf,"GeoStatSurface")||.gs_is_s7(rf,GeoStatSurface)){out<-rf@data;out[[1]]<-out[[1]]+rp@data[[1]];return(.gs_aoa_attach(object,newdata,GeoStatSurface(data=out,type="prediction",provenance=object@provenance),aoa_opts))}
  .gs_abort("Unsupported residual-kriging prediction container.","agrigeostat_error_ml")
}
