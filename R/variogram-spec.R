.gs_vgm_models <- c("Sph","Exp","Gau","Mat","Ste","Cir","Pen","Hol","Bes","Exc","Nug","Lin","Pow")
#' Declare a variogram model specification
#' @export
vgm_spec <- function(models="Sph",nugget=NULL,psill=NULL,range=NULL,kappa=NULL,anisotropy=NULL,fit=TRUE) {
 models<-as.character(models); bad<-setdiff(models,.gs_vgm_models);if(length(bad)) .gs_abort(paste0("Unsupported variogram model(s): ",paste(bad,collapse=", "),"."),"agrigeostat_error_variogram")
 if(!is.null(anisotropy)&&!.gs_is_s7(anisotropy,AnisotropySpec)&&!.gs_is_s7(anisotropy,Anisotropy3DSpec)) .gs_abort("`anisotropy` must be created by aniso() or aniso_3d().","agrigeostat_error_variogram")
 VariogramSpec(models=models,nugget=if(is.null(nugget))numeric() else as.numeric(nugget),psill=if(is.null(psill))numeric() else as.numeric(psill),range=if(is.null(range))numeric() else as.numeric(range),kappa=if(is.null(kappa))numeric() else as.numeric(kappa),anisotropy=anisotropy,fit=isTRUE(fit))
}
