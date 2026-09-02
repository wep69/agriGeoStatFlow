# Reproducibility bundle utilities.
.gs_bundle_prediction <- function(object) {
  if (.gs_is_s7(object, GeoStatSurface)) return(object@data)
  if (.gs_is_s7(object, GeoStatCV)) return(object@predictions)
  if (exists("GeoStatSimulation",inherits=TRUE)&&tryCatch(.gs_is_s7(object,GeoStatSimulation),error=function(e)FALSE)) return(object@data)
  if (exists("GeoStatBootstrap",inherits=TRUE)&&tryCatch(.gs_is_s7(object,GeoStatBootstrap),error=function(e)FALSE)) return(object@predictions)
  if (exists("GeoStatUncertainty",inherits=TRUE)&&tryCatch(.gs_is_s7(object,GeoStatUncertainty),error=function(e)FALSE)) return(object@data)
  NULL
}
.gs_bundle_data <- function(object) {
  x<-tryCatch(S7::prop(object,"data"),error=function(e)NULL);if(is.null(x))x<-tryCatch(S7::prop(object,"sites"),error=function(e)NULL);x
}
.gs_file_sha256 <- function(path) digest::digest(file=path,algo="sha256",serialize=FALSE)
#' Create a cryptographically checksummed reproducibility bundle
#' @param object agriGeoStatFlow object.
#' @param path Destination directory. It must not already contain a completed bundle.
#' @param include_data Explicitly include the object's raw/normalized data representation.
#' @param include_predictions Include stored predictions or uncertainty products when available.
#' @param include_session Include session information.
#' @param checksum Checksum algorithm; 1.0.0 supports `sha256` only.
#' @return Normalized bundle directory path invisibly.
#' @export
gs_reproducibility_bundle <- function(object, path, include_data = FALSE, include_predictions = TRUE, include_session = TRUE, checksum = "sha256") {
  if(!identical(checksum,"sha256")).gs_abort("Version 1.0.0 reproducibility bundles support checksum = 'sha256' only.","agrigeostat_error_bundle")
  if(length(path)!=1L||!nzchar(path)).gs_abort("`path` must be a non-empty directory path.","agrigeostat_error_bundle")
  parent<-dirname(path);if(!dir.exists(parent)).gs_abort("The parent directory for the reproducibility bundle does not exist.","agrigeostat_error_bundle")
  if(dir.exists(path)&&length(list.files(path,all.files=TRUE,no..=TRUE))) .gs_abort("Bundle destination already exists and is not empty.","agrigeostat_error_bundle")
  tmp<-tempfile(pattern=paste0(".",basename(path),"-tmp-"),tmpdir=parent)
  if(dir.exists(tmp))unlink(tmp,recursive=TRUE,force=TRUE);dir.create(tmp,recursive=FALSE)
  ok<-FALSE;on.exit(if(!ok&&dir.exists(tmp))unlink(tmp,recursive=TRUE,force=TRUE),add=TRUE)
  prov<-gs_provenance(object,"list");writeLines(jsonlite::toJSON(prov,auto_unbox=TRUE,null="null",digits=NA,POSIXt="ISO8601",pretty=TRUE,force=TRUE),file.path(tmp,"provenance.json"),useBytes=TRUE)
  if(isTRUE(include_predictions)){z<-.gs_bundle_prediction(object);if(!is.null(z))saveRDS(z,file.path(tmp,"predictions.rds"),version=3)}
  if(isTRUE(include_data)){d<-.gs_bundle_data(object);if(is.null(d)).gs_abort("`include_data = TRUE` was requested but this object exposes no raw/normalized data component.","agrigeostat_error_bundle");saveRDS(d,file.path(tmp,"data.rds"),version=3)}
  if(isTRUE(include_session)){si<-if(requireNamespace("sessioninfo",quietly=TRUE))capture.output(sessioninfo::session_info()) else capture.output(utils::sessionInfo());writeLines(si,file.path(tmp,"session-info.txt"),useBytes=TRUE)}
  files<-sort(list.files(tmp,full.names=TRUE,recursive=TRUE));rel<-substring(files,nchar(tmp)+2L);sha<-vapply(files,.gs_file_sha256,character(1));manifest<-list(bundle_format="agriGeoStatFlow-reproducibility-1",package_version=.gs_package_version(),object_class=class(object)[1],include_data=isTRUE(include_data),include_predictions=isTRUE(include_predictions),include_session=isTRUE(include_session),checksum="sha256",provenance_sha256=prov$sha256,files=unname(Map(function(n,h)list(path=n,sha256=h),rel,sha)))
  writeLines(jsonlite::toJSON(manifest,auto_unbox=TRUE,null="null",pretty=TRUE,force=TRUE),file.path(tmp,"MANIFEST.json"),useBytes=TRUE)
  # Write checksums after manifest; exclude the checksum file itself from its own list.
  files2<-sort(list.files(tmp,full.names=TRUE,recursive=TRUE));rel2<-substring(files2,nchar(tmp)+2L);sha2<-vapply(files2,.gs_file_sha256,character(1));writeLines(paste(sha2,rel2),file.path(tmp,"SHA256SUMS.txt"),useBytes=TRUE)
  if(dir.exists(path))unlink(path,recursive=TRUE,force=TRUE);if(!file.rename(tmp,path)){dir.create(path);okcp<-file.copy(list.files(tmp,full.names=TRUE,all.files=TRUE,no..=TRUE),path,recursive=TRUE);if(!all(okcp)).gs_abort("Failed to atomically finalize the reproducibility bundle.","agrigeostat_error_bundle");unlink(tmp,recursive=TRUE,force=TRUE)}
  ok<-TRUE;invisible(normalizePath(path,mustWork=TRUE))
}
