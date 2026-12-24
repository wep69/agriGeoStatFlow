#' Declare a spatiotemporal covariance specification
#' @export
st_cov <- function(model = c("separable","product_sum","metric","sum_metric","simple_sum_metric"), space = NULL, time = NULL, joint = NULL, sill = NULL, nugget = NULL, st_ani = NULL, k = NULL) {
  model<-match.arg(model)
  okv<-function(x)is.null(x)||.gs_is_s7(x,VariogramSpec)||inherits(x,"variogramModel")
  if(!okv(space)||!okv(time)||!okv(joint)) .gs_abort("`space`, `time`, and `joint` must be VariogramSpec/gstat variogram models as required.","agrigeostat_error_st")
  req<-switch(model,separable=c("space","time","sill"),product_sum=c("space","time","k"),metric=c("joint","st_ani"),sum_metric=c("space","time","joint","st_ani"),simple_sum_metric=c("space","time","joint","nugget","st_ani"))
  vals<-list(space=space,time=time,joint=joint,sill=sill,k=k,nugget=nugget,st_ani=st_ani); miss<-req[vapply(req,function(nm)is.null(vals[[nm]])||!length(vals[[nm]]),logical(1))]
  if(length(miss)) .gs_abort(paste0("ST covariance `",model,"` requires: ",paste(req,collapse=", "),". Missing: ",paste(miss,collapse=", "),"."),"agrigeostat_error_st")
  STCovSpec(model=model,space=space,time=time,joint=joint,sill=if(is.null(sill))numeric() else as.numeric(sill),nugget=if(is.null(nugget))numeric() else as.numeric(nugget),st_ani=if(is.null(st_ani))numeric() else as.numeric(st_ani),k=if(is.null(k))numeric() else as.numeric(k))
}

.gs_st_vgm_component <- function(x, psill=1, range=1) {
  if(is.null(x)) return(NULL); if(inherits(x,"variogramModel")) return(x)
  if(!.gs_is_s7(x,VariogramSpec)) .gs_abort("Invalid ST variogram component.","agrigeostat_error_st")
  if(length(x@models)>1L) .gs_abort("Nested (multi-structure) variogram specs are not implemented for spatiotemporal covariance components; supply a single structure family. Refusing to silently use only the first component.","agrigeostat_error_st")
  if(!is.null(x@anisotropy)) .gs_abort("Anisotropy declared in an ST variogram component is not honoured by the ST backend; refusing to silently ignore it.","agrigeostat_error_st")
  nug<-if(length(x@nugget))x@nugget[1] else 0; p<-if(length(x@psill))x@psill[1] else psill; r<-if(length(x@range))x@range[1] else range
  gstat::vgm(psill=p,model=x@models[1],range=r,nugget=nug,kappa=if(length(x@kappa))x@kappa[1] else .5)
}

.gs_st_backend_model <- function(cov, empirical, temporal_unit) {
  if(!.gs_is_s7(cov,STCovSpec)) .gs_abort("`covariance` must be created by st_cov().","agrigeostat_error_st")
  e<-empirical@backend_data; gam<-e$gamma[is.finite(e$gamma)]; sill0<-if(length(gam))max(gam) else 1
  sd<-e$spacelag[is.finite(e$spacelag)&e$spacelag>0]; td<-as.numeric(e$timelag[is.finite(e$timelag)&e$timelag>0]); sr<-if(length(sd))stats::median(sd) else 1; tr<-if(length(td))stats::median(td) else 1
  spv<-.gs_st_vgm_component(cov@space,psill=max(sill0/2,.Machine$double.eps),range=sr); tv<-.gs_st_vgm_component(cov@time,psill=max(sill0/2,.Machine$double.eps),range=tr); jv<-.gs_st_vgm_component(cov@joint,psill=max(sill0/2,.Machine$double.eps),range=sqrt(sr^2+(as.numeric(cov@st_ani%||%1)*tr)^2))
  m<-cov@model
  if(m=="separable") return(gstat::vgmST("separable",space=spv,time=tv,sill=cov@sill[1],temporalUnit=temporal_unit))
  if(m=="product_sum") return(gstat::vgmST("productSum",space=spv,time=tv,k=cov@k[1],temporalUnit=temporal_unit))
  if(m=="metric") return(gstat::vgmST("metric",joint=jv,stAni=cov@st_ani[1],temporalUnit=temporal_unit))
  if(m=="sum_metric") return(gstat::vgmST("sumMetric",space=spv,time=tv,joint=jv,stAni=cov@st_ani[1],temporalUnit=temporal_unit))
  gstat::vgmST("simpleSumMetric",space=spv,time=tv,joint=jv,nugget=cov@nugget[1],stAni=cov@st_ani[1],temporalUnit=temporal_unit)
}

