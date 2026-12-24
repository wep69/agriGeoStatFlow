#' Predict from a geostatistical fit
#'
#' `chunk_size` really chunks `sf` prediction rows (results are
#' row-bound in order); chunked `stars` prediction is an explicit error
#' rather than a silent no-op. Missing CRS on either side is an error.
#' Missing predictions are counted in a warning and in the
#' `agrigeostat_prediction_status` attribute, and prediction far beyond
#' the fitted range warns about extrapolation. Declared measurement
#' error and ellipse/sector neighborhoods are honoured by filtered /
#' custom-neighbourhood prediction on `sf` newdata.
#' @export
gs_predict <- function(object, newdata,
                       type = c("prediction", "se", "probability", "se_indicator", "quantile"),
                       ..., chunk_size = NULL, quantiles = NULL) {
  if (!.gs_is_s7(object, GeoStatFit))
    .gs_abort("`object` must be GeoStatFit.", "agrigeostat_error_prediction")
  type <- match.arg(type)
  if (!is.null(chunk_size)) {
    if (length(chunk_size)!=1L || !is.finite(chunk_size) || chunk_size<1)
      .gs_abort("`chunk_size` must be a positive integer.", "agrigeostat_error_prediction")
    chunk_size <- as.integer(chunk_size)
    if (!inherits(newdata, "sf"))
      .gs_abort("Chunked prediction is implemented for sf newdata; chunk_size with stars grids is refused rather than silently ignored. Convert the grid to points or drop chunk_size.",
                "agrigeostat_error_prediction")
    if (nrow(newdata) > chunk_size) {
      idx <- split(seq_len(nrow(newdata)), ceiling(seq_len(nrow(newdata))/chunk_size))
      parts <- lapply(idx, function(ii)
        gs_predict(object, newdata[ii,,drop=FALSE], type=type, ...,
                   chunk_size=NULL, quantiles=quantiles))
      if (all(vapply(parts, inherits, logical(1), "sf"))) {
        out <- do.call(rbind, parts)
        attr(out,"agrigeostat_prediction_status") <- list(
          n=nrow(out),
          n_missing_prediction=if("prediction"%in%names(out)) sum(!is.finite(out$prediction)) else NA_integer_,
          chunk_size=chunk_size, n_chunks=length(parts))
        return(out)
      }
      .gs_abort("Chunked prediction produced non-sf parts that cannot be row-bound.",
                "agrigeostat_error_prediction")
    }
  }
  if (object@method %in% c("ml", "rk")) {
    aoa_opts <- .gs_parse_aoa_opts(list(...))
    if (object@method == "ml")
      return(.gs_predict_ml(object, newdata, type, quantiles = quantiles,
                            aoa_opts = aoa_opts))
    return(.gs_predict_rk(object, newdata, type, quantiles = quantiles,
                          aoa_opts = aoa_opts))
  }
  if (type == "quantile") .gs_abort("`type = 'quantile'` is currently implemented for pure Geo-ML QRF fits only.", "agrigeostat_error_prediction")
  if (!is.null(quantiles)) .gs_abort("`quantiles` applies only to Geo-ML QRF fits; refusing to silently ignore it.", "agrigeostat_error_prediction")
  if (!inherits(newdata, c("sf", "stars")))
    .gs_abort("`newdata` must be sf or stars.", "agrigeostat_error_prediction")
  if (.gs_needs_custom_predict(object)) {
    if (type %in% c("probability","se_indicator"))
      .gs_abort("Probability output is defined only for IK, PK, or DK fits.", "agrigeostat_error_prediction")
    out <- .gs_predict_custom(object, newdata, type)
    .gs_warn_prediction_status(out, object, newdata)
    return(out)
  }
  if (inherits(newdata,"stars") && isTRUE(attr(newdata,"agrigeostat_voxel"))) {
    if(object@spec@geometry@dimension!=3L || object@spec@geometry@mode!="3d") .gs_abort("Voxel prediction requires a full 3D fit.","agrigeostat_error_3d")
    pts<-.gs_voxel_points(newdata,object@spec@geometry)
    raw<-tryCatch(stats::predict(object@engine_fit,newdata=pts,debug.level=0),error=function(e).gs_abort(paste0("3D gstat prediction failed: ",conditionMessage(e)),"agrigeostat_error_prediction",parent=e))
    pn<-grep("\\.pred$",names(raw),value=TRUE)[1]; vn<-grep("\\.var$",names(raw),value=TRUE)[1]
    if(!length(pn)||is.na(pn)) .gs_abort("3D backend returned no prediction column.","agrigeostat_error_prediction")
    vals<-as.numeric(raw[[pn]]); if(type=="se"){if(!length(vn)||is.na(vn)).gs_abort("3D SE unavailable.","agrigeostat_error_prediction");vals<-sqrt(pmax(as.numeric(raw[[vn]]),0))}
    dims<-dim(newdata[[1]]); arr<-array(vals,dim=dims); out<-newdata; out[[1]]<-arr; names(out)<-if(type=="se")"se" else "prediction"
    return(GeoStatVoxel(data=out,type=type,geometry=object@spec@geometry,provenance=object@provenance))
  }
  .gs_check_crs_pair(object@data, newdata, "prediction")

  if (object@method == "uk") {
    miss <- setdiff(object@spec@covariates, names(newdata))
    if (length(miss)) .gs_abort(
      paste0("Missing UK covariates: ", paste(miss, collapse = ", ")),
      "agrigeostat_error_prediction"
    )
    if (inherits(newdata,"sf")) .gs_check_covariates(newdata, object@spec@covariates, "prediction")
  }

  # Advanced probability-producing families introduced in 0.3.0.
  if (object@method == "ik") {
    if (!type %in% c("prediction", "probability", "se_indicator"))
      .gs_abort("Indicator kriging returns probability or indicator-SE products.",
                "agrigeostat_error_prediction")
    th <- object@spec$thresholds
    raw_list <- lapply(object@engine_fit, function(z)
      stats::predict(z$gstat, newdata = newdata, debug.level = 0))
    vals <- do.call(cbind, lapply(raw_list, function(r) {
      nm <- grep("\\.pred$", names(r), value = TRUE)[1]
      as.numeric(r[[nm]])
    }))
    vals[] <- pmin(1, pmax(0, vals))
    if (isTRUE(object@spec$ordered) && ncol(vals) > 1L)
      vals <- t(apply(vals, 1L, .gs_isotonic_row))
    nms <- paste0("prob_le_", format(th, trim = TRUE, scientific = FALSE))
    colnames(vals) <- nms

    if (type == "se_indicator") {
      ses <- do.call(cbind, lapply(raw_list, function(r) {
        nm <- grep("\\.var$", names(r), value = TRUE)[1]
        if (is.na(nm) || !length(nm)) return(rep(NA_real_, nrow(vals)))
        sqrt(pmax(as.numeric(r[[nm]]), 0))
      }))
      colnames(ses) <- sub("^prob_", "se_indicator_", nms)
      vals <- ses
      nms <- colnames(ses)
    }
    return(.gs_probability_product(newdata, vals, nms, object, type))
  }

  if (object@method == "pk") {
    if (!type %in% c("prediction", "probability", "se_indicator"))
      .gs_abort("Probability kriging returns probability or indicator-SE products.",
                "agrigeostat_error_prediction")
    raw <- stats::predict(object@engine_fit$gstat, newdata = newdata, debug.level = 0)
    id <- object@engine_fit$name
    if (type == "se_indicator") {
      nm <- paste0(id, ".var")
      if (!nm %in% names(raw)) .gs_abort("Indicator variance unavailable from probability-kriging backend.",
                                          "agrigeostat_error_prediction")
      vals <- matrix(sqrt(pmax(as.numeric(raw[[nm]]), 0)), ncol = 1L)
      nms <- paste0("se_indicator_le_", format(object@spec$threshold, trim = TRUE, scientific = FALSE))
    } else {
      nm <- paste0(id, ".pred")
      if (!nm %in% names(raw)) .gs_abort("Indicator prediction unavailable from probability-kriging backend.",
                                          "agrigeostat_error_prediction")
      vals <- matrix(pmin(1, pmax(0, as.numeric(raw[[nm]]))), ncol = 1L)
      nms <- paste0("prob_le_", format(object@spec$threshold, trim = TRUE, scientific = FALSE))
    }
    return(.gs_probability_product(newdata, vals, nms, object, type))
  }

  if (object@method == "dk") {
    if (!type %in% c("prediction", "probability"))
      .gs_abort("Disjunctive kriging currently returns probability products only.",
                "agrigeostat_error_prediction")
    Hhat <- do.call(cbind, lapply(object@engine_fit, function(z) {
      r <- stats::predict(z$gstat, newdata = newdata, debug.level = 0)
      nm <- paste0(z$name, ".pred")
      as.numeric(r[[nm]])
    }))
    probs <- vapply(seq_along(object@spec$thresholds), function(j) {
      a <- object@spec$coefficients[[j]]
      p <- stats::pnorm(object@spec$gaussian_cutoffs[j]) + as.numeric(Hhat %*% a)
      pmin(1, pmax(0, p))
    }, numeric(nrow(Hhat)))
    if (is.null(dim(probs))) probs <- matrix(probs, ncol = 1L)
    if (ncol(probs) > 1L) probs <- t(apply(probs, 1L, .gs_isotonic_row))
    nms <- paste0("prob_le_", format(object@spec$thresholds, trim = TRUE, scientific = FALSE))
    return(.gs_probability_product(newdata, probs, nms, object, "probability"))
  }

  dots <- list(...)
  if (object@method == "block" && is.null(dots$block)) dots$block <- object@spec@options$block
  raw <- tryCatch(
    do.call(stats::predict, c(list(object = object@engine_fit, newdata = newdata, debug.level = 0), dots)),
    error = function(e) .gs_abort(
      paste0("gstat prediction failed: ", conditionMessage(e)),
      "agrigeostat_error_prediction", parent = e
    )
  )

  # In cokriging select the primary variable explicitly rather than relying on
  # backend column order.
  if (object@method == "cok") {
    pn <- paste0(object@response, ".pred")
    vn <- paste0(object@response, ".var")
  } else {
    pn <- grep("\\.pred$", names(raw), value = TRUE)[1]
    vn <- grep("\\.var$", names(raw), value = TRUE)[1]
  }
  if (!length(pn) || is.na(pn) || !pn %in% names(raw))
    .gs_abort("Backend did not return prediction for the requested primary variable.",
              "agrigeostat_error_prediction")

  if (inherits(raw, "stars")) {
    out <- raw[pn]
    names(out) <- "prediction"
    if (type == "se") {
      if (object@method == "idw" || !length(vn) || is.na(vn) || !vn %in% names(raw))
        .gs_abort("SE unavailable for this method.", "agrigeostat_error_prediction")
      out <- raw[vn]
      out[[1]] <- sqrt(pmax(out[[1]], 0))
      names(out) <- "se"
    } else if (type %in% c("probability", "se_indicator")) {
      .gs_abort("Probability output is defined only for IK, PK, or DK fits.",
                "agrigeostat_error_prediction")
    }
    return(GeoStatSurface(data = out, type = type, provenance = object@provenance))
  }

  out <- raw
  out$prediction <- out[[pn]]
  if (length(vn) && !is.na(vn) && vn %in% names(out)) out$se <- sqrt(pmax(out[[vn]], 0))
  if (type == "se") {
    if (!"se" %in% names(out)) .gs_abort("SE unavailable.", "agrigeostat_error_prediction")
    out <- out[, unique(c("se", attr(out, "sf_column"))), drop = FALSE]
  } else if (type %in% c("probability", "se_indicator")) {
    .gs_abort("Probability output is defined only for IK, PK, or DK fits.",
              "agrigeostat_error_prediction")
  }
  .gs_warn_prediction_status(out, object, newdata)
  out
}

.gs_warn_prediction_status <- function(out, object, newdata) {
  vals <- if (inherits(out,"sf") && "prediction" %in% names(out)) out$prediction
          else if (inherits(out,"sf") && "se" %in% names(out)) out$se else NULL
  if (!is.null(vals)) {
    n_miss <- sum(!is.finite(vals))
    if (n_miss > 0L)
      .gs_warn(sprintf("Prediction returned %d missing/non-finite value(s) of %d (e.g. empty neighborhood); they are kept as NA and counted, never dropped.",
                       n_miss, length(vals)),
               "agrigeostat_warning_prediction")
  }
  # Extrapolation guardrail: nearest training location far beyond the
  # fitted practical range (or the training extent for IDW).
  if (inherits(newdata,"sf") && inherits(object@data,"sf") &&
      isTRUE(tryCatch(all(sf::st_geometry_type(newdata)=="POINT"), error=function(e) FALSE))) {
    rng <- tryCatch(max(object@variogram_fit@backend_fit$range), error=function(e) NA_real_)
    xy_tr <- tryCatch(.gs_coords(object@data), error=function(e) NULL)
    xy_te <- tryCatch(.gs_coords(newdata), error=function(e) NULL)
    if (!is.null(xy_tr) && !is.null(xy_te) && nrow(xy_te)) {
      # distance to the training bounding box (lower bound on the
      # nearest-training-location distance; cheap for large supports)
      dx <- pmax(min(xy_tr[,1]) - xy_te[,1], xy_te[,1] - max(xy_tr[,1]), 0)
      dy <- pmax(min(xy_tr[,2]) - xy_te[,2], xy_te[,2] - max(xy_tr[,2]), 0)
      dmin <- sqrt(dx^2 + dy^2)
      thresh <- if (is.finite(rng) && rng>0) 3*rng else max(stats::dist(xy_tr))
      n_far <- sum(dmin > thresh)
      if (n_far > 0L)
        .gs_warn(sprintf("Extrapolation: %d prediction location(s) lie farther than %.4g from every training location (3x the fitted range / training extent); predictions there are essentially the trend/mean with near-sill variance.",
                         n_far, thresh),
                 "agrigeostat_warning_prediction")
    }
  }
  invisible(out)
}

.gs_probability_product <- function(newdata, values, names_out, object, type) {
  values <- as.matrix(values)
  colnames(values) <- names_out
  if (inherits(newdata, "sf")) {
    out <- newdata
    for (j in seq_along(names_out)) out[[names_out[j]]] <- values[, j]
    return(out)
  }
  if (inherits(newdata, "stars")) {
    out <- newdata[0]
    template_dim <- dim(newdata[[1]])
    for (j in seq_along(names_out)) out[[names_out[j]]] <- array(values[, j], dim = template_dim)
    return(GeoStatSurface(data = out, type = type, provenance = object@provenance))
  }
  .gs_abort("Unsupported prediction product container.", "agrigeostat_error_prediction")
}

