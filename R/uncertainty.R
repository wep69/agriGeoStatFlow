
# Interval summary with per-row replicate counts and Monte Carlo
# standard errors. Rows with fewer than two finite replicates get NA
# endpoints (never a silent point interval) and are counted.
.gs_interval_summary <- function(M, level) {
  M <- as.matrix(M)
  a <- (1 - level) / 2
  n_rep <- rowSums(is.finite(M))
  summ <- function(f) apply(M, 1, function(z) {
    z <- z[is.finite(z)]; if (length(z) < 2L) NA_real_ else f(z)
  })
  tibble::tibble(
    mean = summ(mean), sd = summ(stats::sd),
    lower = summ(function(z) stats::quantile(z, a, names = FALSE)),
    median = summ(stats::median),
    upper = summ(function(z) stats::quantile(z, 1 - a, names = FALSE)),
    mcse_mean = summ(function(z) stats::sd(z) / sqrt(length(z))),
    mcse_lower = apply(M, 1, .gs_quantile_mcse, p = a),
    mcse_upper = apply(M, 1, .gs_quantile_mcse, p = 1 - a),
    n_rep = as.integer(n_rep),
    n_missing_rep = as.integer(ncol(M) - n_rep)
  )
}

#' Standardize uncertainty summaries without merging uncertainty sources
#'
#' Interval summaries carry Monte Carlo standard errors
#' (`mcse_mean`, `mcse_lower`, `mcse_upper`) and per-location replicate
#' counts (`n_rep`, `n_missing_rep`). A location with fewer than two
#' finite replicates receives NA endpoints with a warning, never a
#' silent point interval. Coverage summaries report the binomial Monte
#' Carlo SE and count missing intervals/truths explicitly. Bootstrap
#' products labelled as sensitivity distributions (block/idw) warn when
#' summarized as intervals. `type = "se"` is defined only for a fitted
#' model, not for simulation/bootstrap objects.
#'
#' Phase 3B decision/conformal types (declared via `...`, never
#' silently ignored): `type = "exceedance"` (threshold/direction),
#' `"ccdf"` (joint block-mean complementary CDF and area fraction;
#' thresholds/weights), `"expected_loss"` (threshold/direction/
#' unit_cost/weights), `"management_zones"` (n_zones/threshold/seed/
#' n_boot/weights) and `"posterior_hdi"` (threshold/delta/rope/probs;
#' posterior draws/marginals only) consume simulation/bootstrap
#' replicates or a posterior surface / Bayesian fit with `newdata`.
#' Posterior probabilities and ensemble frequencies are labelled
#' distinctly (`probability_type`, `source`) and never merged.
#' `type = "conformal"` requires the exchangeability hypothesis and
#' marginal estimand to be named (`exchangeability`, `estimand`),
#' plus `prediction` and either a GeoStatCV object or an independent
#' `calibration` set; see the Phase 3B NEWS for the guarantee
#' labelling. Unknown or inapplicable `...` arguments are errors.
#' @export
gs_uncertainty <- function(object, type = c("se","interval","simulation","coverage","calibration","exceedance","ccdf","expected_loss","management_zones","posterior_hdi","conformal"), level = 0.95, ...) {
  type<-match.arg(type)
  if(length(level)!=1L||!is.finite(level)||level<=0||level>=1) .gs_abort("`level` must lie in (0,1).","agrigeostat_error_uncertainty")
  dots<-list(...)
  decision_types<-c("exceedance","ccdf","expected_loss","management_zones","posterior_hdi")
  allowed_by_type<-list(
    se=c("newdata"), interval=character(), simulation=character(),
    coverage=c("truth"), calibration=c("truth","levels"),
    exceedance=c("newdata","threshold","direction","coords","allow_sensitivity_decision"),
    ccdf=c("newdata","threshold","direction","thresholds","weights","coords","allow_sensitivity_decision"),
    expected_loss=c("newdata","threshold","direction","unit_cost","weights","coords","allow_sensitivity_decision"),
    management_zones=c("newdata","n_zones","threshold","seed","n_boot","weights","coords","allow_sensitivity_decision"),
    posterior_hdi=c("newdata","threshold","delta","rope","probs","coords"),
    conformal=c("prediction","prediction_se","prediction_coords","calibration","calibration_source","calibration_coords","normalized","method","exchangeability","estimand","bandwidth"))
  unknown_dots<-setdiff(names(dots),allowed_by_type[[type]])
  if(length(unknown_dots)) .gs_abort(sprintf("Unknown or inapplicable gs_uncertainty() argument(s) for type = \"%s\": %s. Declared arguments for this type are %s; inapplicable declarations are refused instead of being silently ignored.",type,paste(unknown_dots,collapse=", "),if(length(allowed_by_type[[type]]))paste(allowed_by_type[[type]],collapse=", ")else"(none)"),"agrigeostat_error_uncertainty")
  if(type=="conformal")
    return(.gs_conformal(object,as.numeric(level),dots))
  if(type %in% decision_types){
    obj<-object
    if(.gs_is_s7(object,GeoStatFit)){
      if(object@method!="bayes")
        .gs_abort(sprintf("`type = \"%s\"` from a fitted model requires a Bayesian fit (posterior draws/marginals) or simulation/bootstrap replicates; a classical fit supplies no replicates. Use gs_simulate()/gs_bootstrap() first, or gs_bayes().",type),"agrigeostat_error_uncertainty")
      nd<-dots$newdata %||% NULL
      if(is.null(nd)) .gs_abort(sprintf("For a Bayesian GeoStatFit, supply `newdata =` so posterior draws/marginals at those locations can be summarised as type = \"%s\".",type),"agrigeostat_error_uncertainty")
      obj<-gs_posterior_predict(object,nd,level=level,
        threshold=dots$threshold,delta=dots$delta,rope=dots$rope)
      dots$newdata<-NULL
    } else if(!is.null(dots$newdata)){
      .gs_abort("`newdata` applies only when `object` is a Bayesian GeoStatFit; this object already stores its support/replicates. Refusing to ignore it silently.","agrigeostat_error_uncertainty")
    }
    return(switch(type,
      exceedance=.gs_decision_exceedance(obj,as.numeric(level),dots),
      ccdf=.gs_decision_ccdf(obj,as.numeric(level),dots),
      expected_loss=.gs_decision_expected_loss(obj,as.numeric(level),dots),
      management_zones=.gs_decision_zones(obj,as.numeric(level),dots),
      posterior_hdi=.gs_decision_posterior_hdi(obj,as.numeric(level),dots)))
  }
  if(.gs_is_s7(object,GeoStatFit)){
    if(type!="se") .gs_abort("A fitted GeoStatFit directly supplies kriging standard error only; use gs_simulate() or gs_bootstrap() for interval distributions.","agrigeostat_error_uncertainty")
    if(!is.null(dots$truth)||!is.null(dots$levels)) .gs_abort("`truth`/`levels` apply to coverage/calibration of simulation/bootstrap replicates, not to a kriging-SE summary.","agrigeostat_error_uncertainty")
    nd<-dots$newdata %||% NULL
    if(is.null(nd)) .gs_abort("For a GeoStatFit, supply `newdata =` to summarize kriging standard error.","agrigeostat_error_uncertainty")
    d<-gs_predict(object,nd,type="se")
    return(GeoStatUncertainty(data=d,source="kriging_standard_error",type="se",level=as.numeric(level),metadata=list(method=object@method,engine=object@engine)))
  }
  if(.gs_is_s7(object,GeoStatSimulation)) source<-if(object@conditional)"conditional_simulation" else "unconditional_simulation"
  else if(.gs_is_s7(object,GeoStatBootstrap)) source<-paste0("bootstrap_",object@scheme)
  else .gs_abort("`object` must be GeoStatFit, GeoStatSimulation, or GeoStatBootstrap for this type (posterior surfaces and GeoStatCV feed the decision/conformal types).","agrigeostat_error_uncertainty")
  if(type=="se")
    .gs_abort("`type = 'se'` is defined for a GeoStatFit only; simulation/bootstrap objects supply interval, simulation or coverage summaries. Refusing to silently return an interval instead.","agrigeostat_error_uncertainty")
  M<-.gs_sim_matrix(object)
  if(type=="simulation")
    return(GeoStatUncertainty(data=M,source=source,type="simulation",level=as.numeric(level),metadata=list(n=ncol(M))))
  if(ncol(M)<2L)
    .gs_abort("Interval/coverage summaries require at least two replicates; a single replicate is not an interval.","agrigeostat_error_uncertainty")
  if(.gs_is_s7(object,GeoStatBootstrap) && identical(object@metadata$predictive,FALSE))
    .gs_warn("This bootstrap product is a sensitivity distribution of the refitted predictor, NOT a predictive interval: it omits conditional spatial uncertainty. See metadata$interpretation.",
             "agrigeostat_warning_bootstrap")
  sm<-.gs_interval_summary(M,level)
  n_bad<-sum(sm$n_rep<2L)
  if(n_bad>0L)
    .gs_warn(sprintf("%d location(s) have fewer than two finite replicates; their interval endpoints are NA (see n_rep), not point intervals.",n_bad),
             "agrigeostat_warning_uncertainty")
  # Missing replicates and small ensembles are counted/warned in
  # every summary type, not only when a row drops below two
  # replicates: half-NA replicates previously reported
  # n_missing = 0 / status ok, and a 19-replicate ensemble reported
  # nominal 95% coverage with no caveat although quantile-interval
  # coverage/PIT are materially biased at that size.
  n_missing_rep_cells<-sum(!is.finite(M))
  if(n_missing_rep_cells>0L)
    .gs_warn(sprintf("%d of %d replicate values are missing/non-finite across %d location(s); they are counted in n_missing_replicates/n_rows_missing_replicates and excluded per location, never silently treated as a complete ensemble.",
                     n_missing_rep_cells,length(M),sum(sm$n_missing_rep>0L)),
             "agrigeostat_warning_uncertainty")
  n_rep_min<-min(sm$n_rep)
  if(n_rep_min>=2L&&n_rep_min<40L)
    .gs_warn(sprintf("Small ensemble: minimum finite replicates per location is %d (< 40). Quantile-interval coverage and PIT are materially biased at this size (nominal 95%% coverage can be ~0.87 at m = 19 even when the truth follows the replicate distribution); read coverage/PIT as small-ensemble diagnostics, not calibrated probabilities.",
                     n_rep_min),
             "agrigeostat_warning_uncertainty")
  if(type=="calibration"){
    truth<-dots$truth %||% NULL
    if(is.null(truth)) .gs_abort("Calibration summaries require `truth =` on the same support.","agrigeostat_error_uncertainty")
    levels<-.gs_check_levels(dots$levels %||% c(0.5,0.8,0.9,0.95))
    cal_source<-paste0(source,if(.gs_is_s7(object,GeoStatBootstrap)&&identical(object@metadata$predictive,FALSE)) "_sensitivity_not_predictive" else "_ensemble_replicates")
    cal<-.gs_calibration_ensemble(M,truth,levels=levels,source=cal_source)
    if(any(cal$table$n_missing>0L))
      .gs_warn(sprintf("Calibration uses %d of %d locations at the widest level; missing truth/replicates are counted per level in n_missing.",max(cal$table$n_used),length(truth)),"agrigeostat_warning_uncertainty")
    return(GeoStatUncertainty(data=cal$table,source=cal_source,
      type="calibration",level=as.numeric(level),
      metadata=list(n_rep=ncol(M),n_rep_min=cal$summary$n_rep_min,
                    n_missing_replicates=cal$summary$n_missing_replicates,
                    n_rows_missing_replicates=cal$summary$n_rows_missing_replicates,
                    small_ensemble=cal$summary$small_ensemble,
                    calibration_summary=cal$summary,
                    pit=cal$pit,crps_per_location=cal$crps,
                    levels=levels)))
  }
  if(type=="coverage"){
    truth<-dots$truth %||% NULL
    if(is.null(truth)) .gs_abort("Coverage summaries require `truth =` on the same support.","agrigeostat_error_uncertainty")
    truth<-as.numeric(truth)
    if(length(truth)!=nrow(sm)) .gs_abort("`truth` length must equal the simulation/bootstrap support size.","agrigeostat_error_uncertainty")
    usable<-is.finite(truth)&is.finite(sm$lower)&is.finite(sm$upper)
    n_used<-sum(usable)
    cov<-if(n_used) mean(truth[usable]>=sm$lower[usable] & truth[usable]<=sm$upper[usable]) else NA_real_
    width<-if(n_used) mean(sm$upper[usable]-sm$lower[usable]) else NA_real_
    if(n_used<length(truth))
      .gs_warn(sprintf("Coverage uses %d of %d locations; %d were excluded for missing truth or interval and are counted in n_missing.",n_used,length(truth),length(truth)-n_used),
               "agrigeostat_warning_uncertainty")
    # The sensitivity (non-predictive) label travels on coverage
    # products too, not only on calibration: source, summary and
    # the data row all carry it.
    cal_source<-paste0(source,if(.gs_is_s7(object,GeoStatBootstrap)&&identical(object@metadata$predictive,FALSE)) "_sensitivity_not_predictive" else "_ensemble_replicates")
    cal<-.gs_calibration_ensemble(M,truth,levels=level,
      source=cal_source)
    return(GeoStatUncertainty(
      data=tibble::tibble(coverage=cov,mcse_coverage=.gs_prob_mcse(cov,n_used),
                          mean_width=width,level=level,n=length(truth),
                          n_used=n_used,n_missing=length(truth)-n_used,
                          crps=cal$summary$crps,
                          mcse_crps=cal$summary$mcse_crps,
                          interval_score=cal$table$interval_score[1],
                          pit_mean=cal$summary$pit_mean,
                          pit_sd=cal$summary$pit_sd,
                          pit_ks=cal$summary$pit_ks,
                          source=cal_source,
                          status=cal$table$status[1],
                          n_rep=ncol(M),
                          n_rep_min=cal$summary$n_rep_min,
                          n_missing_replicates=cal$summary$n_missing_replicates,
                          n_rows_missing_replicates=cal$summary$n_rows_missing_replicates),
      source=cal_source,type="coverage",level=as.numeric(level),
      metadata=list(n_rep=ncol(M),n_rep_min=cal$summary$n_rep_min,
                    n_missing_replicates=cal$summary$n_missing_replicates,
                    n_rows_missing_replicates=cal$summary$n_rows_missing_replicates,
                    small_ensemble=cal$summary$small_ensemble,
                    calibration_summary=cal$summary,
                    pit=cal$pit)))
  }
  GeoStatUncertainty(data=sm,source=source,type="interval",level=as.numeric(level),
                     metadata=list(n_rep=ncol(M),
                                   mcse_median=c(lower=stats::median(sm$mcse_lower,na.rm=TRUE),
                                                 upper=stats::median(sm$mcse_upper,na.rm=TRUE))))
}
