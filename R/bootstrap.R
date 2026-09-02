.gs_boot_spec <- function(object,data,variogram=NULL) GeoStatSpec(data=data,response=object@spec@response,covariates=object@spec@covariates,geometry=object@spec@geometry,variogram=variogram,neighborhood=object@spec@neighborhood,transform=object@spec@transform,engine=object@spec@engine,options=object@spec@options)
.gs_prediction_vector <- function(fit,newdata){p<-gs_predict(fit,newdata);if(.gs_is_s7(p,GeoStatSurface))return(as.numeric(p@data[[1]]));if(.gs_is_s7(p,GeoStatVoxel))return(as.numeric(p@data[[1]]));as.numeric(p$prediction)}
#' Propagate model and variogram uncertainty through refit resampling
#' @export
gs_bootstrap <- function(object, newdata = NULL, n = 999L, scheme = c("variogram","parametric","spatial_blocks"), level = 0.95, seed = NULL, ...) {
  if(!.gs_is_s7(object,GeoStatFit)||object@engine!="gstat") .gs_abort("`object` must be a fitted gstat GeoStatFit.","agrigeostat_error_simulation")
  scheme<-match.arg(scheme);if(!object@method%in%c("ok","sk","uk","block","idw")) .gs_abort("Bootstrap/refit workflows in 0.6.0 are restricted to classical univariate gstat fits.","agrigeostat_error_simulation");n<-as.integer(n);if(length(n)!=1L||is.na(n)||n<2L).gs_abort("`n` must be an integer >= 2.","agrigeostat_error_simulation");if(length(level)!=1L||!is.finite(level)||level<=0||level>=1).gs_abort("`level` must lie in (0,1).","agrigeostat_error_simulation")
  if(is.null(newdata))newdata<-object@data;if(!inherits(newdata,c("sf","stars"))).gs_abort("`newdata` must be sf or stars.","agrigeostat_error_simulation");.gs_memory_gate(.gs_support_n(newdata),n,1,512);if(!is.null(seed))set.seed(seed)
  pred<-matrix(NA_real_,nrow=.gs_support_n(newdata),ncol=n);fail<-character(); dots<-list(...)
  if(scheme%in%c("variogram","parametric") && !object@method%in%c("ok","sk")) .gs_abort("Variogram/parametric bootstrap in 0.6.0 is restricted to OK/SK fits.","agrigeostat_error_simulation")
  if(scheme%in%c("variogram","parametric")) {
    sims<-.gs_unconditional_values(object,object@data,n,seed); vs<-object@variogram_fit@spec
    for(b in seq_len(n)){
      tryCatch({sd<-object@data;tmp<-paste0(".gs_boot_",b);sd[[tmp]]<-sims[,b];emp<-gs_variogram(sd,tmp);vf<-gs_fit_variogram(vs,emp)
        if(scheme=="variogram")fd<-object@data else {fd<-object@data;fd[[object@response]]<-sims[,b]}
        fitb<-gs_fit(.gs_boot_spec(object,fd,vf));pred[,b]<-.gs_prediction_vector(fitb,newdata)},error=function(e){fail<<-c(fail,paste0("replicate ",b,": ",conditionMessage(e)))})
    }
  } else {
    cvspec<-dots$cv %||% spcv_blocks(k=5L,reps=max(1L,ceiling(n/5)));folds<-.gs_spatial_folds(object@data,cvspec,seed);if(length(folds)<n)folds<-rep(folds,length.out=n)
    for(b in seq_len(n)){f<-folds[[b]];tryCatch({fitb<-gs_fit(.gs_boot_spec(object,object@data[f$train,],NULL));pred[,b]<-.gs_prediction_vector(fitb,newdata)},error=function(e){fail<<-c(fail,paste0("replicate ",b,": ",conditionMessage(e)))})}
  }
  good<-colSums(is.finite(pred))>0;if(sum(good)<max(2L,ceiling(.8*n))) .gs_abort(paste0("Too many bootstrap refits failed (",sum(!good),"/",n,"). Inspect model stability before using interval summaries."),"agrigeostat_error_numerical");pred<-pred[,good,drop=FALSE]
  GeoStatBootstrap(predictions=pred,scheme=scheme,n=as.integer(ncol(pred)),level=as.numeric(level),seed=if(is.null(seed))numeric() else as.numeric(seed),metadata=list(requested_n=n,failures=fail,support=newdata,method=object@method,engine=object@engine,interpretation=if(scheme=="variogram")"covariance-refit uncertainty with observed response held fixed" else if(scheme=="parametric")"full parametric response-and-covariance refit distribution" else "delete-block refit distribution; not an iid bootstrap"))
}
