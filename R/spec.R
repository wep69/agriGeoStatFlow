#' Create a geostatistical specification
#' @export
gs_spec <- function(data,response,covariates=NULL,geometry=geom_2d(),variogram=NULL,neighborhood=NULL,transform=NULL,engine="gstat",...) {
 data<-.gs_point_sf(data,"gs_spec()");q<-rlang::enquo(response);resp<-.gs_col_name(data,q);if(!resp%in%names(data)||!is.numeric(data[[resp]])) .gs_abort("`response` must name a numeric column.","agrigeostat_error_spec")
 if(!.gs_is_s7(geometry,GeometrySpec)) .gs_abort("`geometry` must be created by geom_2d(), geom_3d(), or depth_function().","agrigeostat_error_spec");if(geometry@dimension==3L&&geometry@mode=="3d")data<-.gs_prepare_3d(data,geometry,"gs_spec()") else gs_crs_check(data,require_projected=TRUE,action="error")
 if(!is.null(variogram)&&!.gs_is_s7(variogram,VariogramSpec)&&!.gs_is_s7(variogram,GeoStatVariogramFit)) .gs_abort("`variogram` must be NULL, vgm_spec(), or a fitted variogram.","agrigeostat_error_spec")
 if(is.null(neighborhood)) neighborhood<-nb();if(!.gs_is_s7(neighborhood,NeighborhoodSpec)) .gs_abort("`neighborhood` must be created by nb().","agrigeostat_error_spec")
 if(!is.null(transform)){if(!.gs_is_s7(transform,TransformSpec)) .gs_abort("`transform` must be NULL or a TransformSpec.","agrigeostat_error_spec");.gs_abort("In 0.4.0 apply transformations explicitly with gs_transform() before gs_spec(); model-integrated back-transformation is not yet enabled.","agrigeostat_error_transform")}
 if(engine!="gstat") .gs_abort("The common classical geostatistical fit API currently supports engine = 'gstat'.","agrigeostat_error_engine")
 covariates<-if(is.null(covariates))character() else as.character(covariates);miss<-setdiff(covariates,names(data));if(length(miss)) .gs_abort(paste0("Unknown covariate(s): ",paste(miss,collapse=", "),"."),"agrigeostat_error_spec")
 dots<-list(...);if(is.null(dots$method))dots$method<-"ok";allowed<-c("ok","sk","uk","block","idw");if(!dots$method%in%allowed) .gs_abort("Unsupported method for the common classical geostatistical fit API.","agrigeostat_error_spec")
 if(dots$method=="sk"&&(is.null(dots$mean)||length(dots$mean)!=1L||!is.finite(dots$mean))) .gs_abort("Simple kriging requires finite known `mean`.","agrigeostat_error_spec")
 if(dots$method=="uk"&&!length(covariates)) .gs_abort("Universal kriging requires `covariates`.","agrigeostat_error_spec")
 if(dots$method=="block"){b<-as.numeric(dots$block%||%numeric());if(!length(b)%in%c(1L,2L)||any(!is.finite(b)|b<=0)) .gs_abort("Block kriging requires positive `block` dimension(s).","agrigeostat_error_spec");if(length(b)==1L)b<-rep(b,2L);dots$block<-b}
 GeoStatSpec(data=data,response=resp,covariates=covariates,geometry=geometry,variogram=variogram,neighborhood=neighborhood,transform=transform,engine=engine,options=dots)
}
