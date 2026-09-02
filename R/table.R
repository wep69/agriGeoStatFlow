# Helpers for publication-oriented output. These functions never refit a model.
.gs_prop <- function(object, name) tryCatch(S7::prop(object, name), error = function(e) NULL)
.gs_df <- function(x) {
  if (is.null(x)) return(NULL)
  if (inherits(x, "sf")) return(as.data.frame(sf::st_drop_geometry(x)))
  if (inherits(x, "stars")) return(as.data.frame(x, xy = TRUE))
  if (is.data.frame(x)) return(as.data.frame(x))
  if (is.matrix(x)) return(as.data.frame(x))
  if (is.atomic(x) && !is.null(names(x))) return(as.data.frame(as.list(x), check.names = FALSE))
  if (is.list(x)) {
    # Stable conversion for named scalar lists; nested objects remain summarized.
    if (length(x) && !is.null(names(x)) && all(vapply(x, function(z) is.atomic(z) && length(z) <= 1L, logical(1))))
      return(as.data.frame(x, check.names = FALSE))
  }
  NULL
}
.gs_table_data <- function(object, component = NULL) {
  direct <- .gs_df(object); if (!is.null(direct)) return(direct)
  cls <- class(object)[1]
  if (.gs_is_s7(object, GeoStatVariogram)) return(.gs_df(object@data))
  if (.gs_is_s7(object, GeoStatVariogramFit)) {
    if (is.null(component) || component %in% c("model","variogram","fit")) return(.gs_df(object@model))
    if (component %in% c("empirical","data")) return(.gs_df(object@empirical@data))
    if (component == "diagnostics") return(.gs_df(object@diagnostics))
  }
  if (.gs_is_s7(object, GeoStatCV)) {
    if (is.null(component) || component == "metrics") return(.gs_df(object@metrics))
    if (component == "predictions") return(.gs_df(object@predictions))
    if (component == "metadata") return(.gs_df(object@metadata))
  }
  if (.gs_is_s7(object, GeoStatCompare)) return(.gs_df(object@table))
  if (.gs_is_s7(object, GeoStatDiagnostics)) {
    if (is.null(component) || component == "checks") return(.gs_df(object@checks))
    if (component == "details") return(.gs_df(object@details))
  }
  if (.gs_is_s7(object, GeoStatSurface)) return(.gs_df(object@data))
  if (exists("GeoStatVoxel", inherits = TRUE) && tryCatch(.gs_is_s7(object, GeoStatVoxel), error=function(e) FALSE)) return(.gs_df(object@data))
  if (exists("GeoStatSimulation", inherits = TRUE) && tryCatch(.gs_is_s7(object, GeoStatSimulation), error=function(e) FALSE)) return(.gs_df(object@data))
  if (exists("GeoStatBootstrap", inherits = TRUE) && tryCatch(.gs_is_s7(object, GeoStatBootstrap), error=function(e) FALSE)) return(.gs_df(object@predictions))
  if (exists("GeoStatUncertainty", inherits = TRUE) && tryCatch(.gs_is_s7(object, GeoStatUncertainty), error=function(e) FALSE)) return(.gs_df(object@data))
  if (exists("GeoStatExplain", inherits = TRUE) && tryCatch(.gs_is_s7(object, GeoStatExplain), error=function(e) FALSE)) return(.gs_df(object@table))
  if (exists("GeoStatAuto", inherits = TRUE) && tryCatch(.gs_is_s7(object, GeoStatAuto), error=function(e) FALSE)) {
    if (is.null(component) || component %in% c("comparison","ranking")) return(.gs_df(object@comparison))
    if (component == "candidates") return(.gs_df(object@candidates))
    if (component == "failures") return(.gs_df(object@failures))
  }
  if (exists("GeoStatDesign", inherits = TRUE) && tryCatch(.gs_is_s7(object, GeoStatDesign), error=function(e) FALSE)) {
    if (is.null(component) || component == "sites") return(.gs_df(object@sites))
    if (component == "diagnostics") return(.gs_df(object@diagnostics))
  }
  if (.gs_is_s7(object, GeoStatFit)) {
    if (component %in% c("variogram","model") && !is.null(object@variogram_fit)) return(.gs_df(object@variogram_fit@model))
    if (component == "provenance") return(.gs_df(gs_provenance(object, "list")))
    return(data.frame(engine=object@engine, method=object@method, response=object@response, stringsAsFactors=FALSE))
  }
  .gs_abort(paste0("No tabular component is available for object class '", cls, "'. Supply a supported `component=`."), "agrigeostat_error_output")
}
.gs_format_df <- function(df, digits) {
  out <- df
  for (nm in names(out)) if (is.numeric(out[[nm]])) out[[nm]] <- formatC(out[[nm]], digits = digits, format = "fg", flag = "#")
  out
}
.gs_markdown_table <- function(df) {
  if (!ncol(df)) return("")
  esc <- function(x) gsub("\\|", "\\\\|", as.character(x))
  h <- paste0("| ", paste(esc(names(df)), collapse=" | "), " |")
  sep <- paste0("| ", paste(rep("---", ncol(df)), collapse=" | "), " |")
  rows <- apply(df, 1, function(z) paste0("| ", paste(esc(z), collapse=" | "), " |"))
  paste(c(h, sep, rows), collapse="\n")
}
.gs_html_escape <- function(x) {x<-gsub("&","&amp;",as.character(x),fixed=TRUE);x<-gsub("<","&lt;",x,fixed=TRUE);x<-gsub(">","&gt;",x,fixed=TRUE);x<-gsub('"',"&quot;",x,fixed=TRUE);x}
.gs_html_table <- function(df) {
  h <- paste0("<thead><tr>", paste0("<th>", .gs_html_escape(names(df)), "</th>", collapse=""), "</tr></thead>")
  body <- if (!nrow(df)) "" else paste(apply(df,1,function(z)paste0("<tr>",paste0("<td>",.gs_html_escape(z),"</td>",collapse=""),"</tr>")),collapse="")
  paste0("<table>",h,"<tbody>",body,"</tbody></table>")
}
#' Publication-ready table without numerical recomputation
#' @param object agriGeoStatFlow object or a tabular object.
#' @param component Optional named component such as metrics, predictions, model, checks, candidates, or provenance.
#' @param format Output format. `data.frame` preserves numeric columns; presentation formats convert displayed numbers only.
#' @param digits Number of displayed significant digits for presentation formats.
#' @param ... Reserved for output extensions.
#' @return A data.frame, character table, or flextable.
#' @export
gs_table <- function(object, component = NULL, format = c("data.frame","markdown","html","flextable"), digits = 3, ...) {
  format <- match.arg(format)
  if (length(digits)!=1L || is.na(digits) || digits < 0L) .gs_abort("`digits` must be a non-negative integer.", "agrigeostat_error_output")
  df <- .gs_table_data(object, component)
  if (format == "data.frame") return(df)
  shown <- .gs_format_df(df, as.integer(digits))
  if (format == "markdown") return(.gs_markdown_table(shown))
  if (format == "html") return(.gs_html_table(shown))
  .gs_require("flextable", "flextable output")
  flextable::flextable(df) |> flextable::colformat_double(digits = as.integer(digits))
}
