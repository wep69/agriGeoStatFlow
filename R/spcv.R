#' Declare blocked spatial cross-validation
#' @export
spcv_blocks <- function(size = NULL, k = NULL, reps = 1L, buffer = 0, seed = NULL) {
  if(is.null(size) && is.null(k)) k <- 5L
  if(!is.null(size) && (length(size)!=1L || !is.finite(size) || size<=0)) .gs_abort("`size` must be a positive spatial distance.","agrigeostat_error_resampling")
  if(!is.null(k) && (length(k)!=1L || as.integer(k)<2L)) .gs_abort("`k` must be >= 2.","agrigeostat_error_resampling")
  if(length(reps)!=1L || as.integer(reps)<1L) .gs_abort("`reps` must be >= 1.","agrigeostat_error_resampling")
  if(length(buffer)!=1L || !is.finite(buffer) || buffer<0) .gs_abort("`buffer` must be non-negative.","agrigeostat_error_resampling")
  SpatialCVSpec(method="blocks",size=if(is.null(size))numeric() else as.numeric(size),k=if(is.null(k))integer() else as.integer(k),reps=as.integer(reps),buffer=as.numeric(buffer),scale=FALSE,leave_one=FALSE,space_group=character(),time_group=character(),buffer_space=0,buffer_time=0,seed=if(is.null(seed)) numeric() else as.numeric(seed),options=list())
}

#' Declare coordinate-cluster spatial cross-validation
#' @export
spcv_kmeans <- function(k = 5L, reps = 1L, scale = TRUE, seed = NULL) {
  if(length(k)!=1L || as.integer(k)<2L) .gs_abort("`k` must be >= 2.","agrigeostat_error_resampling")
  if(length(reps)!=1L || as.integer(reps)<1L) .gs_abort("`reps` must be >= 1.","agrigeostat_error_resampling")
  SpatialCVSpec(method="kmeans",size=numeric(),k=as.integer(k),reps=as.integer(reps),buffer=0,scale=isTRUE(scale),leave_one=FALSE,space_group=character(),time_group=character(),buffer_space=0,buffer_time=0,seed=if(is.null(seed)) numeric() else as.numeric(seed),options=list())
}

#' Declare buffered leave-location-out validation
#' @export
spcv_buffer <- function(radius, reps = NULL, leave_one = TRUE) {
  if(length(radius)!=1L || !is.finite(radius) || radius<=0) .gs_abort("`radius` must be positive.","agrigeostat_error_resampling")
  rr<-if(is.null(reps)) 1L else as.integer(reps); if(length(rr)!=1L||rr<1L) .gs_abort("`reps` must be NULL or >= 1.","agrigeostat_error_resampling")
  SpatialCVSpec(method="buffer",size=numeric(),k=integer(),reps=rr,buffer=as.numeric(radius),scale=FALSE,leave_one=isTRUE(leave_one),space_group=character(),time_group=character(),buffer_space=as.numeric(radius),buffer_time=0,seed=numeric(),options=list())
}

#' Declare leave-location-and-time-out validation
#' @export
spcv_ltlo <- function(space_group = NULL, time_group = NULL, buffer_space = 0, buffer_time = 0) {
  if(is.null(space_group) || !length(space_group) || is.null(time_group) || !length(time_group)) .gs_abort("`space_group` and `time_group` must be declared explicitly.","agrigeostat_error_resampling")
  if(!is.character(space_group)||length(space_group)!=1L||!is.character(time_group)||length(time_group)!=1L) .gs_abort("Group names must be single character strings.","agrigeostat_error_resampling")
  if(length(buffer_space)!=1L||!is.finite(buffer_space)||buffer_space<0||length(buffer_time)!=1L||!is.finite(buffer_time)||buffer_time<0) .gs_abort("LTLO buffers must be non-negative.","agrigeostat_error_resampling")
  SpatialCVSpec(method="ltlo",size=numeric(),k=integer(),reps=1L,buffer=0,scale=FALSE,leave_one=FALSE,space_group=space_group,time_group=time_group,buffer_space=as.numeric(buffer_space),buffer_time=as.numeric(buffer_time),seed=numeric(),options=list())
}

.gs_spcv_validate_points <- function(data) {
  data<-.gs_point_sf(data,"spatial cross-validation"); gs_crs_check(data,require_projected=TRUE,action="error"); data
}

.gs_fold_buffer <- function(data, train, test, radius) {
  if(radius<=0 || !length(train) || !length(test)) return(train)
  d<-sf::st_distance(data[train,],data[test,]); keep<-apply(as.matrix(d),1,min)>radius; train[keep]
}

.gs_spatial_folds <- function(data, spec, seed = NULL) {
  if(!.gs_is_s7(spec,SpatialCVSpec)) .gs_abort("`scheme` must be a SpatialCVSpec.","agrigeostat_error_resampling")
  data<-.gs_spcv_validate_points(data); n<-nrow(data); if(n<4L) .gs_abort("At least four observations are required for spatial CV.","agrigeostat_error_resampling")
  if(!is.null(seed)) set.seed(seed); xy<-.gs_coords(data); folds<-list(); z<-0L
  if(spec@method=="blocks") {
    size<-if(length(spec@size))spec@size else {bb<-sf::st_bbox(data);sqrt(as.numeric((bb$xmax-bb$xmin)*(bb$ymax-bb$ymin))/max(2L,spec@k))}
    bx<-floor((xy[,1]-min(xy[,1]))/size); by<-floor((xy[,2]-min(xy[,2]))/size); bid<-interaction(bx,by,drop=TRUE); ub<-levels(bid); k<-if(length(spec@k))min(spec@k,length(ub)) else min(5L,length(ub)); if(k<2L).gs_abort("Blocking produced fewer than two occupied spatial blocks. Decrease `size`.","agrigeostat_error_resampling")
    for(r in seq_len(spec@reps)){ord<-sample(seq_along(ub)); fblock<-rep(seq_len(k),length.out=length(ub)); map<-integer(length(ub));map[ord]<-fblock; fid<-map[as.integer(bid)];for(j in seq_len(k)){test<-which(fid==j);train<-setdiff(seq_len(n),test);train<-.gs_fold_buffer(data,train,test,spec@buffer);if(!length(test)||!length(train)).gs_abort("A blocked-CV fold has an empty test or training set after buffering.","agrigeostat_error_resampling");z<-z+1L;folds[[z]]<-list(train=train,test=test,rep=r,fold=j)}}
  } else if(spec@method=="kmeans") {
    k<-min(spec@k,n-1L); X<-if(spec@scale)base::scale(xy) else xy
    for(r in seq_len(spec@reps)){km<-stats::kmeans(X,centers=k,nstart=20,iter.max=100);for(j in seq_len(k)){test<-which(km$cluster==j);train<-setdiff(seq_len(n),test);if(!length(test)||!length(train)).gs_abort("A k-means CV fold is empty.","agrigeostat_error_resampling");z<-z+1L;folds[[z]]<-list(train=train,test=test,rep=r,fold=j)}}
  } else if(spec@method=="buffer") {
    tests<-if(spec@leave_one)seq_len(n) else sample(seq_len(n),min(spec@reps,n),replace=FALSE)
    for(j in seq_along(tests)){test<-tests[j];train<-.gs_fold_buffer(data,setdiff(seq_len(n),test),test,spec@buffer);if(!length(train)).gs_abort("Buffer removed all training observations. Reduce `radius`.","agrigeostat_error_resampling");z<-z+1L;folds[[z]]<-list(train=train,test=test,rep=1L,fold=j)}
  } else .gs_abort("LTLO requires a spatiotemporal fit.","agrigeostat_error_resampling")
  folds
}

.gs_ltlo_folds <- function(data, st, spec) {
  if(!all(c(spec@space_group,spec@time_group)%in%names(data))) .gs_abort("LTLO group columns are absent from the original spatiotemporal data.","agrigeostat_error_resampling")
  tt<-.gs_time_vector(data,st); sg<-as.character(data[[spec@space_group]]); tg<-as.character(data[[spec@time_group]])
  combos<-unique(data.frame(space=sg,time=tg,stringsAsFactors=FALSE)); out<-vector("list",nrow(combos)); xy<-.gs_coords(data)
  for(i in seq_len(nrow(combos))){s0<-combos$space[i];t0<-combos$time[i];test<-which(sg==s0 & tg==t0); train<-which(sg!=s0 & tg!=t0)
    if(spec@buffer_space>0 && length(train)){d<-as.matrix(sf::st_distance(data[train,],data[test,]));train<-train[apply(d,1,min)>spec@buffer_space]}
    if(spec@buffer_time>0 && length(train)){td<-vapply(train,function(j)min(abs(as.numeric(difftime(tt[j],tt[test],units=st@units)))),numeric(1));train<-train[td>spec@buffer_time]}
    if(!length(test)||!length(train)).gs_abort("An LTLO fold has no training data after excluding held-out location/time groups and buffers.","agrigeostat_error_resampling")
    out[[i]]<-list(train=train,test=test,rep=1L,fold=i)
  };out
}

