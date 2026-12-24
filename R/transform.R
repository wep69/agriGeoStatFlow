
.gs_boxcox_lambda<-function(y){
  if(any(y<=0)) .gs_abort("Box-Cox requires positive values.","agrigeostat_error_transform")
  if(length(unique(y))<2L) .gs_abort("Box-Cox lambda is not identifiable for a constant response.","agrigeostat_error_transform")
  grid<-seq(-2,2,.05)
  ll<-vapply(grid,function(l){z<-if(abs(l)<1e-12)log(y) else (y^l-1)/l;-length(y)/2*log(mean((z-mean(z))^2))+(l-1)*sum(log(y))},numeric(1))
  grid[which.max(ll)]
}

# Back-transformation with an explicit domain: values outside the
# inverse domain become NA with a counted warning, never 0, Inf or a
# wrapped plausible number.
.gs_inverse_transform_values <- function(y, ws) {
  y <- as.numeric(y); out <- rep(NA_real_, length(y)); bad <- 0L
  if (ws@method == "none") {
    out <- y
  } else if (ws@method == "log") {
    ok <- is.finite(y) & y <= 700
    out[ok] <- exp(y[ok]); bad <- sum(is.finite(y) & !ok)
  } else if (ws@method == "boxcox") {
    if (!length(ws@lambda)) .gs_abort("Inverse Box-Cox requires fitted lambda.","agrigeostat_error_transform")
    l <- ws@lambda
    if (abs(l) < 1e-12) {
      ok <- is.finite(y) & y <= 700; out[ok] <- exp(y[ok]); bad <- sum(is.finite(y) & !ok)
    } else {
      base <- l * y + 1
      ok <- is.finite(y) & base > 0
      out[ok] <- base[ok]^(1 / l)
      bad <- sum(is.finite(y) & !ok)
      nonfinite <- ok & !is.finite(out)
      if (any(nonfinite)) { bad <- bad + sum(nonfinite); out[nonfinite] <- NA_real_ }
    }
  } else if (ws@method == "arcsine") {
    ok <- is.finite(y) & y >= 0 & y <= pi / 2
    out[ok] <- sin(y[ok])^2; bad <- sum(is.finite(y) & !ok)
  } else if (ws@method == "nst") {
    if (is.null(ws@state$nst)) .gs_abort("Inverse NST requires fitted state.","agrigeostat_error_transform")
    out <- .gs_nst_inverse(y, ws@state$nst)
  }
  if (bad > 0L)
    .gs_warn(sprintf("Inverse %s transformation: %d value(s) lie outside the inverse domain and return NA (not 0, Inf or a wrapped value).",
                     ws@method, bad),
             "agrigeostat_warning_transform")
  out
}

#' Apply or invert a transformation
#'
#' Inverse transformations enforce their domain: Box-Cox values with
#' `lambda*y + 1 <= 0`, arcsine values outside `[0, pi/2]`, and log
#' values that would overflow return NA with a counted warning, never
#' 0, Inf or a silently wrapped number.
#' @export
gs_transform <- function(data,response,spec,inverse=FALSE){
  if(!inherits(data,c("data.frame","sf"))||!.gs_is_s7(spec,TransformSpec)) .gs_abort("Invalid data or TransformSpec.","agrigeostat_error_transform")
  q<-rlang::enquo(response);r<-.gs_col_name(data,q)
  if(!r%in%names(data)||!is.numeric(data[[r]])) .gs_abort("`response` must name a numeric column.","agrigeostat_error_transform")
  y<-as.numeric(data[[r]])
  if(any(!is.finite(y))) .gs_abort("Transformation requires finite values.","agrigeostat_error_transform")
  ws<-spec
  if(inverse){
    att<-attr(data,"agrigeostat_transform",exact=TRUE)
    if(!length(ws@state)&&.gs_is_s7(att,TransformSpec)) ws<-att
    out<-.gs_inverse_transform_values(y,ws)
    if(identical(ws@backtransform,"bias_corrected")){
      if(!ws@method%in%c("log","boxcox")) .gs_abort("`backtransform = 'bias_corrected'` is implemented for log-scale back-transformation only.","agrigeostat_error_transform")
      lam<-if(ws@method=="log")0 else ws@lambda
      if(!length(lam)||abs(lam)>=1e-12) .gs_abort("`backtransform = 'bias_corrected'` is implemented for log-scale back-transformation only.","agrigeostat_error_transform")
      s2<-ws@state$sigma2
      if(is.null(s2)||length(s2)!=1L||!is.finite(s2)||s2<0) .gs_abort("`backtransform = 'bias_corrected'` requires the residual variance in the spec state (e.g. `spec@state <- list(sigma2 = <value>)`); without it the column-level transformer cannot correct the back-transformed mean.","agrigeostat_error_transform")
      out<-out*exp(s2/2)
    }
    ans<-data;ans[[r]]<-out;attr(ans,"agrigeostat_transform")<-ws;return(ans)
  }
  if(ws@method!="none"&&length(unique(y))<2L)
    .gs_abort(sprintf("Transformation '%s' is not identifiable for a constant response.",ws@method),"agrigeostat_error_transform")
  out<-switch(ws@method,
    none=y,
    log={if(any(y<=0)) .gs_abort("Log requires positive values; data are not shifted silently.","agrigeostat_error_transform");log(y)},
    boxcox={if(any(y<=0)) .gs_abort("Box-Cox requires positive values.","agrigeostat_error_transform");l<-if(length(ws@lambda))ws@lambda else .gs_boxcox_lambda(y);ws@lambda<-l;if(abs(l)<1e-12)log(y) else (y^l-1)/l},
    arcsine={if(any(y<0|y>1)) .gs_abort("Arcsine-square-root requires proportions in [0,1].","agrigeostat_error_transform");asin(sqrt(y))},
    nst={tmp<-.gs_nst_forward(y,ws@options);ws@state$nst<-tmp$state;tmp$value})
  ans<-data;ans[[r]]<-out;attr(ans,"agrigeostat_transform")<-ws;ans
}
