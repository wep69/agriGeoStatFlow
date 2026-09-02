.gs_support_n <- function(x){if(inherits(x,"sf"))return(nrow(x));if(inherits(x,"stars"))return(length(x[[1]]));.gs_abort("Simulation support must be sf or stars.","agrigeostat_error_simulation")}
.gs_memory_gate <- function(n_support, n_rep, multiplier=1, limit_mb=512){bytes<-as.numeric(n_support)*as.numeric(n_rep)*8*multiplier;if(!is.finite(bytes)||bytes>limit_mb*1024^2).gs_abort(paste0("Requested stochastic product requires approximately ",round(bytes/1024^2,1)," MiB before object overhead, above the 0.6.0 gate of ",limit_mb," MiB. Reduce support/nsim or process explicit chunks."),"agrigeostat_error_memory");invisible(bytes)}
.gs_sim_matrix <- function(object){
  if(.gs_is_s7(object,GeoStatSimulation)){d<-object@data;if(is.matrix(d))return(d);if(inherits(d,"sf"))d<-sf::st_drop_geometry(d);if(inherits(d,"stars")){nms<-names(d);ix<-grep("^(sim|var1.sim)",nms);if(!length(ix))ix<-seq_along(nms);return(do.call(cbind,lapply(d[ix],as.numeric)))};if(is.data.frame(d)){ix<-grep("^(sim|var1.sim)",names(d));if(!length(ix))ix<-which(vapply(d,is.numeric,logical(1)));return(as.matrix(d[,ix,drop=FALSE]))}}
  if(.gs_is_s7(object,GeoStatBootstrap))return(as.matrix(object@predictions));.gs_abort("No simulation/bootstrap matrix can be extracted from this object.","agrigeostat_error_uncertainty")
}
.gs_covariance_matrix <- function(object, support) {
  if(!.gs_is_s7(object,GeoStatFit)||!object@method%in%c("ok","sk")) .gs_abort("Unconditional Gaussian simulation in 0.6.0 is restricted to fitted OK/SK models.","agrigeostat_error_simulation")
  if(object@spec@geometry@dimension!=2L) .gs_abort("The dense unconditional simulator in 0.6.0 is restricted to 2D supports.","agrigeostat_error_simulation")
  if(!is.null(object@variogram_fit@spec@anisotropy)) .gs_abort("Unconditional simulation with anisotropic covariance is outside the 0.6.0 dense-simulator gate.","agrigeostat_error_simulation")
  pts<-if(inherits(support,"sf"))support else sf::st_as_sf(support,as_points=TRUE,na.rm=FALSE);xy<-sf::st_coordinates(pts)[,1:2,drop=FALSE];n<-nrow(xy);.gs_memory_gate(n,n,multiplier=1,limit_mb=512)
  dd<-as.matrix(stats::dist(xy)); u<-sort(unique(as.numeric(dd))); vl<-gstat::variogramLine(object@variogram_fit@backend_fit,dist_vector=u,covariance=TRUE); cv<-stats::approx(vl$dist,vl$gamma,xout=as.numeric(dd),rule=2,ties="ordered")$y;S<-matrix(cv,n,n);diag(S)<-max(diag(S),na.rm=TRUE);S<-(S+t(S))/2
  ev<-eigen(S,symmetric=TRUE,only.values=TRUE)$values;if(min(ev) < (-1e-7 * max(1,max(ev)))) .gs_abort("Fitted covariance matrix is materially non-positive-semidefinite on the requested support.","agrigeostat_error_numerical");if(min(ev)<0)S<-S+diag(abs(min(ev))+1e-10,n)
  S
}
.gs_unconditional_values <- function(object, support, nsim, seed=NULL) {
  if(!is.null(seed))set.seed(seed);S<-.gs_covariance_matrix(object,support);n<-nrow(S);mu<-if(object@method=="sk")as.numeric(object@spec@options$mean) else mean(object@data[[object@response]],na.rm=TRUE);R<-tryCatch(chol(S),error=function(e)chol(S+diag(1e-8,n)));Z<-matrix(stats::rnorm(n*nsim),nrow=n,ncol=nsim);sweep(t(R)%*%Z,1,mu,"+")
}
#' Generate conditional or unconditional Gaussian simulations
#' @export
gs_simulate <- function(object, newdata, nsim = 100L, conditional = TRUE, engine = NULL, seed = NULL, ...) {
  if(!.gs_is_s7(object,GeoStatFit)) .gs_abort("`object` must be GeoStatFit.","agrigeostat_error_simulation")
  nsim<-as.integer(nsim);if(length(nsim)!=1L||is.na(nsim)||nsim<1L).gs_abort("`nsim` must be a positive integer.","agrigeostat_error_simulation")
  if(!inherits(newdata,c("sf","stars"))) .gs_abort("`newdata` must be sf or stars.","agrigeostat_error_simulation")
  if(!is.na(sf::st_crs(object@data)) && !is.na(sf::st_crs(newdata)) && sf::st_crs(object@data) != sf::st_crs(newdata)) .gs_abort("Training and simulation-support CRS differ.","agrigeostat_error_simulation")
  if(!is.null(engine)&&engine!=object@engine) .gs_abort("Explicit simulation engine disagrees with the fitted engine.","agrigeostat_error_engine")
  nsp<-.gs_support_n(newdata);.gs_memory_gate(nsp,nsim,multiplier=1,limit_mb=512);if(!is.null(seed))set.seed(seed)
  if(isTRUE(conditional)) {
    if(object@engine!="gstat"||!object@method%in%c("ok","sk","uk")) .gs_abort("Conditional simulation in 0.6.0 supports gstat OK/SK/UK fits only.","agrigeostat_error_simulation")
    raw<-tryCatch(stats::predict(object@engine_fit,newdata=newdata,nsim=nsim,debug.level=0,...),error=function(e).gs_abort(paste0("gstat conditional simulation failed: ",conditionMessage(e)),"agrigeostat_error_simulation",parent=e));source<-"conditional_simulation"
  } else {raw<-.gs_unconditional_values(object,newdata,nsim,seed);source<-"unconditional_simulation"}
  prov<-list(package_version=.gs_package_version(),engine=object@engine,engine_version=if(object@engine=="gstat")as.character(utils::packageVersion("gstat")) else NA_character_,method=object@method,uncertainty_source=source,timestamp=as.character(Sys.time()))
  GeoStatSimulation(data=raw,nsim=nsim,conditional=isTRUE(conditional),engine=object@engine,seed=if(is.null(seed))numeric() else as.numeric(seed),support=if(inherits(newdata,"stars"))"grid" else "points",provenance=prov)
}
