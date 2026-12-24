
#' Configure normal-score transformation
#'
#' `tails = "linear"` (default) extrapolates the inverse transform
#' linearly beyond the observed score range, using the slope of the two
#' most extreme distinct points, for every `approx` choice.
#' `tails = "none"` returns NA outside the observed range, with a
#' warning. Tails are never silently truncated to the observed
#' minimum/maximum.
#' @export
nst_options <- function(approx=c("direct","linear","gaussian"),tails=c("linear","none"),decluster_weights=NULL){approx<-match.arg(approx);tails<-match.arg(tails);if(!is.null(decluster_weights)){decluster_weights<-as.numeric(decluster_weights);if(any(!is.finite(decluster_weights))||any(decluster_weights<0)||sum(decluster_weights)<=0).gs_abort("Invalid normal-score weights.","agrigeostat_error_transform")};structure(list(approx=approx,tails=tails,decluster_weights=decluster_weights),class="agrigeostat_nst_options")}
.gs_weighted_probs<-function(y,w=NULL){n<-length(y);if(is.null(w))return((rank(y,ties.method="average")-.5)/n);if(length(w)!=n).gs_abort("Weights must align with response.","agrigeostat_error_transform");o<-order(y,seq_along(y));yy<-y[o];ww<-w[o]/sum(w);grp<-match(yy,unique(yy));tot<-as.numeric(rowsum(ww,grp,reorder=FALSE));mid<-c(0,head(cumsum(tot),-1L))+tot/2;ps<-mid[grp];ans<-numeric(n);ans[o]<-ps;pmin(pmax(ans,.Machine$double.eps),1-.Machine$double.eps)}
.gs_nst_forward<-function(y,opts){
  if(length(unique(y))<5L) .gs_abort("NST requires at least five unique values.","agrigeostat_error_transform")
  w<-opts$decluster_weights
  if(opts$approx=="gaussian"){h<-stats::bw.nrd0(y);if(!is.finite(h)||h<=0)h<-stats::sd(y)*.1;ww<-if(is.null(w))rep(1/length(y),length(y)) else w/sum(w);p<-vapply(y,function(v)sum(ww*stats::pnorm((v-y)/h)),numeric(1));p<-pmin(pmax(p,1e-10),1-1e-10)}else p<-.gs_weighted_probs(y,w)
  z<-stats::qnorm(p);list(value=z,state=list(original=y,scores=z,order=order(z,y),approx=opts$approx,tails=opts$tails))
}
.gs_nst_inverse<-function(z,state){
  ord<-state$order;xs<-state$scores[ord];ys<-state$original[ord]
  ux<-unique(xs);uy<-vapply(ux,function(v)mean(ys[xs==v]),numeric(1))
  z<-as.numeric(z); out<-rep(NA_real_,length(z))
  inside<-is.finite(z)&z>=min(ux)&z<=max(ux)
  if(any(inside)){
    if(state$approx=="direct"){
      idx<-vapply(z[inside],function(v)which.min(abs(ux-v)),integer(1))
      out[inside]<-uy[idx]
    } else {
      out[inside]<-stats::approx(ux,uy,xout=z[inside],rule=1,ties=mean)$y
    }
  }
  outside<-is.finite(z)&!inside
  if(any(outside)){
    if(identical(state$tails,"none")){
      .gs_warn(sprintf("NST inverse: %d score(s) lie outside the observed range and tails = 'none', so they return NA instead of a truncated extreme.",sum(outside)),
               "agrigeostat_warning_transform")
    } else {
      k<-length(ux)
      slope_lo<-(uy[2]-uy[1])/(ux[2]-ux[1])
      slope_hi<-(uy[k]-uy[k-1])/(ux[k]-ux[k-1])
      lo<-outside&z<min(ux); hi<-outside&z>max(ux)
      out[lo]<-uy[1]+slope_lo*(z[lo]-ux[1])
      out[hi]<-uy[k]+slope_hi*(z[hi]-ux[k])
      .gs_warn(sprintf("NST inverse: %d score(s) lie outside the observed range; linear tail extrapolation was applied (tails = 'linear'), not truncation to the observed extremes.",sum(outside)),
               "agrigeostat_warning_transform")
    }
  }
  out
}
