
# Phase 3A: the validation estimand and optional NNDM/kNNDM distance
# matching are declared in the spec (options), never implied.
.gs_spcv_options <- function(dots, allow_nndm = TRUE) {
  unknown <- setdiff(names(dots), c("estimand", "nndm"))
  if (length(unknown))
    .gs_abort(paste0("Unknown spcv_*() argument(s): ",
                     paste(unknown, collapse = ", "),
                     ". Declare `estimand` and/or `nndm` via `...`."),
              "agrigeostat_error_resampling")
  opts <- list()
  if (!is.null(dots$estimand)) {
    opts$estimand <- match.arg(dots$estimand,
      c("interpolation", "extrapolation_new_area", "held_out_blocks"))
  }
  if (!is.null(dots$nndm)) {
    if (!allow_nndm)
      .gs_abort("`nndm` distance matching is defined for 2D spatial CV specs (spcv_blocks/spcv_kmeans/spcv_buffer), not LTLO.",
                "agrigeostat_error_resampling")
    # Validate now (fail at declaration, not at fold construction);
    # store the parsed declaration so prediction support travels
    # with the spec.
    opts$nndm <- .gs_parse_nndm(dots$nndm)
    if (!is.null(opts$estimand) &&
        opts$estimand != "extrapolation_new_area")
      .gs_abort("Declared estimand contradicts `nndm`: NNDM/kNNDM folds estimate extrapolation to the declared prediction support. Declare estimand = 'extrapolation_new_area' or drop `nndm`.",
                "agrigeostat_error_resampling")
  }
  opts
}

# Declarations that would have no effect once `nndm` governs fold
# construction are errors at declaration time, not silent no-ops:
# block size, buffer/radius, k-means scaling, reps for mode="nndm",
# and a k declared twice with different values.
.gs_spcv_nndm_conflicts <- function(dots, size = NULL, buffer = 0,
                                    scale_declared = FALSE,
                                    reps = 1L, k = NULL,
                                    radius_declared = FALSE) {
  if (is.null(dots$nndm)) return(invisible(NULL))
  nndm <- .gs_parse_nndm(dots$nndm)
  if (radius_declared)
    .gs_abort("`spcv_buffer(radius = , nndm = )`: the declared radius would have no effect under NNDM/kNNDM fold construction and is refused rather than ignored. Declare the distance matching via spcv_blocks()/spcv_kmeans() with `nndm =` (k/reps/seed/min_train govern the folds), or drop `nndm` to use buffered leave-location-out.",
              "agrigeostat_error_resampling")
  if (!is.null(size))
    .gs_abort("`size` (block size) has no effect with `nndm` fold construction and is refused rather than ignored; drop `size` or drop `nndm`.",
              "agrigeostat_error_resampling")
  if (is.finite(buffer) && buffer > 0)
    .gs_abort("`buffer` has no effect with `nndm` fold construction and is refused rather than ignored; drop `buffer` or drop `nndm`.",
              "agrigeostat_error_resampling")
  if (scale_declared)
    .gs_abort("`scale` has no effect with `nndm` fold construction and is refused rather than ignored; drop `scale` or drop `nndm`.",
              "agrigeostat_error_resampling")
  if (identical(nndm$mode, "nndm") && reps > 1L)
    .gs_abort("`reps > 1` has no effect with nndm mode = 'nndm' (one fold per location) and is refused rather than ignored; use mode = 'knndm' for repetitions.",
              "agrigeostat_error_resampling")
  if (!is.null(k) && !is.null(nndm$k) && as.integer(k) != nndm$k)
    .gs_abort(sprintf("k is declared twice with different values (spec k = %d, nndm$k = %d); declare it once.",
                      as.integer(k), nndm$k),
              "agrigeostat_error_resampling")
  invisible(NULL)
}

#' Declare blocked spatial cross-validation
#' @export
spcv_blocks <- function(size = NULL, k = NULL, reps = 1L, buffer = 0, seed = NULL, ...) {
  .gs_spcv_nndm_conflicts(list(...), size = size, buffer = buffer,
                          reps = as.integer(reps), k = k)
  if(is.null(size) && is.null(k)) k <- 5L
  if(!is.null(size) && (length(size)!=1L || !is.finite(size) || size<=0)) .gs_abort("`size` must be a positive spatial distance.","agrigeostat_error_resampling")
  if(!is.null(k) && (length(k)!=1L || as.integer(k)<2L)) .gs_abort("`k` must be >= 2.","agrigeostat_error_resampling")
  if(length(reps)!=1L || as.integer(reps)<1L) .gs_abort("`reps` must be >= 1.","agrigeostat_error_resampling")
  if(length(buffer)!=1L || !is.finite(buffer) || buffer<0) .gs_abort("`buffer` must be non-negative.","agrigeostat_error_resampling")
  SpatialCVSpec(method="blocks",size=if(is.null(size))numeric() else as.numeric(size),k=if(is.null(k))integer() else as.integer(k),reps=as.integer(reps),buffer=as.numeric(buffer),scale=FALSE,leave_one=FALSE,space_group=character(),time_group=character(),buffer_space=0,buffer_time=0,seed=if(is.null(seed)) numeric() else as.numeric(seed),options=.gs_spcv_options(list(...)))
}

#' Declare coordinate-cluster spatial cross-validation
#' @export
spcv_kmeans <- function(k = 5L, reps = 1L, scale = TRUE, seed = NULL, ...) {
  .gs_spcv_nndm_conflicts(list(...), scale_declared = !missing(scale),
                          reps = as.integer(reps),
                          k = if (missing(k)) NULL else k)
  if(length(k)!=1L || as.integer(k)<2L) .gs_abort("`k` must be >= 2.","agrigeostat_error_resampling")
  if(length(reps)!=1L || as.integer(reps)<1L) .gs_abort("`reps` must be >= 1.","agrigeostat_error_resampling")
  SpatialCVSpec(method="kmeans",size=numeric(),k=as.integer(k),reps=as.integer(reps),buffer=0,scale=isTRUE(scale),leave_one=FALSE,space_group=character(),time_group=character(),buffer_space=0,buffer_time=0,seed=if(is.null(seed)) numeric() else as.numeric(seed),options=.gs_spcv_options(list(...)))
}

#' Declare buffered leave-location-out validation
#' @export
spcv_buffer <- function(radius, reps = NULL, leave_one = TRUE, ...) {
  .gs_spcv_nndm_conflicts(list(...), radius_declared = TRUE)
  if(length(radius)!=1L || !is.finite(radius) || radius<=0) .gs_abort("`radius` must be positive.","agrigeostat_error_resampling")
  rr<-if(is.null(reps)) 1L else as.integer(reps); if(length(rr)!=1L||rr<1L) .gs_abort("`reps` must be NULL or >= 1.","agrigeostat_error_resampling")
  SpatialCVSpec(method="buffer",size=numeric(),k=integer(),reps=rr,buffer=as.numeric(radius),scale=FALSE,leave_one=isTRUE(leave_one),space_group=character(),time_group=character(),buffer_space=as.numeric(radius),buffer_time=0,seed=numeric(),options=.gs_spcv_options(list(...)))
}

#' Declare leave-location-and-time-out validation
#' @export
spcv_ltlo <- function(space_group = NULL, time_group = NULL, buffer_space = 0, buffer_time = 0, ...) {
  if(is.null(space_group) || !length(space_group) || is.null(time_group) || !length(time_group)) .gs_abort("`space_group` and `time_group` must be declared explicitly.","agrigeostat_error_resampling")
  if(!is.character(space_group)||length(space_group)!=1L||!is.character(time_group)||length(time_group)!=1L) .gs_abort("Group names must be single character strings.","agrigeostat_error_resampling")
  if(length(buffer_space)!=1L||!is.finite(buffer_space)||buffer_space<0||length(buffer_time)!=1L||!is.finite(buffer_time)||buffer_time<0) .gs_abort("LTLO buffers must be non-negative.","agrigeostat_error_resampling")
  SpatialCVSpec(method="ltlo",size=numeric(),k=integer(),reps=1L,buffer=0,scale=FALSE,leave_one=FALSE,space_group=space_group,time_group=time_group,buffer_space=as.numeric(buffer_space),buffer_time=as.numeric(buffer_time),seed=numeric(),options=.gs_spcv_options(list(...), allow_nndm=FALSE))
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
  # Seed precedence: explicit argument, then the seed declared in the spec.
  # The user's RNG state is restored afterwards.
  eff_seed <- if(!is.null(seed)) seed else if(length(spec@seed)) spec@seed else NULL
  .gs_with_seed(eff_seed, .gs_spatial_folds_impl(data, spec))
}

.gs_spatial_folds_impl <- function(data, spec) {
  n<-nrow(data); xy<-.gs_coords(data); folds<-list(); z<-0L
  key<-.gs_coord_key(data)
  nndm<-.gs_parse_nndm(spec@options$nndm)
  if(!is.null(nndm)) return(.gs_nndm_folds(xy,key,spec,nndm))
  # Duplicated coordinates always share a fold: a location is never in
  # training and test at the same time.
  group_fold <- function(fid) {
    first <- fid[match(key, key)]
    fid <- first
    fid
  }
  if(spec@method=="blocks") {
    size<-if(length(spec@size))spec@size else {bb<-sf::st_bbox(data);sqrt(as.numeric((bb$xmax-bb$xmin)*(bb$ymax-bb$ymin))/max(2L,spec@k))}
    bx<-floor((xy[,1]-min(xy[,1]))/size); by<-floor((xy[,2]-min(xy[,2]))/size); bid<-interaction(bx,by,drop=TRUE); ub<-levels(bid); k<-if(length(spec@k))min(spec@k,length(ub)) else min(5L,length(ub)); if(k<2L).gs_abort("Blocking produced fewer than two occupied spatial blocks. Decrease `size`.","agrigeostat_error_resampling")
    for(r in seq_len(spec@reps)){ord<-sample(seq_along(ub)); fblock<-rep(seq_len(k),length.out=length(ub)); map<-integer(length(ub));map[ord]<-fblock; fid<-group_fold(map[as.integer(bid)]);for(j in seq_len(k)){test<-which(fid==j);train<-setdiff(seq_len(n),test);train<-.gs_fold_buffer(data,train,test,spec@buffer);if(!length(test)||!length(train)).gs_abort("A blocked-CV fold has an empty test or training set after buffering.","agrigeostat_error_resampling");z<-z+1L;folds[[z]]<-list(train=train,test=test,rep=r,fold=j)}}
  } else if(spec@method=="kmeans") {
    k<-min(spec@k,n-1L); X<-if(spec@scale)base::scale(xy) else xy
    for(r in seq_len(spec@reps)){km<-stats::kmeans(X,centers=k,nstart=20,iter.max=100);fid<-group_fold(km$cluster);for(j in sort(unique(fid))){test<-which(fid==j);train<-setdiff(seq_len(n),test);if(!length(test)||!length(train)).gs_abort("A k-means CV fold is empty.","agrigeostat_error_resampling");z<-z+1L;folds[[z]]<-list(train=train,test=test,rep=r,fold=j)}}
  } else if(spec@method=="buffer") {
    groups<-split(seq_len(n),key)
    tests<-if(spec@leave_one)groups else groups[sample(seq_along(groups),min(spec@reps,length(groups)),replace=FALSE)]
    for(j in seq_along(tests)){test<-tests[[j]];train<-.gs_fold_buffer(data,setdiff(seq_len(n),test),test,spec@buffer);if(!length(train)).gs_abort("Buffer removed all training observations. Reduce `radius`.","agrigeostat_error_resampling");z<-z+1L;folds[[z]]<-list(train=train,test=test,rep=1L,fold=j)}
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

