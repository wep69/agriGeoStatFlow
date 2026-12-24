
.gs_gstat_args<-function(spec){n<-spec@neighborhood;list(nmax=n@max_n,nmin=n@min_n,maxdist=n@radius)}
.gs_formula_for_spec<-function(spec)if(identical(spec@options$method,"uk"))stats::reformulate(spec@covariates,response=spec@response) else .gs_formula(spec@response)
.gs_provenance_basic<-function(engine,method)list(package_version=.gs_package_version(),R_version=as.character(getRversion()),engine=engine,engine_version=as.character(utils::packageVersion(engine)),method=method,timestamp=as.character(Sys.time()))

.gs_empirical_for <- function(data, response, decluster_spec,
                              estimator = "matheron") {
  if (!is.null(decluster_spec)) .gs_weighted_variogram(data, response, decluster_spec)
  else gs_variogram(data, response, estimator = estimator)
}

# Variogram estimation honouring the declared spec. For universal kriging
# the empirical variogram is computed on trend residuals (OLS first, then
# one GLS re-estimation of the trend under the fitted covariance), never
# on the raw response, whose trend would inflate sill and range.
.gs_estimate_variogram <- function(spec) {
  m <- spec@options$method %||% "ok"; r <- spec@response
  decl <- spec@options$decluster %||% NULL
  if (.gs_is_s7(spec@variogram, GeoStatVariogramFit))
    return(list(vf = spec@variogram, source = "user_supplied_fitted_variogram",
                trend_coefficients = NULL))
  estimator <- spec@options$variogram_estimator %||% "matheron"
  envelope <- spec@options$variogram_envelope %||% NULL
  fit_one <- function(data, response) {
    if (.gs_is_s7(spec@variogram, VariogramSpec))
      gs_fit_variogram(spec@variogram,
                       .gs_empirical_for(data, response, decl, estimator),
                       envelope = envelope)
    else .gs_auto_variogram_fit(data, response, decl,
                                estimator = estimator,
                                envelope = envelope)
  }
  if (!identical(m, "uk"))
    return(list(vf = fit_one(spec@data, r),
                source = if (!is.null(decl)) "decluster_weighted_empirical" else "empirical_response",
                trend_coefficients = NULL))
  # Universal kriging: residual variogram with GLS iteration.
  y <- as.numeric(spec@data[[r]])
  X <- cbind(1, as.matrix(sf::st_drop_geometry(spec@data)[, spec@covariates, drop = FALSE]))
  colnames(X) <- c("(Intercept)", spec@covariates)
  if (qr(X)$rank < ncol(X))
    .gs_abort("Universal-kriging trend design is rank deficient (collinear covariates).","agrigeostat_error_fit")
  beta <- as.numeric(qr.coef(qr(X), y))
  resid <- y - as.numeric(X %*% beta)
  if (stats::sd(resid) <= .Machine$double.eps * max(1, stats::sd(y)))
    .gs_abort("Trend residuals are (numerically) constant; the residual variogram is not identifiable.","agrigeostat_error_fit")
  dres <- spec@data; dres$.gs_trend_residual <- resid
  vf <- fit_one(dres, ".gs_trend_residual")
  source <- "trend_residuals_ols"
  # One GLS trend re-estimation under the fitted residual covariance,
  # then refit the variogram on GLS residuals (dense gate declared).
  if (nrow(spec@data) <= 2000L) {
    xy <- .gs_aniso_transform(.gs_coords(spec@data),
                              if (.gs_is_s7(vf@spec, VariogramSpec)) vf@spec@anisotropy else NULL)
    S <- .gs_model_covariance(vf@backend_fit, as.matrix(stats::dist(xy)))
    Si <- tryCatch(solve(S + diag(1e-10 * max(diag(S)), nrow(S))), error = function(e) NULL)
    if (!is.null(Si)) {
      XtSi <- crossprod(X, Si)
      beta_gls <- tryCatch(as.numeric(solve(XtSi %*% X, XtSi %*% y)), error = function(e) NULL)
      if (!is.null(beta_gls) && all(is.finite(beta_gls))) {
        beta <- beta_gls
        resid <- y - as.numeric(X %*% beta)
        if (stats::sd(resid) > .Machine$double.eps * max(1, stats::sd(y))) {
          dres$.gs_trend_residual <- resid
          vf <- fit_one(dres, ".gs_trend_residual")
          source <- "trend_residuals_gls_iterated"
        }
      }
    }
  } else {
    source <- "trend_residuals_ols_dense_gls_skipped_n_gt_2000"
  }
  names(beta) <- colnames(X)
  list(vf = vf, source = source, trend_coefficients = beta)
}

#' Fit a geostatistical specification
#'
#' Universal kriging estimates its variogram from trend residuals (with
#' one GLS trend re-estimation), never from the raw response. Declared
#' `meas_error`/`decluster` options from [gs_spec()] are honoured and
#' recorded in the provenance; duplicated locations and singular
#' variogram fits are warned about with an explicit status. Replicated
#' locations are averaged (mean response/covariates, counts in
#' `provenance$duplicates`) for the prediction engine, because two or
#' more duplicated locations make the kriging system singular; the
#' stored data, empirical variogram and CV folds keep every row.
#' @export
gs_fit <- function(spec,data=NULL,engine=NULL,seed=NULL,...){
  if(!.gs_is_s7(spec,GeoStatSpec)) .gs_abort("`spec` must be created by gs_spec().","agrigeostat_error_spec")
  dots<-list(...)
  if(length(dots)) .gs_abort(paste0("Unknown gs_fit() argument(s): ",paste(names(dots),collapse=", "),". Arguments are never accepted and ignored."),"agrigeostat_error_spec")
  if(!is.null(data)){
    spec@data<-.gs_point_sf(data,"gs_fit()")
    if(!spec@response%in%names(spec@data)) .gs_abort("Replacement `data` lack the response column.","agrigeostat_error_spec")
    .gs_check_response_values(spec@data[[spec@response]],spec@response,"gs_fit()",
      require_variation=!identical(spec@options$method,"idw"),
      min_n=if(identical(spec@options$method,"idw"))1L else 5L)
    .gs_check_covariates(spec@data,spec@covariates,"gs_fit()")
  }
  if(!is.null(engine)&&engine!=spec@engine) .gs_abort("Explicit engine disagrees with spec.","agrigeostat_error_engine")
  m<-spec@options$method%||%"ok";r<-spec@response;f<-.gs_formula_for_spec(spec);ga<-.gs_gstat_args(spec);vf<-NULL
  nbh<-spec@neighborhood
  custom_nb <- nbh@shape=="ellipse" || nbh@sectors!=1L
  if(custom_nb && m=="block")
    .gs_abort("Ellipse/sector neighborhoods are not implemented for block kriging; refusing rather than silently using a circle.","agrigeostat_error_spec")
  if(nbh@min_n>nrow(spec@data))
    .gs_abort(sprintf("Neighborhood `min_n` (%d) exceeds the number of observations (%d).",nbh@min_n,nrow(spec@data)),"agrigeostat_error_spec")
  dup_status <- if(spec@geometry@dimension==2L) .gs_duplicate_status(spec@data,r) else list(n_duplicated_rows=0L)
  # Engine data: one row per location (replicate means). Without this,
  # >=2 duplicated locations make the gstat system singular and every
  # prediction NA. Stored data/variogram/CV folds keep all rows.
  agg <- if (spec@geometry@dimension==2L)
    .gs_aggregate_duplicates(spec@data, c(r, spec@covariates))
  else list(data = spec@data, aggregated = FALSE)
  engine_data <- agg$data
  dup_status$aggregated_for_prediction <- isTRUE(agg$aggregated)
  dup_status$aggregation <- if (isTRUE(agg$aggregated)) "mean_by_location" else "none"
  dup_status$engine_rows <- nrow(engine_data)
  vario_source <- NULL; trend_coef <- NULL; meas_var <- NULL
  if(m%in%c("ok","sk","uk","block")){
    est <- .gs_estimate_variogram(spec); vf <- est$vf
    vario_source <- est$source; trend_coef <- est$trend_coefficients
    args<-c(list(id=r,formula=f,data=engine_data,model=vf@backend_fit),ga)
    if(m=="sk")args$beta<-as.numeric(spec@options$mean)
    eng<-do.call(gstat::gstat,args)
    me <- spec@options$meas_error %||% NULL
    if(!is.null(me)){
      total_sill <- sum(vf@backend_fit$psill)
      meas_var <- if(length(me@variance)) me@variance else me@fraction * total_sill
      nug <- sum(vf@backend_fit$psill[vf@backend_fit$model=="Nug"])
      if(meas_var > nug + 1e-12)
        .gs_warn(sprintf("Declared measurement-error variance (%.6g) exceeds the fitted nugget (%.6g); the micro-scale component is set to zero and the excess is treated as measurement error in filtered prediction.",meas_var,nug),
                 "agrigeostat_warning_meas_error")
    }
  }else if(m=="idw"){
    idp<-as.numeric(spec@options$idp%||%2)
    if(length(idp)!=1L||!is.finite(idp)||idp<=0) .gs_abort("IDW power must be a single positive value.","agrigeostat_error_fit")
    eng<-do.call(gstat::gstat,c(list(id=r,formula=f,data=engine_data,set=list(idp=idp)),ga))
  }else .gs_abort("Unsupported method.","agrigeostat_error_fit")
  pr<-.gs_provenance_basic("gstat",m);pr$seed<-seed;pr$block<-spec@options$block%||%NULL
  pr$covariates<-spec@covariates
  pr$variogram_source<-vario_source; pr$trend_coefficients<-trend_coef
  pr$duplicates<-dup_status
  pr$declustered<-!is.null(spec@options$decluster)
  pr$meas_error_variance<-meas_var
  pr$meas_error_known<-if(!is.null(spec@options$meas_error)) isTRUE(spec@options$meas_error@known) else NULL
  pr$prediction_target<-if(!is.null(meas_var)) "latent_signal_excluding_measurement_error" else "response"
  pr$neighborhood_custom<-custom_nb
  GeoStatFit(spec=spec,engine_fit=eng,engine="gstat",method=m,data=spec@data,response=r,variogram_fit=vf,provenance=pr)
}
