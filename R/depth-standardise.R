#' Standardise soil-horizon observations to target depths
#' @export
gs_depth_standardise <- function(data, top, bottom, response, depths, id, method = "equal_area_spline", ...) {
  tq<-rlang::enquo(top); bq<-rlang::enquo(bottom); rq<-rlang::enquo(response); iq<-rlang::enquo(id)
  tn<-.gs_col_name(data,tq); bn<-.gs_col_name(data,bq); rn<-.gs_col_name(data,rq); idn<-.gs_col_name(data,iq)
  miss<-setdiff(c(tn,bn,rn,idn),names(data)); if(length(miss)) .gs_abort(paste0("Missing horizon columns: ",paste(miss,collapse=", ")),"agrigeostat_error_3d")
  depths<-sort(unique(as.numeric(depths))); if(!length(depths)||any(!is.finite(depths)|depths<0)) .gs_abort("`depths` must be finite and non-negative.","agrigeostat_error_3d")
  d<-if(inherits(data,"sf")) sf::st_drop_geometry(data) else as.data.frame(data)
  if(any(!is.finite(d[[tn]])|!is.finite(d[[bn]])|d[[bn]]<=d[[tn]])) .gs_abort("Each horizon must have finite `bottom > top`.","agrigeostat_error_3d")
  ids<-unique(d[[idn]]); out<-list(); k<-0L
  if(method=="equal_area_spline") {
    if(!requireNamespace("mpspline2",quietly=TRUE)) .gs_abort("`method = 'equal_area_spline'` requires optional package `mpspline2`; install it or use `method = 'layerwise'`.","agrigeostat_error_engine")
    # mpspline2 APIs have changed across releases; use its public mpspline() when present.
    fn<-get0("mpspline",envir=asNamespace("mpspline2"),inherits=FALSE)
    if(is.null(fn)) .gs_abort("Installed `mpspline2` does not expose `mpspline()` expected by this adapter.","agrigeostat_error_engine")
  }
  for (zid in ids) {
    g<-d[d[[idn]]==zid,,drop=FALSE]; g<-g[order(g[[tn]],g[[bn]]),,drop=FALSE]
    if(nrow(g)>1L && any(g[[tn]][-1] < g[[bn]][-nrow(g)])) .gs_abort(paste0("Overlapping horizons for profile `",zid,"`."),"agrigeostat_error_3d")
    if(method=="layerwise") {
      for(dep in depths){j<-which(g[[tn]]<=dep & dep<g[[bn]]); if(!length(j)) next; k<-k+1L; row<-g[j[1],,drop=FALSE]; row$standard_depth<-dep; row$standard_value<-row[[rn]]; out[[k]]<-row}
    } else {
      # Create the conventional table expected by mpspline2 and interpolate its centimetre predictions.
      prof<-data.frame(id=as.character(g[[idn]]), upper=g[[tn]], lower=g[[bn]], value=g[[rn]])
      ans<-tryCatch(fn(prof, var_name="value", lam=.1), error=function(e) NULL)
      if(is.null(ans)) .gs_abort(paste0("mpspline2 failed for profile `",zid,"`. Use layerwise or validate the profile support."),"agrigeostat_error_numerical")
      # Adapter supports common return fields; if unavailable, fail rather than inventing a spline.
      if(!is.data.frame(ans)&&is.list(ans)&&length(ans)>=1L&&is.null(ans[["var.1cm"]])&&is.null(ans[["est_1cm"]])&&is.null(ans[["spline"]])&&is.null(ans[["predictions"]]))ans<-ans[[1L]]
      vals<-NULL
      for(nm in c("var.1cm","est_1cm","spline","predictions")) if(!is.null(ans[[nm]])){vals<-as.numeric(ans[[nm]]);break}
      if(is.null(vals)) .gs_abort("Unrecognized mpspline2 return structure; no silent approximation was used.","agrigeostat_error_engine")
      for(dep in depths){idx<-max(1L,min(length(vals),as.integer(round(dep))+1L)); k<-k+1L; row<-g[1,,drop=FALSE]; row$standard_depth<-dep; row$standard_value<-vals[idx]; out[[k]]<-row}
    }
  }
  if(!length(out)) return(tibble::tibble())
  z<-do.call(rbind,out); rownames(z)<-NULL
  if(inherits(data,"sf")) {geom<-sf::st_geometry(data)[match(z[[idn]],data[[idn]])]; z<-sf::st_sf(z,geometry=geom,crs=sf::st_crs(data))}
  z
}
