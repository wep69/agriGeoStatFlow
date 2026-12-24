# Filtered / elliptical-neighbourhood point prediction (Phase 1).
# Used when the fit declares measurement error or an ellipse/sector
# neighborhood, which gstat::predict cannot honour. sf newdata only;
# stars combinations are explicit errors in gs_predict().

.gs_needs_custom_predict <- function(object) {
  if (!.gs_is_s7(object@spec, GeoStatSpec)) return(FALSE)
  nbh <- object@spec@neighborhood
  !is.null(object@spec@options$meas_error) ||
    nbh@shape == "ellipse" || nbh@sectors != 1L
}

.gs_select_neighbors <- function(xy_train, xy0, nbh) {
  dx <- xy_train[,1] - xy0[1]; dy <- xy_train[,2] - xy0[2]
  dist <- sqrt(dx^2 + dy^2)
  if (nbh@shape == "ellipse") {
    th <- nbh@angle * pi / 180
    major <- c(sin(th), cos(th)); minor <- c(cos(th), -sin(th))
    u <- dx * major[1] + dy * major[2]
    v <- dx * minor[1] + dy * minor[2]
    scaled <- sqrt((u / nbh@major)^2 + (v / nbh@minor)^2)
    cand <- which(scaled <= 1)
    ord_key <- scaled
  } else {
    cand <- which(dist <= nbh@radius)
    ord_key <- dist
  }
  if (!length(cand)) return(integer())
  cand <- cand[order(ord_key[cand])]
  if (nbh@sectors != 1L && is.finite(nbh@max_n)) {
    per <- max(1L, ceiling(nbh@max_n / nbh@sectors))
    az <- (atan2(dx[cand], dy[cand]) * 180 / pi) %% 360
    sector <- floor(az / (360 / nbh@sectors)) + 1L
    keep <- stats::ave(seq_along(cand), sector, FUN = seq_along) <= per
    cand <- cand[keep]
  }
  if (is.finite(nbh@max_n) && length(cand) > nbh@max_n)
    cand <- cand[seq_len(as.integer(nbh@max_n))]
  cand
}

.gs_predict_custom <- function(object, newdata, type) {
  if (!inherits(newdata, "sf"))
    .gs_abort("Measurement-error filtering and ellipse/sector neighborhoods are implemented for sf point newdata; stars grids with these options are refused rather than silently approximated.",
              "agrigeostat_error_prediction")
  if (!object@method %in% c("ok","sk","uk","idw"))
    .gs_abort(sprintf("Custom neighborhood/measurement-error prediction is not implemented for method '%s'.", object@method),
              "agrigeostat_error_prediction")
  .gs_check_crs_pair(object@data, newdata, "prediction")
  nbh <- object@spec@neighborhood
  # Without declared measurement error, replicated locations are averaged
  # exactly as in the gstat engine (singular system otherwise). With
  # meas_var > 0 every replicate enters separately (filtered kriging).
  meas_var0 <- object@provenance$meas_error_variance %||% 0
  train_data <- if (object@method == "idw" || !(meas_var0 > 0))
    .gs_aggregate_duplicates(object@data,
                             c(object@response, object@spec@covariates))$data
  else object@data
  xy_tr <- .gs_coords(train_data); xy_te <- .gs_coords(newdata)
  y <- as.numeric(train_data[[object@response]])
  n_te <- nrow(xy_te)
  pred <- rep(NA_real_, n_te); se <- rep(NA_real_, n_te)
  n_used <- integer(n_te)
  if (object@method == "idw") {
    idp <- as.numeric(object@spec@options$idp %||% 2)
    for (i in seq_len(n_te)) {
      idx <- .gs_select_neighbors(xy_tr, xy_te[i,], nbh)
      n_used[i] <- length(idx)
      if (length(idx) < max(1L, nbh@min_n)) next
      d <- sqrt((xy_tr[idx,1]-xy_te[i,1])^2 + (xy_tr[idx,2]-xy_te[i,2])^2)
      if (any(d == 0)) pred[i] <- mean(y[idx[d == 0]])
      else { w <- 1 / d^idp; pred[i] <- sum(w * y[idx]) / sum(w) }
    }
  } else {
    model <- object@variogram_fit@backend_fit
    meas_var <- object@provenance$meas_error_variance %||% 0
    nug <- sum(model$psill[model$model == "Nug"])
    micro <- max(nug - meas_var, 0)
    signal_model <- model
    if (any(signal_model$model == "Nug"))
      signal_model$psill[signal_model$model == "Nug"] <- micro
    total_signal <- sum(signal_model$psill)
    aniso_spec <- if (.gs_is_s7(object@variogram_fit@spec, VariogramSpec))
      object@variogram_fit@spec@anisotropy else NULL
    xy_tr_a <- .gs_aniso_transform(xy_tr, aniso_spec)
    xy_te_a <- .gs_aniso_transform(xy_te, aniso_spec)
    X_tr <- if (object@method == "uk")
      cbind(1, as.matrix(sf::st_drop_geometry(train_data)[, object@spec@covariates, drop = FALSE]))
      else matrix(1, length(y), 1)
    X_te <- if (object@method == "uk") {
      miss <- setdiff(object@spec@covariates, names(newdata))
      if (length(miss)) .gs_abort(paste0("Missing UK covariates: ", paste(miss, collapse=", ")),
                                   "agrigeostat_error_prediction")
      .gs_check_covariates(newdata, object@spec@covariates, "prediction")
      cbind(1, as.matrix(sf::st_drop_geometry(newdata)[, object@spec@covariates, drop = FALSE]))
    } else matrix(1, n_te, 1)
    jitter_warned <- FALSE
    for (i in seq_len(n_te)) {
      idx <- .gs_select_neighbors(xy_tr, xy_te[i,], nbh)
      n_used[i] <- length(idx)
      if (length(idx) < max(1L, nbh@min_n)) next
      dmat <- as.matrix(stats::dist(xy_tr_a[idx,,drop=FALSE]))
      K <- .gs_model_covariance(signal_model, dmat)
      diag(K) <- diag(K) + meas_var
      d0 <- sqrt((xy_tr_a[idx,1]-xy_te_a[i,1])^2 + (xy_tr_a[idx,2]-xy_te_a[i,2])^2)
      c0 <- .gs_model_covariance(signal_model, d0)
      # At zero distance the signal covariance is the full signal sill
      # (micro-scale included, measurement error excluded).
      c0[d0 == 0] <- total_signal
      if (object@method == "sk") {
        mu <- as.numeric(object@spec@options$mean)
        sol <- tryCatch(solve(K, cbind(c0, y[idx] - mu)), error = function(e) NULL)
        if (is.null(sol)) {
          sol <- solve(K + diag(1e-10 * max(diag(K)), length(idx)), cbind(c0, y[idx] - mu))
          if (!jitter_warned) { .gs_warn("Singular kriging system regularized with a declared jitter (1e-10 of the sill).","agrigeostat_warning_prediction"); jitter_warned <- TRUE }
        }
        lam <- sol[,1]
        pred[i] <- mu + sum(lam * (y[idx] - mu))
        var0 <- total_signal - sum(lam * c0)
      } else {
        X <- X_tr[idx,,drop=FALSE]; x0 <- X_te[i,]
        p <- ncol(X); k <- length(idx)
        A <- rbind(cbind(K, X), cbind(t(X), matrix(0, p, p)))
        rhs <- c(c0, x0)
        sol <- tryCatch(solve(A, rhs), error = function(e) NULL)
        if (is.null(sol)) {
          A[seq_len(k), seq_len(k)] <- A[seq_len(k), seq_len(k)] + diag(1e-10 * max(diag(K)), k)
          sol <- tryCatch(solve(A, rhs), error = function(e) NULL)
          if (!is.null(sol) && !jitter_warned) { .gs_warn("Singular kriging system regularized with a declared jitter (1e-10 of the sill).","agrigeostat_warning_prediction"); jitter_warned <- TRUE }
        }
        if (is.null(sol)) next
        lam <- sol[seq_len(k)]; nu <- sol[k + seq_len(p)]
        pred[i] <- sum(lam * y[idx])
        var0 <- total_signal - sum(lam * c0) - sum(nu * x0)
      }
      se[i] <- sqrt(max(var0, 0))
    }
  }
  out <- newdata
  out$prediction <- pred
  if (object@method != "idw") out$se <- se
  out$n_neighbors <- n_used
  if (type == "se") {
    if (!"se" %in% names(out)) .gs_abort("SE unavailable for this method.","agrigeostat_error_prediction")
    out <- out[, unique(c("se", attr(out, "sf_column"))), drop = FALSE]
  }
  attr(out, "agrigeostat_prediction_status") <- list(
    n = n_te, n_missing_prediction = sum(!is.finite(pred)),
    target = object@provenance$prediction_target %||% "response",
    duplicates_aggregated = nrow(train_data) < nrow(object@data),
    n_training_locations = nrow(train_data))
  out
}
