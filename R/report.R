#' Write an auditable geostatistical report skeleton
#' @param object agriGeoStatFlow object.
#' @param file Destination `.md` or `.qmd` file.
#' @param title Report title.
#' @param format Source format: `md` or `qmd`.
#' @param include_provenance Include provenance metadata and SHA-256 fingerprint.
#' @param ... Reserved for future report extensions.
#' @return Normalized output path invisibly.
#' @export
gs_report <- function(object, file, title = "agriGeoStatFlow analysis", format = c("md","qmd"), include_provenance = TRUE, ...) {
  format<-match.arg(format);if(length(file)!=1L||!nzchar(file)).gs_abort("`file` must be a non-empty path.","agrigeostat_error_output")
  if(tools::file_ext(file)!="" && tolower(tools::file_ext(file))!=format).gs_abort("`file` extension must agree with `format`.","agrigeostat_error_output")
  if(!dir.exists(dirname(file))).gs_abort("The report destination directory does not exist.","agrigeostat_error_output")
  cls<-class(object)[1];prov<-if(isTRUE(include_provenance))tryCatch(gs_provenance(object,"list"),error=function(e)NULL) else NULL
  tab<-tryCatch(gs_table(object,format="markdown"),error=function(e)NULL)
  header<-if(format=="qmd")c("---",paste0("title: ",encodeString(title,quote="\"")),"format: html","execute:","  echo: true","---","") else c(paste0("# ",title),"")
  body<-c(
    "## Analysis identity","",paste0("- Object class: `",cls,"`"),paste0("- Package: `agriGeoStatFlow ",.gs_package_version(),"`"),"",
    "## Scientific question and estimand","","Document the agronomic target, spatial support, prediction domain, response scale, and whether the target is interpolation, extrapolation, design, or uncertainty quantification.","",
    "## Data and spatial support","","Document sampling units, coordinate reference system, coordinate units, duplicates, missingness, temporal/depth support where relevant, and preprocessing decisions.","",
    "## Model specification and engine","","Report the package specification, backend/engine, covariance or learner structure, neighborhood, transformation, priors or resampling design where relevant.","",
    "## Validation and diagnostics","","Report the validation design before interpreting the final map. Include leakage safeguards, residual or predictive diagnostics, and sensitivity analyses relevant to the fitted class.","",
    "## Primary numerical output",""
  )
  if(!is.null(tab))body<-c(body,tab,"") else body<-c(body,"No generic authoritative table is available for this object. Select a component explicitly with `gs_table()`.","")
  body<-c(body,"## Interpretation and limitations","","Separate model evidence from agronomic decisions. State unsupported extrapolation, unresolved uncertainty sources, optional-engine limitations, and any numerical gates that were not executed.","")
  if(!is.null(prov))body<-c(body,"## Reproducibility provenance","",paste0("- Data signature: `",prov$data_signature%||%"NA","`"),paste0("- Provenance SHA-256: `",prov$sha256,"`"),paste0("- R version: `",prov$R_version,"`"),"")
  body<-c(body,"## Reproduction checklist","","- [ ] Seed(s) recorded where randomness is used","- [ ] Package and engine versions recorded","- [ ] Validation design stated","- [ ] Raw data kept outside derived output when confidentiality requires it","- [ ] Numerical validation status stated","- [ ] `R CMD check --as-cran` status stated","- [ ] Figures and tables trace to authoritative numeric objects","")
  writeLines(c(header,body),file,useBytes=TRUE);invisible(normalizePath(file,mustWork=TRUE))
}
