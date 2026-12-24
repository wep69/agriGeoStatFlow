
#' Create a geostatistical specification
#'
#' Additional method arguments are passed through `...`: `method`
#' ("ok", "sk", "uk", "block", "idw"), `mean` (simple kriging), `block`
#' (block dimensions), `idp` (IDW power), `meas_error` (a
#' `MeasurementErrorSpec` from [meas_error()]; honoured by filtered
#' prediction), and `decluster` (a `DeclusterSpec` from [decluster()];
#' its cell weights are used in empirical-variogram estimation),
#' `variogram_estimator` (`"matheron"`, robust
#' `"cressie_hawkins"`/`"median"`) and `variogram_envelope`
#' (declared envelope list passed to [gs_fit_variogram()]; not
#' recomputed inside CV folds).
#' Unknown `...` arguments are an error, never silently ignored.
#' Covariates are used only by universal kriging; supplying them with
#' another method is an error rather than a silent no-op.
#' @export
gs_spec <- function(data,response,covariates=NULL,geometry=geom_2d(),variogram=NULL,neighborhood=NULL,transform=NULL,engine="gstat",...) {
 data<-.gs_point_sf(data,"gs_spec()");q<-rlang::enquo(response);resp<-.gs_col_name(data,q);if(!resp%in%names(data)||!is.numeric(data[[resp]])) .gs_abort("`response` must name a numeric column.","agrigeostat_error_spec")
 if(!.gs_is_s7(geometry,GeometrySpec)) .gs_abort("`geometry` must be created by geom_2d(), geom_3d(), or depth_function().","agrigeostat_error_spec");if(geometry@dimension==3L&&geometry@mode=="3d")data<-.gs_prepare_3d(data,geometry,"gs_spec()") else gs_crs_check(data,require_projected=TRUE,action="error")
 if(!is.null(variogram)&&!.gs_is_s7(variogram,VariogramSpec)&&!.gs_is_s7(variogram,GeoStatVariogramFit)) .gs_abort("`variogram` must be NULL, vgm_spec(), or a fitted variogram.","agrigeostat_error_spec")
 if(is.null(neighborhood)) neighborhood<-nb();if(!.gs_is_s7(neighborhood,NeighborhoodSpec)) .gs_abort("`neighborhood` must be created by nb().","agrigeostat_error_spec")
 if(!is.null(transform)){if(!.gs_is_s7(transform,TransformSpec)) .gs_abort("`transform` must be NULL or a TransformSpec.","agrigeostat_error_spec");.gs_abort("Apply transformations explicitly with gs_transform() before gs_spec(); model-integrated back-transformation is not enabled.","agrigeostat_error_transform")}
 if(engine!="gstat") .gs_abort("The common classical geostatistical fit API currently supports engine = 'gstat'.","agrigeostat_error_engine")
 covariates<-if(is.null(covariates))character() else as.character(covariates);miss<-setdiff(covariates,names(data));if(length(miss)) .gs_abort(paste0("Unknown covariate(s): ",paste(miss,collapse=", "),"."),"agrigeostat_error_spec")
 dots<-list(...)
 allowed_dots<-c("method","mean","block","idp","meas_error","decluster","auto_anisotropy","variogram_estimator","variogram_envelope")
 unknown<-setdiff(names(dots),allowed_dots)
 if(length(unknown)) .gs_abort(paste0("Unknown gs_spec() argument(s) in `...`: ",paste(unknown,collapse=", "),". Supported: ",paste(allowed_dots,collapse=", "),". Arguments are never accepted and ignored."),"agrigeostat_error_spec")
 if(is.null(dots$method))dots$method<-"ok";allowed<-c("ok","sk","uk","block","idw");if(!dots$method%in%allowed) .gs_abort("Unsupported method for the common classical geostatistical fit API.","agrigeostat_error_spec")
 if(dots$method=="sk"&&(is.null(dots$mean)||length(dots$mean)!=1L||!is.finite(dots$mean))) .gs_abort("Simple kriging requires finite known `mean`.","agrigeostat_error_spec")
 if(dots$method=="uk"&&!length(covariates)) .gs_abort("Universal kriging requires `covariates`.","agrigeostat_error_spec")
 if(dots$method!="uk"&&length(covariates)) .gs_abort("`covariates` are used only by universal kriging (method = 'uk'); with other methods they would be silently ignored, so this is an error. Drop the covariates or use method = 'uk'.","agrigeostat_error_spec")
 if(dots$method=="block"){b<-as.numeric(dots$block%||%numeric());if(!length(b)%in%c(1L,2L)||any(!is.finite(b)|b<=0)) .gs_abort("Block kriging requires positive `block` dimension(s).","agrigeostat_error_spec");if(length(b)==1L)b<-rep(b,2L);dots$block<-b}
 if(!is.null(dots$meas_error)&&!.gs_is_s7(dots$meas_error,MeasurementErrorSpec)) .gs_abort("`meas_error` must be created by meas_error().","agrigeostat_error_spec")
 if(!is.null(dots$meas_error)&&!length(dots$meas_error@variance)&&!length(dots$meas_error@fraction)) .gs_abort("`meas_error` declares neither `variance` nor `fraction`; an empty declaration would be a silent no-op.","agrigeostat_error_spec")
 if(!is.null(dots$meas_error)&&dots$method%in%c("idw","block")) .gs_abort("Measurement-error filtering is implemented for ok/sk/uk point prediction; it is not silently ignored for idw/block.","agrigeostat_error_spec")
 if(!is.null(dots$decluster)&&!.gs_is_s7(dots$decluster,DeclusterSpec)) .gs_abort("`decluster` must be created by decluster().","agrigeostat_error_spec")
 if(!is.null(dots$variogram_estimator)&&!dots$variogram_estimator%in%c("matheron","cressie","cressie_hawkins","median")) .gs_abort("`variogram_estimator` must be 'matheron', 'cressie'/'cressie_hawkins' (robust) or 'median' (robust).","agrigeostat_error_spec")
 if(!is.null(dots$variogram_estimator)&&dots$method=="idw") .gs_abort("IDW has no variogram; `variogram_estimator` would be a silent no-op.","agrigeostat_error_spec")
 if(!is.null(dots$variogram_estimator)&&dots$variogram_estimator!="matheron"&&!is.null(dots$decluster)) .gs_abort("A robust variogram estimator cannot be combined with declustering weights (the weighted estimator is Matheron); declare one, refusing to silently substitute.","agrigeostat_error_spec")
 if(!is.null(dots$variogram_envelope)){.gs_parse_envelope(dots$variogram_envelope);if(dots$method=="idw") .gs_abort("IDW has no variogram; `variogram_envelope` would be a silent no-op.","agrigeostat_error_spec")}
 if(!is.null(dots$decluster)&&dots$method=="idw") .gs_abort("Declustering weights enter empirical-variogram estimation; IDW has no variogram, so `decluster` with method = 'idw' is an error rather than a silent no-op.","agrigeostat_error_spec")
 .gs_check_response_values(data[[resp]],resp,"gs_spec()",
   require_variation=dots$method!="idw",
   min_n=if(dots$method=="idw")1L else 5L)
 .gs_check_covariates(data,covariates,"gs_spec()")
 if(neighborhood@min_n>nrow(data)) .gs_abort(sprintf("Neighborhood `min_n` (%d) exceeds the number of observations (%d).",neighborhood@min_n,nrow(data)),"agrigeostat_error_spec")
 if(geometry@dimension==2L) .gs_warn_duplicates(data,resp,"gs_spec()")
 GeoStatSpec(data=data,response=resp,covariates=covariates,geometry=geometry,variogram=variogram,neighborhood=neighborhood,transform=transform,engine=engine,options=dots)
}
