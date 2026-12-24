
.gs_vgm_initial <- function(spec,emp){
  g <- emp@backend_data
  vr <- max(g$gamma,na.rm=TRUE)
  rg <- max(g$dist,na.rm=TRUE)/3
  k <- length(spec@models)
  recycle <- function(v, default) {
    if (!length(v)) return(rep(default, k))
    if (length(v) == 1L) return(rep(v, k))
    v
  }
  nug_total <- if(length(spec@nugget)) spec@nugget[1] else max(0, min(g$gamma,na.rm=TRUE)/2)
  ps <- recycle(spec@psill, max(vr - nug_total, .Machine$double.eps) / k)
  # Nested structures need separated starting ranges to be identifiable;
  # when the user declares no range, spread the components geometrically
  # around the single-structure default instead of stacking them all at
  # the same range. Declared ranges are used exactly as declared.
  r <- if (length(spec@range)) recycle(spec@range, rg)
       else if (k > 1L) rg * exp(seq(log(0.35), log(1.8), length.out = k))
       else rg
  kap <- recycle(spec@kappa, 0.5)
  an <- if(.gs_is_s7(spec@anisotropy,AnisotropySpec)) c(spec@anisotropy@rotation, spec@anisotropy@range_ratio) else if(.gs_is_s7(spec@anisotropy,Anisotropy3DSpec)) c(spec@anisotropy@azimuth,spec@anisotropy@dip,spec@anisotropy@roll,spec@anisotropy@ratio_h,spec@anisotropy@ratio_v) else NULL
  # A nested variogramModel is built by chaining gstat::vgm(add.to = ):
  # variogramModel objects are data.frames and cannot be added with `+`.
  # The nugget enters once, with the first component; kappa applies only
  # to Matern/Stein components.
  model <- NULL
  for (i in seq_len(k)) {
    args <- list(psill=ps[i], model=spec@models[i], range=r[i],
                 kappa=if (spec@models[i] %in% c("Mat","Ste")) kap[i] else 0.5)
    if (i == 1L) args$nugget <- nug_total
    if (!is.null(an)) args$anis <- an
    if (!is.null(model)) args$add.to <- model
    model <- do.call(gstat::vgm, args)
  }
  model
}
#' Fit a variogram specification
#'
#' Nested structures are fitted as declared. Matern/Stein `kappa` is
#' estimated when not supplied in [vgm_spec()] and held fixed at the
#' declared value otherwise. Anisotropy is held fixed at the declared
#' [aniso()] value (never estimated here); singular or non-converged
#' fits produce a package warning and are recorded in
#' `diagnostics$status`, never passed on silently. A fit converging to
#' an invalid model (negative psill/range) is rejected and retried from
#' alternative starting values (`diagnostics$fit_attempts`); if no valid
#' fit exists it is an explicit package error, never a cryptic
#' prediction-time backend failure. Declare
#' `envelope = TRUE` or `envelope = list(nsim, level, seed, method)`
#' via `...` to calculate a pointwise envelope for the empirical
#' variogram (`method = "parametric"` simulates Gaussian fields
#' under the fitted covariance at the sampled locations;
#' `"bootstrap_locations"` resamples locations and measures
#' estimator variability only). The envelope, with level, method,
#' estimator, replicate/failure counts and endpoint MCSE, is stored
#' in `diagnostics$envelope`/`diagnostics$envelope_meta` and drawn
#' by [gs_plot()]; it is pointwise, not simultaneous.
#' @export
gs_fit_variogram <- function(spec,empirical,weights=c("cressie","equal"),...) {
  if(!.gs_is_s7(spec,VariogramSpec)||!.gs_is_s7(empirical,GeoStatVariogram)) .gs_abort("Use vgm_spec() and gs_variogram().","agrigeostat_error_variogram")
  dots<-list(...)
  unknown<-setdiff(names(dots),"envelope")
  if(length(unknown)) .gs_abort(paste0("Unknown gs_fit_variogram() argument(s): ",paste(unknown,collapse=", "),". Declare `envelope` via `...`."),"agrigeostat_error_variogram")
  env_opts<-.gs_parse_envelope(dots$envelope)
  weights<-match.arg(weights);init<-.gs_vgm_initial(spec,empirical)
  fit_kappa <- any(spec@models%in%c("Mat","Ste")) && !length(spec@kappa) && isTRUE(spec@fit)
  warns <- character()
  fit_one <- function(model) tryCatch(
    withCallingHandlers(
      gstat::fit.variogram(empirical@backend_data,model,fit.sills=isTRUE(spec@fit),
                           fit.ranges=isTRUE(spec@fit),fit.kappa=fit_kappa,
                           fit.method=if(weights=="cressie")7 else 6),
      warning=function(w){warns<<-c(warns,conditionMessage(w));invokeRestart("muffleWarning")}),
    error=function(e)e)
  # gstat's unconstrained fit can converge to an invalid model (negative
  # range/psill), which then fails cryptically at prediction time. Such
  # fits are rejected and retried from deterministic alternative starts;
  # the valid fit with the smallest SSErr wins, and the retries are
  # recorded in diagnostics.
  valid_model <- function(m) {
    if (inherits(m,"error") || is.null(m)) return(FALSE)
    non_nug <- as.character(m$model) != "Nug"
    all(is.finite(m$psill)) && all(m$psill >= 0) &&
      all(is.finite(m$range)) && all(m$range[non_nug] > 0)
  }
  fit <- fit_one(init)
  attempts <- 1L; invalid_rejected <- FALSE
  if (!valid_model(fit) && isTRUE(spec@fit)) {
    invalid_rejected <- TRUE
    rg <- max(empirical@backend_data$dist, na.rm=TRUE) / 3
    k <- length(spec@models); non_nug <- as.character(init$model) != "Nug"
    total_psill <- sum(init$psill[non_nug])
    variant <- function(ranges, equal_psill = TRUE) {
      m <- init
      m$range[non_nug] <- ranges
      if (equal_psill && k > 0L) m$psill[non_nug] <- total_psill / k
      m
    }
    spread <- if (k > 1L) rg * exp(seq(log(0.2), log(2.5), length.out=k)) else rg
    starts <- list(variant(rev(init$range[non_nug]), FALSE),
                   variant(init$range[non_nug] * 0.5),
                   variant(init$range[non_nug] * 2),
                   variant(spread),
                   variant(rev(spread)))
    candidates <- list()
    for (st in starts) {
      attempts <- attempts + 1L
      cand <- fit_one(st)
      if (valid_model(cand)) candidates[[length(candidates)+1L]] <- cand
    }
    if (!length(candidates))
      .gs_abort(sprintf("Variogram fitting failed: the declared model (%s) could not be fitted to a valid variogram (negative/non-finite psill or range, or backend failure) from any starting value tried. Supply declared starting psill/range values, a simpler structure, or fit = FALSE with declared parameters.",
                        paste(spec@models, collapse="+")),
                "agrigeostat_error_numerical")
    scores <- vapply(candidates, function(m) attr(m,"SSErr") %||% Inf, numeric(1))
    fit <- candidates[[which.min(scores)]]
  } else if (inherits(fit,"error")) {
    .gs_abort(paste0("Variogram fitting failed: ",conditionMessage(fit)),
              "agrigeostat_error_numerical",parent=fit)
  }
  singular <- isTRUE(attr(fit,"singular"))
  status <- if (singular) "singular" else if (length(warns)) "backend_warning" else "ok"
  if (singular || length(warns))
    .gs_warn(sprintf("Variogram fit status is '%s'%s. Inspect the empirical variogram and model before interpreting predictions.",
                     status,
                     if(length(warns)) paste0(" (backend: ",paste(unique(warns),collapse="; "),")") else ""),
             "agrigeostat_warning_variogram")
  envelope<-if(!is.null(env_opts)) .gs_variogram_envelope(fit,empirical,spec,env_opts) else NULL
  GeoStatVariogramFit(model=tibble::as_tibble(fit),backend_fit=fit,spec=spec,empirical=empirical,engine="gstat",
    diagnostics=list(sserr=attr(fit,"SSErr"),singular=singular,status=status,
                     envelope=envelope,
                     envelope_meta=if(!is.null(envelope)) attr(envelope,"envelope_meta") else NULL,
                     estimator=empirical@settings$estimator,
                     backend_warnings=warns,
                     kappa_fitted=fit_kappa,
                     kappa_fixed=if(length(spec@kappa)) spec@kappa else NULL,
                     anisotropy_estimated=FALSE,
                     anisotropy_declared=!is.null(spec@anisotropy),
                     nested_components=length(spec@models),
                     fit_attempts=attempts,
                     invalid_fit_rejected=invalid_rejected))
}
.gs_auto_variogram_fit <- function(data,response,decluster_spec=NULL,estimator="matheron",envelope=NULL){
  e<-if(!is.null(decluster_spec)) .gs_weighted_variogram(data,response,decluster_spec) else gs_variogram(data,response,estimator=estimator)
  cands<-c("Sph","Exp","Gau")
  fits<-lapply(cands,function(m)try(suppressWarnings(gs_fit_variogram(vgm_spec(m),e,envelope=envelope)),silent=TRUE))
  ok<-!vapply(fits,inherits,logical(1),what="try-error")
  if(!any(ok)).gs_abort("Automatic variogram candidates all failed.","agrigeostat_error_variogram")
  score<-vapply(fits[ok],function(x)x@diagnostics$sserr%||%Inf,numeric(1))
  best<-fits[ok][[which.min(score)]]
  if (!identical(best@diagnostics$status,"ok"))
    .gs_warn(sprintf("Automatic variogram selection chose '%s' but its fit status is '%s'.",
                     best@spec@models[1], best@diagnostics$status),
             "agrigeostat_warning_variogram")
  best
}
