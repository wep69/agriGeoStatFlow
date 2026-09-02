.gs_candidate_sf <- function(x, feature="sampling") {
  if (inherits(x,"stars")) {
    d <- as.data.frame(x, xy=TRUE, na.rm=TRUE)
    if(!all(c("x","y")%in%names(d))) .gs_abort("Could not derive candidate cell centres from stars object.","agrigeostat_error_design")
    return(sf::st_as_sf(d, coords=c("x","y"), crs=sf::st_crs(x), remove=FALSE))
  }
  if (!inherits(x,"sf")) .gs_abort(paste0("`",feature,"` requires candidate locations as sf points, a stars grid, or an sf polygon for geometric sampling."),"agrigeostat_error_design")
  x
}
.gs_point_candidates <- function(x, feature="sampling") {
  x <- .gs_candidate_sf(x,feature)
  gt<-unique(as.character(sf::st_geometry_type(x,by_geometry=TRUE)))
  if(!all(gt%in%"POINT")) .gs_abort(paste0("`",feature,"` requires a finite candidate POINT population."),"agrigeostat_error_design")
  if(is.na(sf::st_crs(x))) .gs_abort("Sampling candidates require an explicit CRS.","agrigeostat_error_crs")
  x
}
.gs_rescale01 <- function(z){z<-as.numeric(z);r<-range(z,na.rm=TRUE);if(!all(is.finite(r))).gs_abort("Covariates used for inclusion probabilities must be finite.","agrigeostat_error_design");if(diff(r)==0)return(rep(1,length(z)));(z-r[1])/diff(r)}
.gs_normalize_probs <- function(score,n){N<-length(score);if(length(n)!=1L||!is.finite(n)||n<1||n>N).gs_abort("`n` must be between 1 and the candidate population size.","agrigeostat_error_design");score<-as.numeric(score);if(any(!is.finite(score)|score<0)).gs_abort("Probability scores must be finite and non-negative.","agrigeostat_error_design");if(sum(score)<=0)score<-rep(1,N);p<-score/sum(score)*n;free<-rep(TRUE,N);out<-numeric(N);repeat{hi<-free&p>=1;if(!any(hi))break;out[hi]<-1;free[hi]<-FALSE;remain<-n-sum(out);if(remain<=0){p[free]<-0;break};s<-sum(score[free]);if(s<=0)p[free]<-remain/sum(free) else p[free]<-score[free]/s*remain};out[free]<-p[free];if(abs(sum(out)-n)>1e-8){d<-n-sum(out);idx<-which(out<1-1e-12);if(length(idx))out[idx]<-pmin(1,out[idx]+d/length(idx))};out
}
.gs_legacy_indices <- function(candidates, legacy) {
  if (is.null(legacy)) return(integer())
  if (is.numeric(legacy)) {idx<-as.integer(legacy);if(any(idx<1L|idx>nrow(candidates))).gs_abort("Numeric `legacy` indices are outside the candidate population.","agrigeostat_error_design");return(unique(idx))}
  if (!inherits(legacy,"sf")) .gs_abort("`legacy` must be candidate row indices or an sf point object.","agrigeostat_error_design")
  if(sf::st_crs(legacy)!=sf::st_crs(candidates)).gs_abort("Legacy sites and candidates must use the same CRS.","agrigeostat_error_design")
  cc<-.gs_coords(candidates);lc<-.gs_coords(legacy);idx<-vapply(seq_len(nrow(lc)),function(i){d2<-(cc[,1]-lc[i,1])^2+(cc[,2]-lc[i,2])^2;j<-which.min(d2);if(d2[j]>1e-12)NA_integer_ else j},integer(1));if(anyNA(idx)).gs_abort("Every legacy site must coincide with a candidate location in version 0.3.0.","agrigeostat_error_design");unique(idx)
}
.gs_design <- function(sites,method,inference,probs=numeric(),seed=numeric(),engine_object=NULL,diagnostics=list(),provenance=list()) GeoStatDesign(sites=sites,method=method,inference=inference,inclusion_probs=as.numeric(probs),seed=as.numeric(seed),engine_object=engine_object,diagnostics=diagnostics,provenance=provenance)
