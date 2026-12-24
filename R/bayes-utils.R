 .gs_bayes_family_name <- function(family){
  if(is.character(family)&&length(family)==1L)return(tolower(family))
  if(is.list(family)&&!is.null(family$family))return(tolower(family$family))
  .gs_abort("Unsupported family specification.","agrigeostat_error_bayes")
}
.gs_bayes_frame <- function(data,response=NULL,covariates=character()){
  need<-c(if(!is.null(response)&&length(response))response else character(),covariates)
  miss<-setdiff(need,names(data))
  if(length(miss)).gs_abort(paste0("Unknown model columns: ",paste(miss,collapse=", ")),"agrigeostat_error_bayes")
  if(length(need)) df<-sf::st_drop_geometry(data)[,need,drop=FALSE] else df<-sf::st_drop_geometry(data)[,0,drop=FALSE]
  xy<-.gs_coords(data);df$.gs_x<-xy[,1];df$.gs_y<-xy[,2];df
}
.gs_bayes_formula <- function(response,covariates=character(),gp=FALSE,k=NULL,gp_cov="matern52"){
  rhs<-if(length(covariates))paste(covariates,collapse=" + ") else "1"
  if(gp){term<-if(is.null(k))sprintf('gp(.gs_x, .gs_y, cov = "%s", scale = FALSE)',gp_cov) else sprintf('gp(.gs_x, .gs_y, k = %d, cov = "%s", scale = FALSE)',as.integer(k),gp_cov);rhs<-paste(rhs,term,sep=" + ")}
  stats::as.formula(paste(response,"~",rhs))
}
.gs_bayes_engine_package <- function(engine) switch(engine,
  "inla-spde"="INLA", "brms"="brms", "spbayes"="spBayes",
  "sptimer"="spTimer", "sdmTMB"="sdmTMB", engine)
.gs_bayes_prov <- function(engine,priors,mesh=NULL,extra=list()){
  pkg<-.gs_bayes_engine_package(engine)
  c(list(package_version=.gs_package_version(),engine=engine,engine_package=pkg,
         engine_version=tryCatch(as.character(utils::packageVersion(pkg)),error=function(e)NA_character_),
         priors=priors,mesh=mesh,timestamp=as.character(Sys.time())),extra)
}
.gs_inla_family <- function(family){f<-.gs_bayes_family_name(family);if(f%in%c("gaussian","binomial","poisson"))f else .gs_abort("INLA-SPDE 0.7.0 supports gaussian, binomial, or poisson families.","agrigeostat_error_bayes")}
.gs_make_inla_mesh <- function(data,mesh){
  .gs_require("INLA","INLA-SPDE Bayesian geostatistics")
  if(is.null(mesh))mesh<-mesh_auto(data)
  if(!.gs_is_s7(mesh,MeshSpec)).gs_abort("`mesh` must be created by mesh_auto().","agrigeostat_error_mesh")
  INLA::inla.mesh.2d(loc=.gs_coords(data),max.edge=mesh@max_edge,cutoff=mesh@cutoff,offset=mesh@offset)
}
.gs_inla_spde <- function(mesh_obj,p){
  rr<-p$range
  if(is.null(rr)||!length(p$sigma)).gs_abort("INLA-SPDE requires range and sigma prior intent. Use prior_spec(reference=TRUE) or supply them explicitly.","agrigeostat_error_prior")
  INLA::inla.spde2.pcmatern(mesh_obj,prior.range=c(rr$value,rr$prob),prior.sigma=c(p$sigma,p$sigma_prob%||%0.05))
}
.gs_inla_fixed_matrix <- function(data,covariates,template=NULL){
  form<-if(length(covariates))stats::reformulate(covariates) else ~1
  X<-stats::model.matrix(form,data)
  if(is.null(template)){
    safe<-paste0("b",seq_len(ncol(X))-1L)
    colnames(X)<-safe
    return(list(X=X,template=list(terms=stats::terms(form),contrasts=attr(X,"contrasts"),xlevels=.getXlevels(stats::terms(form),stats::model.frame(form,data)),names=safe,ncol=ncol(X))))
  }
  mf<-stats::model.frame(template$terms,data,xlev=template$xlevels,na.action=stats::na.pass)
  X<-stats::model.matrix(template$terms,mf,contrasts.arg=template$contrasts)
  if(ncol(X)!=template$ncol).gs_abort("Prediction covariates do not reproduce the fitted INLA design matrix.","agrigeostat_error_bayes")
  colnames(X)<-template$names
  list(X=X,template=template)
}
.gs_fit_inla <- function(data,response,covariates,family,prior_resolved,mesh_spec,newdata=NULL){
  mesh_obj<-.gs_make_inla_mesh(data,mesh_spec);spde<-.gs_inla_spde(mesh_obj,prior_resolved);idx<-INLA::inla.spde.make.index("spatial",spde$n.spde)
  df<-.gs_bayes_frame(data,response,covariates)
  fx<-.gs_inla_fixed_matrix(df,covariates);X<-fx$X
  Aobs<-INLA::inla.spde.make.A(mesh_obj,loc=.gs_coords(data)); y<-data[[response]]
  fixed_obs<-as.data.frame(X); names(fixed_obs)<-colnames(X)
  stack_obs<-INLA::inla.stack(data=list(y=y),A=list(Aobs,1),effects=list(list(spatial=idx$spatial),fixed_obs),tag="obs")
  stacks<-list(stack_obs);pred_index<-integer()
  if(!is.null(newdata)){
    newdata<-.gs_point_sf(newdata,"INLA posterior prediction")
    dnew<-.gs_bayes_frame(newdata,NULL,covariates)
    Xn<-.gs_inla_fixed_matrix(dnew,covariates,fx$template)$X
    fixed_new<-as.data.frame(Xn);names(fixed_new)<-colnames(Xn)
    Ap<-INLA::inla.spde.make.A(mesh_obj,loc=.gs_coords(newdata))
    stack_p<-INLA::inla.stack(data=list(y=rep(NA_real_,nrow(newdata))),A=list(Ap,1),effects=list(list(spatial=idx$spatial),fixed_new),tag="pred")
    stacks<-c(stacks,list(stack_p))
  }
  stk<-do.call(INLA::inla.stack,stacks)
  rhs<-paste(c(colnames(X),"f(spatial, model=spde)"),collapse=" + ")
  form<-stats::as.formula(paste("y ~ -1 +",rhs))
  fam<-.gs_inla_family(family)
  cf<-NULL
  if(fam=="gaussian"&&length(prior_resolved$nugget)){
    # PC prior: P(observation SD > nugget scale) = 0.05.
    cf<-list(hyper=list(prec=list(prior="pc.prec",param=c(prior_resolved$nugget,0.05))))
  }
  cfix<-if(length(prior_resolved$fixed))list(mean=0,prec=1/(prior_resolved$fixed^2)) else NULL
  args<-list(formula=form,data=INLA::inla.stack.data(stk),family=fam,
             control.predictor=list(A=INLA::inla.stack.A(stk),compute=TRUE),
             control.compute=list(dic=TRUE,waic=TRUE,cpo=TRUE,config=TRUE,return.marginals.predictor=TRUE),verbose=FALSE)
  if(!is.null(cf))args$control.family<-cf
  if(!is.null(cfix))args$control.fixed<-cfix
  if(fam=="binomial")args$Ntrials<-rep(1L,nrow(data)+if(is.null(newdata))0L else nrow(newdata))
  fit<-do.call(INLA::inla,args)
  if(!is.null(newdata))pred_index<-INLA::inla.stack.index(stk,"pred")$data
  list(fit=fit,mesh=mesh_obj,spde=spde,stack=stk,pred_index=pred_index,fixed_template=fx$template)
}

