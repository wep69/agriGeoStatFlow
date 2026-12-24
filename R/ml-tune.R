#' Tune a Geo-ML learner using spatial resampling
#'
#' All candidates are evaluated on identical (paired) spatial folds:
#' the fold seed is common across candidates. The result is a tuning
#' comparison, not an external performance estimate (no nested CV);
#' that limitation is recorded in the metadata.
#' @export
gs_ml_tune <- function(object_or_spec, grid=NULL, metric="rmse", resampling=NULL, seed=NULL, ...) {
  if(!.gs_is_s7(object_or_spec,GeoStatFit)||object_or_spec@method!="ml") .gs_abort("`object_or_spec` must be a GeoStatFit created by gs_ml() in 0.8.0.","agrigeostat_error_ml")
  object<-object_or_spec;data<-object@data;response<-object@response;predictors<-object@provenance$predictors;learner<-object@spec
  rs<-resampling%||%object@provenance$resampling;if(!.gs_is_s7(rs,SpatialCVSpec)).gs_abort("Spatial resampling is required for tuning.","agrigeostat_error_ml")
  p<-length(predictors)
  if(is.null(grid)){mtry<-unique(pmax(1L,pmin(p,as.integer(round(c(sqrt(p),p/3,p/2))))));grid<-expand.grid(mtry=mtry,min_node_size=c(3L,5L,10L),KEEP.OUT.ATTRS=FALSE,stringsAsFactors=FALSE)}
  if(!is.data.frame(grid)||!all(c("mtry","min_node_size")%in%names(grid))).gs_abort("`grid` must contain `mtry` and `min_node_size` columns.","agrigeostat_error_ml")
  if(any(!is.finite(grid$mtry))||any(grid$mtry<1|grid$mtry>p)||any(!is.finite(grid$min_node_size))||any(grid$min_node_size<1)) .gs_abort("Tuning grid requires finite `mtry` in [1, number of predictors] and `min_node_size >= 1`.","agrigeostat_error_ml")
  grid$mtry<-as.integer(grid$mtry);grid$min_node_size<-as.integer(grid$min_node_size)
  if(!metric%in%c("rmse","me")).gs_abort("0.8.0 tuning metric must be `rmse` or `me`.","agrigeostat_error_ml")
  dots<-list(...);if(length(dots)) .gs_abort(paste0("Unknown gs_ml_tune() argument(s): ",paste(names(dots),collapse=", "),"."),"agrigeostat_error_ml")
  ans<-vector("list",nrow(grid));cv_preds<-vector("list",nrow(grid));for(i in seq_len(nrow(grid))){lrn<-do.call(ml_ranger,c(list(mtry=grid$mtry[i],min_node_size=grid$min_node_size[i],num_trees=learner@num_trees,quantiles=learner@quantiles,importance=learner@importance,num_threads=learner@num_threads,replace=learner@replace,sample_fraction=learner@sample_fraction),learner@options));cv<-.gs_ml_cv(data,response,predictors,lrn,rs,seed);cv_preds[[i]]<-cv$predictions;ans[[i]]<-tibble::tibble(candidate=i,mtry=grid$mtry[i],min_node_size=grid$min_node_size[i],rmse=cv$metrics$rmse,me=cv$metrics$me)}
  tab<-do.call(rbind,ans)
  unc<-.gs_criterion_uncertainty(cv_preds,metric,seed=seed %||% 20261224L)
  tab<-cbind(tab,uncertainty_criterion=metric,unc$table)
  ord<-if(metric=="rmse")order(tab$rmse) else order(abs(tab$me));tab$rank<-match(seq_len(nrow(tab)),ord);best<-tab[ord[1],]
  best_spec<-do.call(ml_ranger,c(list(mtry=best$mtry,min_node_size=best$min_node_size,num_trees=learner@num_trees,quantiles=learner@quantiles,importance=learner@importance,num_threads=learner@num_threads,replace=learner@replace,sample_fraction=learner@sample_fraction),learner@options))
  GeoStatCompare(table=tab,criterion=metric,metadata=list(purpose="hyperparameter_tuning_not_external_performance",paired_folds=TRUE,selection_bias="Best candidate selected on the same CV that reports its score; not nested/external performance. Tuning inside the reported CV is leakage for performance estimation: use nested spatial CV or a held-out area for an external estimate. Criterion-uncertainty intervals (paired fold bootstrap) do not remove selection bias.",criterion_uncertainty_method=unc$method,resampling=rs,seed=seed,best_spec=best_spec))
}
