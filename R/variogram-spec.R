
.gs_vgm_models <- c("Sph","Exp","Gau","Mat","Ste","Cir","Pen","Hol","Bes","Exc","Nug","Lin","Pow")
#' Declare a variogram model specification
#'
#' Several `models` declare a nested (additive) variogram structure; all
#' components are fitted as declared (chained into one composite
#' `variogramModel`), none is dropped. The nugget is declared with the
#' `nugget` argument, never as a `'Nug'` component. When no `range` is
#' declared for a nested structure, component starting ranges are spread
#' geometrically so the components are identifiable; declared ranges are
#' used exactly as declared (and held fixed when `fit = FALSE`). `nugget`, `psill`, `range` and
#' `kappa` may be scalars (recycled) or match the number of models; they
#' are starting values when `fit = TRUE` and fixed values when
#' `fit = FALSE`. For Matern/Stein models, a supplied `kappa` is held
#' fixed at the declared value; when `kappa` is not supplied it is
#' estimated. Anisotropy is never estimated from this spec: it is the
#' declared `aniso()` value (see [aniso()] for the rotation convention),
#' and that fact is recorded in the fitted object's diagnostics.
#' @export
vgm_spec <- function(models="Sph",nugget=NULL,psill=NULL,range=NULL,kappa=NULL,anisotropy=NULL,fit=TRUE) {
 models<-as.character(models)
 if(!length(models)||anyNA(models)) .gs_abort("`models` must name at least one variogram model.","agrigeostat_error_variogram")
 bad<-setdiff(models,.gs_vgm_models);if(length(bad)) .gs_abort(paste0("Unsupported variogram model(s): ",paste(bad,collapse=", "),"."),"agrigeostat_error_variogram")
 if(any(models=="Nug")) .gs_abort("`models = 'Nug'` is not a structure component: declare the nugget with the `nugget` argument (e.g. vgm_spec('Exp', nugget = 0.1)). Refusing rather than passing a zero-range component to the backend.","agrigeostat_error_variogram")
 chk<-function(v,nm,positive=FALSE){
   if(is.null(v)) return(numeric())
   v<-as.numeric(v)
   if(!length(v)%in%c(1L,length(models))) .gs_abort(sprintf("`%s` must be a scalar or match the number of models (%d).",nm,length(models)),"agrigeostat_error_variogram")
   if(any(!is.finite(v))||any(v<0)||(positive&&any(v<=0)))
     .gs_abort(sprintf("`%s` must be %s finite value(s).",nm,if(positive)"positive" else "non-negative"),"agrigeostat_error_variogram")
   v
 }
 nugget<-chk(nugget,"nugget"); psill<-chk(psill,"psill")
 range<-chk(range,"range",positive=TRUE); kappa<-chk(kappa,"kappa",positive=TRUE)
 if(length(kappa)&&!any(models%in%c("Mat","Ste")))
   .gs_abort("`kappa` applies only to Matern/Stein ('Mat'/'Ste') models; supplying it for other families is an error rather than a silent no-op.","agrigeostat_error_variogram")
 if(!is.null(anisotropy)&&!.gs_is_s7(anisotropy,AnisotropySpec)&&!.gs_is_s7(anisotropy,Anisotropy3DSpec)) .gs_abort("`anisotropy` must be created by aniso() or aniso_3d().","agrigeostat_error_variogram")
 if(length(fit)!=1L||is.na(fit)) .gs_abort("`fit` must be TRUE or FALSE.","agrigeostat_error_variogram")
 VariogramSpec(models=models,nugget=nugget,psill=psill,range=range,kappa=kappa,anisotropy=anisotropy,fit=isTRUE(fit))
}
