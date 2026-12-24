
.gs_lmc_eigenvalues <- function(g) {
  vars<-names(g$data);mods<-g$model;if(!length(vars)||!length(mods))return(list());ref<-mods[[vars[1]]];out<-vector("list",nrow(ref));names(out)<-paste0(ref$model,"_",seq_len(nrow(ref)))
  for(k in seq_len(nrow(ref))){M<-matrix(NA_real_,length(vars),length(vars),dimnames=list(vars,vars));for(i in seq_along(vars))for(j in i:length(vars)){nm<-if(i==j)vars[i] else paste(vars[i],vars[j],sep=".");if(is.null(mods[[nm]])){nm2<-paste(vars[j],vars[i],sep=".");nm<-if(!is.null(mods[[nm2]]))nm2 else nm};if(!is.null(mods[[nm]])&&nrow(mods[[nm]])>=k)M[i,j]<-M[j,i]<-mods[[nm]][k,"psill"]};if(anyNA(M))out[[k]]<-NA_real_ else out[[k]]<-eigen((M+t(M))/2,symmetric=TRUE,only.values=TRUE)$values};out
}

# Weighted SSE of an LMC fit against the empirical direct/cross variograms
# (Cressie-type weights), used to choose among range starting values.
.gs_lmc_score <- function(fit, v) {
  total <- 0
  for (id in unique(v$id)) {
    rows <- v[v$id == id & is.finite(v$gamma) & is.finite(v$dist), , drop = FALSE]
    mod <- fit$model[[id]]
    if (is.null(mod) || !nrow(rows)) return(Inf)
    pred <- gstat::variogramLine(mod, dist_vector = rows$dist)$gamma
    w <- rows$np / pmax(rows$gamma, 1e-12)^2
    total <- total + sum(w * (rows$gamma - pred)^2)
  }
  total
}

# Fit an LMC with the common range estimated by profiling: for each
# candidate common range, fit.lmc() fits the coregionalization sills
# under the PSD constraint (fit.ranges = FALSE, fit.lmc = TRUE); the
# range minimizing the weighted SSE is retained. (fit.ranges = TRUE in
# fit.lmc() would let each direct/cross range drift apart, which is not
# a legal LMC.) All profile evaluations are returned for diagnostics.
.gs_fit_lmc_ranges <- function(v, g, model_family, dots = list()) {
  if (length(dots))
    .gs_abort("Extra fit.lmc() arguments are not supported; refusing to silently ignore them.","agrigeostat_error_lmc")
  mg <- max(v$gamma[is.finite(v$gamma)], na.rm = TRUE)
  md <- max(v$dist[is.finite(v$dist)], na.rm = TRUE)
  evals <- list()
  objective <- function(log_range) {
    rng <- exp(log_range)
    init <- gstat::vgm(psill = max(mg * .8, .Machine$double.eps),
                       model = model_family, range = rng,
                       nugget = max(mg * .1, 0))
    fit <- tryCatch(
      suppressWarnings(gstat::fit.lmc(v = v, g = g, model = init,
                                      fit.ranges = FALSE, fit.lmc = TRUE,
                                      correct.diagonal = 1.000001)),
      error = function(e) e)
    if (inherits(fit, "error")) return(Inf)
    score <- .gs_lmc_score(fit, v)
    evals[[length(evals) + 1L]] <<- list(range = rng, score = score, fit = fit)
    score
  }
  starts <- md * c(1/6, 1/3, 1/2)
  start_scores <- vapply(log(starts), objective, numeric(1))
  opt <- tryCatch(stats::optimize(objective, interval = log(c(md/100, md))),
                  error = function(e) NULL)
  if (!length(evals))
    .gs_abort("gstat LMC fitting failed at every candidate common range.","agrigeostat_error_lmc")
  scores <- vapply(evals, `[[`, numeric(1), "score")
  best <- which.min(scores)
  list(fit = evals[[best]]$fit, scores = scores,
       starts = vapply(evals, `[[`, numeric(1), "range"),
       chosen_start = evals[[best]]$range,
       fitted_range = evals[[best]]$range)
}

#' Fit a linear model of coregionalization
#'
#' The common range is estimated from the data by profiling over
#' candidate common ranges (best weighted SSE retained and recorded in
#' `diagnostics`), never held at a geometry-derived starting value.
#' Nested multi-structure LMCs are not implemented: supplying more than
#' one family is an explicit error instead of silently using the first.
#' The secondary variable enters only at sampled locations (no
#' collocated cokriging); that is recorded in the diagnostics.
#' @export
gs_lmc <- function(empirical, models=c("Sph"), fit_method="gstat", constraints="positive_semidefinite", ...) {
  if(!.gs_is_s7(empirical,GeoStatVariogram)||!isTRUE(empirical@settings$cross))
    .gs_abort("`empirical` must be created by gs_cross_variogram().","agrigeostat_error_lmc")
  if(fit_method!="gstat") .gs_abort("Only fit_method='gstat' is supported.","agrigeostat_error_lmc")
  if(constraints!="positive_semidefinite") .gs_abort("LMC fitting requires positive-semidefinite constraints.","agrigeostat_error_lmc")
  models<-as.character(models)
  if(!length(models)) .gs_abort("At least one variogram model family is required.","agrigeostat_error_lmc")
  if(length(models)>1L)
    .gs_abort("Nested multi-structure LMCs are not implemented; supply a single common structure family. Refusing to silently use only the first family.","agrigeostat_error_lmc")
  if(!models[1]%in%.gs_vgm_models) .gs_abort(paste0("Unsupported variogram model: ",models[1],"."),"agrigeostat_error_lmc")
  v<-empirical@data; if(!inherits(v,"gstatVariogram")) class(v)<-c("gstatVariogram","data.frame"); g<-empirical@backend_data
  res<-.gs_fit_lmc_ranges(v,g,models[1],list(...))
  fit<-res$fit
  ev<-.gs_lmc_eigenvalues(fit)
  mins<-vapply(ev,function(z)if(length(z)&&all(is.finite(z)))min(z) else NA_real_,numeric(1))
  if(anyNA(mins))
    .gs_abort("Fitted LMC is missing a direct/cross model, so positive-semidefiniteness cannot be verified; refusing to pass the check vacuously.","agrigeostat_error_numerical")
  if(any(mins< -1e-8))
    .gs_abort("Fitted LMC contains a materially negative coregionalization eigenvalue.","agrigeostat_error_numerical")
  # Profile-instability guardrail: a fitted common range at the upper end
  # of the profiled empirical distances, or direct sills far above the
  # empirical variogram, means the range profile is flat/unstable; warn
  # and record it instead of presenting the range as well determined.
  max_dist <- max(v$dist[is.finite(v$dist)], na.rm=TRUE)
  direct_sill <- vapply(empirical@settings$variables, function(nm)
    if (!is.null(fit$model[[nm]])) sum(fit$model[[nm]]$psill) else NA_real_, numeric(1))
  max_gamma <- tapply(v$gamma, v$id, function(z) max(z[is.finite(z)], na.rm=TRUE))
  sill_ratio <- direct_sill / max_gamma[names(direct_sill)]
  range_near_upper <- is.finite(max_dist) && res$fitted_range >= 0.85 * max_dist
  sill_inflated <- any(is.finite(sill_ratio) & sill_ratio > 2.5)
  instability <- range_near_upper || sill_inflated
  if (instability)
    .gs_warn(sprintf("LMC common-range profile looks unstable (%s): fitted range %.4g against a largest empirical lag distance of %.4g, direct sill / max empirical gamma = %s. Inspect diagnostics$range_scores before interpreting the range or sills.",
                     paste(c(if (range_near_upper) "range near the upper end of the profile",
                             if (sill_inflated) "direct sill far above the empirical variogram"),
                           collapse="; "),
                     res$fitted_range, max_dist,
                     paste(sprintf("%s=%.2f", names(sill_ratio), sill_ratio), collapse=", ")),
             "agrigeostat_warning_variogram")
  GeoStatLMC(empirical=empirical,gstat_object=fit,variables=empirical@settings$variables,
             models=models[1],eigenvalues=ev,
             diagnostics=list(min_eigenvalue=mins,constraints=constraints,
                              correct_diagonal=1.000001,range_fitted=TRUE,
                              range_starts=res$starts,range_scores=res$scores,
                              chosen_start=res$chosen_start,fitted_range=res$fitted_range,
                              range_profile_max_dist=max_dist,
                              range_near_profile_upper=range_near_upper,
                              direct_sill=direct_sill,
                              sill_to_max_gamma=sill_ratio,
                              range_instability=instability,
                              secondary_at_prediction="ignored_not_collocated"))
}
