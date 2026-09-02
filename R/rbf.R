.gs_rbf_kernel <- function(r, kernel, scale) {
  u <- r / scale
  ge <- -digamma(1)
  if (kernel == "multiquadric") return(sqrt(scale^2 + r^2))
  if (kernel == "inverse_multiquadric") return(1 / sqrt(scale^2 + r^2))
  out <- matrix(0, nrow = nrow(as.matrix(r)), ncol = ncol(as.matrix(r)))
  dim(out) <- dim(r)
  pos <- is.finite(r) & r > 0
  if (kernel == "tps") {
    out[pos] <- u[pos]^2 * log(u[pos])
    return(out)
  }
  if (kernel == "tension") {
    out[pos] <- log(u[pos] / 2) + besselK(u[pos], 0) + ge
    return(out)
  }
  if (kernel == "crs") {
    .gs_require("expint", "CRS radial basis")
    x <- (u[pos] / 2)^2
    out[pos] <- log(x) + expint::expint_E1(x) + ge
    return(out)
  }
  .gs_abort("Unsupported RBF kernel.", "agrigeostat_error_interpolation")
}
.gs_rbf_native<-function(x,y,xnew,kernel,smooth){D<-as.matrix(stats::dist(x));pos<-D[D>0&is.finite(D)];if(!length(pos)).gs_abort("RBF requires unique sites.","agrigeostat_error_interpolation");sc<-stats::median(pos);Phi<-.gs_rbf_kernel(D,kernel,sc);diag(Phi)<-diag(Phi)+smooth;P<-cbind(1,x);A<-rbind(cbind(Phi,P),cbind(t(P),matrix(0,ncol(P),ncol(P))));co<-tryCatch(qr.solve(A,c(y,rep(0,ncol(P)))),error=function(e).gs_abort(paste0("RBF system singular: ",conditionMessage(e)),"agrigeostat_error_interpolation",parent=e));w<-co[seq_len(nrow(x))];a<-tail(co,ncol(P));cd<-sqrt(outer(xnew[,1],x[,1],"-")^2+outer(xnew[,2],x[,2],"-")^2);pred<-as.numeric(.gs_rbf_kernel(cd,kernel,sc)%*%w+cbind(1,xnew)%*%a);list(prediction=pred,scale=sc)}
#' Radial basis function interpolation
#' @export
gs_rbf <- function(data,response,newdata,kernel=c("tps","crs","tension","multiquadric","inverse_multiquadric"),smooth=0,engine="fields"){data<-.gs_point_sf(data,"gs_rbf()");q<-rlang::enquo(response);r<-.gs_col_name(data,q);kernel<-match.arg(kernel);smooth<-as.numeric(smooth);if(!is.finite(smooth)||smooth<0).gs_abort("Smoothing must be non-negative.","agrigeostat_error_interpolation");x<-.gs_coords(data);y<-data[[r]];nx<-.gs_new_xy(newdata);used<-"native-rbf";if(kernel=="tps"&&engine=="fields"&&requireNamespace("fields",quietly=TRUE)){fit<-tryCatch(fields::Tps(x,y,lambda=smooth),error=function(e)NULL);if(!is.null(fit)){pred<-as.numeric(stats::predict(fit,nx));used<-"fields::Tps"}else pred<-.gs_rbf_native(x,y,nx,kernel,smooth)$prediction}else{if(!engine%in%c("fields","native")).gs_abort("Engine must be fields or native.","agrigeostat_error_interpolation");pred<-.gs_rbf_native(x,y,nx,kernel,smooth)$prediction};.gs_surface_from_vector(newdata,pred,list(package_version=.gs_package_version(),method="rbf",kernel=kernel,smooth=smooth,engine=used))}
