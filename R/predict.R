#' Predict from a geostatistical fit
#' @export
gs_predict <- function(object, newdata,
                       type = c("prediction", "se", "probability", "se_indicator", "quantile"),
                       ..., chunk_size = NULL, quantiles = NULL) {
  if (!.gs_is_s7(object, GeoStatFit))
    .gs_abort("`object` must be GeoStatFit.", "agrigeostat_error_prediction")
  type <- match.arg(type)
  if (object@method == "ml") return(.gs_predict_ml(object, newdata, type, quantiles = quantiles))
  if (object@method == "rk") return(.gs_predict_rk(object, newdata, type, quantiles = quantiles))
  if (type == "quantile") .gs_abort("`type = 'quantile'` is currently implemented for pure Geo-ML QRF fits only.", "agrigeostat_error_prediction")
  if (!inherits(newdata, c("sf", "stars")))
    .gs_abort("`newdata` must be sf or stars.", "agrigeostat_error_prediction")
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
  if (!is.na(sf::st_crs(object@data)) && !is.na(sf::st_crs(newdata)) &&
      sf::st_crs(object@data) != sf::st_crs(newdata))
    .gs_abort("Training and prediction CRS differ.", "agrigeostat_error_prediction")

  if (object@method == "uk") {
    miss <- setdiff(object@spec@covariates, names(newdata))
    if (length(miss)) .gs_abort(
      paste0("Missing UK covariates: ", paste(miss, collapse = ", ")),
      "agrigeostat_error_prediction"
    )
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
  out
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

