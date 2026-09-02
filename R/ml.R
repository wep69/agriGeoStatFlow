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
  list(data=data,response=response,predictors=predictors)
}
.gs_ranger_fit <- function(data,response,predictors,learner,seed=NULL) {
  .gs_require("ranger","Geo-Machine Learning")
  df<-sf::st_drop_geometry(data); args<-list(dependent.variable.name=response,data=df[,c(response,predictors),drop=FALSE],
    num.trees=learner@num_trees,quantreg=TRUE,importance=learner@importance,num.threads=learner@num_threads,
    replace=learner@replace,sample.fraction=learner@sample_fraction,seed=seed)
  if(length(learner@mtry))args$mtry<-as.integer(learner@mtry)
  if(length(learner@min_node_size))args$min.node.size<-as.integer(learner@min_node_size)
  if(length(learner@options))args<-c(args,learner@options)
  do.call(ranger::ranger,args)
}
.gs_ranger_mean <- function(model,newdata,predictors,num_threads=1L){df<-.gs_ml_predictor_frame(newdata,predictors);as.numeric(predict(model,data=df,num.threads=num_threads)$predictions)}
.gs_ml_cv <- function(data,response,predictors,learner,resampling,seed=NULL) {
  folds<-.gs_spatial_folds(data,resampling,seed);out<-vector("list",length(folds))
  for(i in seq_along(folds)){f<-folds[[i]];m<-.gs_ranger_fit(data[f$train,],response,predictors,learner,if(is.null(seed))NULL else seed+i);pr<-.gs_ranger_mean(m,data[f$test,],predictors,learner@num_threads);out[[i]]<-tibble::tibble(row_id=f$test,observed=as.numeric(data[[response]][f$test]),predicted=pr,error=pr-as.numeric(data[[response]][f$test]),fold=f$fold,rep=f$rep,n_train=length(f$train),n_test=length(f$test))}
  pred<-do.call(rbind,out);list(predictions=pred,metrics=.gs_metrics(pred$observed,pred$predicted,NULL),folds=folds)
}
#' Fit a spatially validated Geo-Machine-Learning model
#' @export
gs_ml <- function(data,response,predictors,learner=ml_ranger(),resampling=spcv_blocks(k=5),seed=NULL,...) {
  q<-rlang::enquo(response);resp<-.gs_col_name(data,q);v<-.gs_ml_validate(data,resp,predictors,learner,resampling)
  cv<-.gs_ml_cv(v$data,v$response,v$predictors,learner,resampling,seed)
  fit<-.gs_ranger_fit(v$data,v$response,v$predictors,learner,seed)
  pr<-list(package_version=.gs_package_version(),R_version=as.character(getRversion()),engine="ranger",engine_version=as.character(utils::packageVersion("ranger")),method="ml",timestamp=as.character(Sys.time()),seed=seed,predictors=v$predictors,resampling=resampling,cv_predictions=cv$predictions,cv_metrics=cv$metrics,cv_folds=cv$folds,quantiles=learner@quantiles,uncertainty="QRF conditional quantiles; not kriging standard errors")
  GeoStatFit(spec=learner,engine_fit=fit,engine="ranger",method="ml",data=v$data,response=v$response,variogram_fit=NULL,provenance=pr)
}
.gs_ml_product <- function(newdata, values, names_out, type, provenance) {
  values<-as.matrix(values);if(is.null(colnames(values)))colnames(values)<-names_out
  if(inherits(newdata,"sf")){out<-newdata;for(j in seq_along(names_out))out[[names_out[j]]]<-values[,j];return(out)}
  if(inherits(newdata,"stars")){dims<-dim(newdata[[1]]);out<-newdata[0];for(j in seq_along(names_out))out[[names_out[j]]]<-array(values[,j],dim=dims);return(GeoStatSurface(data=out,type=type,provenance=provenance))}
  .gs_abort("Unsupported ML prediction container.","agrigeostat_error_ml")
}
.gs_predict_ml <- function(object,newdata,type,quantiles=NULL) {
  p<-object@provenance$predictors;df<-.gs_ml_predictor_frame(newdata,p)
  if(type=="prediction"){z<-predict(object@engine_fit,data=df,num.threads=object@spec@num_threads)$predictions;return(.gs_ml_product(newdata,matrix(as.numeric(z),ncol=1L),"prediction","prediction",object@provenance))}
  if(type=="quantile"){q<-quantiles%||%object@spec@quantiles;if(any(!is.finite(q)|q<=0|q>=1)).gs_abort("ML quantiles must lie in (0,1).","agrigeostat_error_ml");z<-predict(object@engine_fit,data=df,type="quantiles",quantiles=q,num.threads=object@spec@num_threads)$predictions;if(is.null(dim(z)))z<-matrix(z,ncol=1L);nms<-paste0("q",sprintf("%02d",round(100*q)));return(.gs_ml_product(newdata,z,nms,"quantile",object@provenance))}
  if(type=="se").gs_abort("`ranger` standard-error estimates are not treated as predictive uncertainty in 0.8.0. Use `type = 'quantile'` for QRF conditional quantiles.","agrigeostat_error_ml")
  .gs_abort("Probability/indicator outputs are not defined for the 0.8.0 regression ML route.","agrigeostat_error_ml")
}
.gs_predict_rk <- function(object,newdata,type,quantiles=NULL) {
  if(type=="quantile").gs_abort("Residual-kriging quantiles are not reported in 0.8.0 because adding a kriged residual to QRF quantiles does not propagate joint model uncertainty.","agrigeostat_error_ml")
  ml<-object@engine_fit$ml_fit;rf<-.gs_predict_ml(ml,newdata,"prediction",quantiles);rp<-gs_predict(object@engine_fit$residual_fit,newdata,type=if(type=="se")"se" else "prediction")
  if(type=="se") return(rp)
  if(inherits(newdata,"sf")){rf$prediction<-as.numeric(rf$prediction)+as.numeric(rp$prediction);return(rf)}
  if(inherits(rf,"GeoStatSurface")||.gs_is_s7(rf,GeoStatSurface)){out<-rf@data;out[[1]]<-out[[1]]+rp@data[[1]];return(GeoStatSurface(data=out,type="prediction",provenance=object@provenance))}
  .gs_abort("Unsupported residual-kriging prediction container.","agrigeostat_error_ml")
}
