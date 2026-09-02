.gs_python_packages <- function() c("gstools","pykrige","scikit-gstat","gstatsim","pymc")
.gs_python_modules <- function() c("gstools"="gstools","pykrige"="pykrige","scikit-gstat"="skgstat","gstatsim"="gstatsim","pymc"="pymc")

#' Report optional Python bridge status
#' @param envname Optional virtualenv/conda environment name or path.
#' @export
gs_py_status <- function(envname=NULL){
  pk<-.gs_python_packages();mods<-.gs_python_modules()
  if(!requireNamespace("reticulate",quietly=TRUE))return(tibble::tibble(package=pk,module=unname(mods[pk]),available=FALSE,version=NA_character_,python=NA_character_,environment=envname%||%NA_character_,reticulate=FALSE,initialized=FALSE))
  init<-isTRUE(tryCatch(reticulate::py_available(initialize=FALSE),error=function(e)FALSE));cfg<-tryCatch(reticulate::py_discover_config(),error=function(e)NULL);py<-if(is.null(cfg))NA_character_ else cfg$python%||%NA_character_
  tab<-tryCatch(reticulate::py_list_packages(envname=envname),error=function(e)NULL)
  out<-tibble::tibble(package=pk,module=unname(mods[pk]),available=FALSE,version=NA_character_,python=py,environment=envname%||%NA_character_,reticulate=TRUE,initialized=init)
  if(!is.null(tab)&&nrow(tab)){nm<-tolower(as.character(tab$package));for(i in seq_len(nrow(out))){hit<-which(nm==tolower(out$package[i]));if(length(hit)){out$available[i]<-TRUE;out$version[i]<-as.character(tab$version[hit[1]])}}}
  out
}

#' Create or update an opt-in Python environment
#' @param envname Environment name/path.
#' @param method virtualenv or conda.
#' @param packages Python package requirements; defaults to supported bridge packages.
#' @param recreate Remove and recreate the environment first.
#' @export
gs_py_install <- function(envname="r-agrigeostatflow",method=c("virtualenv","conda"),packages=NULL,recreate=FALSE){
  .gs_require("reticulate","optional Python environment management");method<-match.arg(method);if(length(envname)!=1L||!nzchar(envname)).gs_abort("`envname` must be a non-empty environment name or path.","agrigeostat_error_python")
  packages<-as.character(packages%||%.gs_python_packages());if(!length(packages)||any(!nzchar(packages))).gs_abort("`packages` must contain one or more Python package requirements.","agrigeostat_error_python")
  if(method=="virtualenv"){
    envs<-tryCatch(reticulate::virtualenv_list(),error=function(e)character());exists<-envname%in%envs||dir.exists(envname)
    if(isTRUE(recreate)&&exists){tryCatch(reticulate::virtualenv_remove(envname,confirm=FALSE),error=function(e).gs_abort(paste0("Could not remove virtualenv: ",conditionMessage(e)),"agrigeostat_error_python",parent=e));exists<-FALSE}
    if(!exists)tryCatch(reticulate::virtualenv_create(envname),error=function(e).gs_abort(paste0("Could not create virtualenv: ",conditionMessage(e)),"agrigeostat_error_python",parent=e))
    tryCatch(reticulate::virtualenv_install(envname,packages,ignore_installed=FALSE),error=function(e).gs_abort(paste0("Python package installation failed: ",conditionMessage(e)),"agrigeostat_error_python",parent=e))
  } else {
    envs<-tryCatch(reticulate::conda_list()$name,error=function(e)character());exists<-envname%in%envs
    if(isTRUE(recreate)&&exists){tryCatch(reticulate::conda_remove(envname),error=function(e).gs_abort(paste0("Could not remove conda environment: ",conditionMessage(e)),"agrigeostat_error_python",parent=e));exists<-FALSE}
    if(!exists)tryCatch(reticulate::conda_create(envname),error=function(e).gs_abort(paste0("Could not create conda environment: ",conditionMessage(e)),"agrigeostat_error_python",parent=e))
    tryCatch(reticulate::conda_install(envname,packages,pip=TRUE),error=function(e).gs_abort(paste0("Python package installation failed: ",conditionMessage(e)),"agrigeostat_error_python",parent=e))
  }
  invisible(list(environment=envname,method=method,packages=packages,status=gs_py_status(envname)))
}

.gs_py_use_env <- function(envname=NULL){
  .gs_require("reticulate","Python bridge");if(is.null(envname))return(invisible(TRUE))
  if(dir.exists(envname)||envname%in%tryCatch(reticulate::virtualenv_list(),error=function(e)character()))reticulate::use_virtualenv(envname,required=TRUE) else reticulate::use_condaenv(envname,required=TRUE);invisible(TRUE)
}
.gs_py_import <- function(module,envname=NULL){.gs_py_use_env(envname);tryCatch(reticulate::import(module,delay_load=FALSE),error=function(e).gs_abort(paste0("Python module '",module,"' is unavailable in the selected environment: ",conditionMessage(e)),"agrigeostat_error_python",parent=e))}
.gs_py_roundtrip <- function(data,response,envname=NULL){data<-.gs_point_sf(data,"Python round-trip");q<-rlang::enquo(response);r<-.gs_col_name(data,q);np<-.gs_py_import("numpy",envname);M<-cbind(.gs_coords(data),value=as.numeric(data[[r]]));py<-np$array(M);back<-reticulate::py_to_r(py);list(input=M,output=as.matrix(back),max_abs_error=max(abs(M-as.matrix(back))),python=tryCatch(reticulate::py_config()$python,error=function(e)NA_character_))}
.gs_py_pykrige_ok <- function(data,response,newdata,envname=NULL,variogram_model="spherical"){
  data<-.gs_point_sf(data,"PyKrige bridge");newdata<-.gs_point_sf(newdata,"PyKrige bridge");q<-rlang::enquo(response);r<-.gs_col_name(data,q);pk<-.gs_py_import("pykrige.ok",envname);cc<-.gs_coords(data);nn<-.gs_coords(newdata);ok<-pk$OrdinaryKriging(cc[,1],cc[,2],as.numeric(data[[r]]),variogram_model=variogram_model,verbose=FALSE,enable_plotting=FALSE);res<-ok$execute("points",nn[,1],nn[,2]);list(prediction=as.numeric(reticulate::py_to_r(res[[1]])),variance=as.numeric(reticulate::py_to_r(res[[2]])))
}
