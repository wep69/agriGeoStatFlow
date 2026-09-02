GeometrySpec <- S7::new_class("GeometrySpec", package="agriGeoStatFlow", properties=list(dimension=S7::class_integer,x=S7::class_character,y=S7::class_character,units=S7::class_character,z=S7::class_character,z_sign=S7::class_character,z_units=S7::class_character,z_scale=S7::class_numeric,mode=S7::class_character,depths=S7::class_numeric,method=S7::class_character,extrapolate=S7::class_logical), validator=function(self){p<-character();if(length(self@dimension)!=1L||!self@dimension%in%c(2L,3L))p<-c(p,"@dimension must be 2 or 3");if(length(self@x)>1L||length(self@y)>1L||length(self@z)>1L)p<-c(p,"coordinate properties must have length <= 1");if(length(self@units)!=1L)p<-c(p,"@units length 1");if(length(self@z_sign)!=1L||!self@z_sign%in%c("none","down","up"))p<-c(p,"invalid z sign");if(length(self@z_units)!=1L)p<-c(p,"@z_units length 1");if(length(self@z_scale)!=1L||!is.finite(self@z_scale)||self@z_scale<=0)p<-c(p,"@z_scale positive finite");if(length(self@mode)!=1L||!self@mode%in%c("2d","3d","depth_function"))p<-c(p,"invalid geometry mode");if(length(self@method)!=1L)p<-c(p,"@method length 1");if(length(self@extrapolate)!=1L)p<-c(p,"@extrapolate length 1");if(length(p))p else NULL})
AnisotropySpec <- S7::new_class("AnisotropySpec", package="agriGeoStatFlow", properties=list(rotation=S7::class_numeric,range_ratio=S7::class_numeric), validator=function(self){p<-character();if(length(self@rotation)!=1L||!is.finite(self@rotation))p<-c(p,"@rotation must be finite");if(length(self@range_ratio)!=1L||!is.finite(self@range_ratio)||self@range_ratio<=0||self@range_ratio>1)p<-c(p,"@range_ratio must be in (0,1]");if(length(p))p else NULL})
VariogramSpec <- S7::new_class("VariogramSpec", package="agriGeoStatFlow", properties=list(models=S7::class_character,nugget=S7::class_numeric,psill=S7::class_numeric,range=S7::class_numeric,kappa=S7::class_numeric,anisotropy=S7::class_any,fit=S7::class_logical), validator=function(self){p<-character();if(!length(self@models))p<-c(p,"@models required");if(length(self@nugget)&&any(!is.finite(self@nugget)|self@nugget<0))p<-c(p,"@nugget non-negative");if(length(self@psill)&&any(!is.finite(self@psill)|self@psill<0))p<-c(p,"@psill non-negative");if(length(self@range)&&any(!is.finite(self@range)|self@range<=0))p<-c(p,"@range positive");if(length(self@fit)!=1L)p<-c(p,"@fit length 1");if(length(p))p else NULL})
NeighborhoodSpec <- S7::new_class("NeighborhoodSpec", package="agriGeoStatFlow", properties=list(shape=S7::class_character,radius=S7::class_numeric,min_n=S7::class_integer,max_n=S7::class_numeric,sectors=S7::class_integer,major=S7::class_numeric,minor=S7::class_numeric,angle=S7::class_numeric), validator=function(self){p<-character();if(length(self@shape)!=1L||!self@shape%in%c("circle","ellipse"))p<-c(p,"invalid shape");if(length(self@radius)!=1L||is.na(self@radius)||self@radius<=0)p<-c(p,"radius positive or Inf");if(length(self@min_n)!=1L||self@min_n<0)p<-c(p,"min_n non-negative");if(length(self@max_n)!=1L||is.na(self@max_n)||self@max_n<self@min_n)p<-c(p,"max_n >= min_n");if(length(self@sectors)!=1L||!self@sectors%in%c(1L,4L,8L))p<-c(p,"sectors 1,4,8");if(length(p))p else NULL})
TransformSpec <- S7::new_class("TransformSpec", package="agriGeoStatFlow", properties=list(method=S7::class_character,lambda=S7::class_numeric,backtransform=S7::class_character,options=S7::class_any,state=S7::class_any), validator=function(self){p<-character();if(length(self@method)!=1L||!self@method%in%c("none","log","boxcox","arcsine","nst"))p<-c(p,"invalid transformation");if(length(self@lambda)>1L||(length(self@lambda)&&!is.finite(self@lambda)))p<-c(p,"lambda length 0/1 finite");if(length(self@backtransform)!=1L||!self@backtransform%in%c("naive","bias_corrected"))p<-c(p,"invalid backtransform");if(length(p))p else NULL})
DeclusterSpec <- S7::new_class("DeclusterSpec", package="agriGeoStatFlow", properties=list(cell=S7::class_numeric,aspect=S7::class_numeric,angle=S7::class_numeric,origin=S7::class_numeric), validator=function(self){p<-character();if(length(self@cell)!=1L||!is.finite(self@cell)||self@cell<=0)p<-c(p,"cell positive");if(length(self@aspect)!=1L||!is.finite(self@aspect)||self@aspect<=0)p<-c(p,"aspect positive");if(length(self@angle)!=1L||!is.finite(self@angle))p<-c(p,"angle finite");if(length(self@origin)&&length(self@origin)!=2L)p<-c(p,"origin length 0/2");if(length(p))p else NULL})
MeasurementErrorSpec <- S7::new_class("MeasurementErrorSpec", package="agriGeoStatFlow", properties=list(variance=S7::class_numeric,fraction=S7::class_numeric,known=S7::class_logical), validator=function(self){p<-character();if(length(self@variance)>1L||(length(self@variance)&&(!is.finite(self@variance)||self@variance<0)))p<-c(p,"variance non-negative");if(length(self@fraction)>1L||(length(self@fraction)&&(!is.finite(self@fraction)||self@fraction<0||self@fraction>1)))p<-c(p,"fraction in [0,1]");if(length(self@variance)&&length(self@fraction))p<-c(p,"variance or fraction, not both");if(length(self@known)!=1L)p<-c(p,"known length 1");if(length(p))p else NULL})
GeoStatSpec <- S7::new_class("GeoStatSpec", package="agriGeoStatFlow", properties=list(data=S7::class_any,response=S7::class_character,covariates=S7::class_character,geometry=S7::class_any,variogram=S7::class_any,neighborhood=S7::class_any,transform=S7::class_any,engine=S7::class_character,options=S7::class_any))
GeoStatESDA <- S7::new_class("GeoStatESDA",package="agriGeoStatFlow",properties=list(components=S7::class_any,response=S7::class_character,metadata=S7::class_any))
GeoStatTrend <- S7::new_class("GeoStatTrend",package="agriGeoStatFlow",properties=list(fits=S7::class_any,data=S7::class_any,response=S7::class_character))
GeoStatVariogram <- S7::new_class("GeoStatVariogram",package="agriGeoStatFlow",properties=list(data=S7::class_any,backend_data=S7::class_any,response=S7::class_character,settings=S7::class_any,engine=S7::class_character))
GeoStatVariogramFit <- S7::new_class("GeoStatVariogramFit",package="agriGeoStatFlow",properties=list(model=S7::class_any,backend_fit=S7::class_any,spec=S7::class_any,empirical=S7::class_any,engine=S7::class_character,diagnostics=S7::class_any))
GeoStatFit <- S7::new_class("GeoStatFit",package="agriGeoStatFlow",properties=list(spec=S7::class_any,engine_fit=S7::class_any,engine=S7::class_character,method=S7::class_character,data=S7::class_any,response=S7::class_character,variogram_fit=S7::class_any,provenance=S7::class_any))
GeoStatSurface <- S7::new_class("GeoStatSurface",package="agriGeoStatFlow",properties=list(data=S7::class_any,type=S7::class_character,provenance=S7::class_any))
GeoStatCV <- S7::new_class("GeoStatCV",package="agriGeoStatFlow",properties=list(predictions=S7::class_any,metrics=S7::class_any,engine=S7::class_character,method=S7::class_character,metadata=S7::class_any))
GeoStatCompare <- S7::new_class("GeoStatCompare",package="agriGeoStatFlow",properties=list(table=S7::class_any,criterion=S7::class_character,metadata=S7::class_any))
GeoStatDiagnostics <- S7::new_class("GeoStatDiagnostics",package="agriGeoStatFlow",properties=list(checks=S7::class_any,details=S7::class_any,context=S7::class_character))
GeoStatDecluster <- S7::new_class("GeoStatDecluster",package="agriGeoStatFlow",properties=list(data=S7::class_any,weights=S7::class_numeric,diagnostics=S7::class_any,spec=S7::class_any,response=S7::class_character))
GeoStatDetrend <- S7::new_class("GeoStatDetrend",package="agriGeoStatFlow",properties=list(data=S7::class_any,model=S7::class_any,trend=S7::class_numeric,residuals=S7::class_numeric,response=S7::class_character,formula=S7::class_any))
GeoStatPartition <- S7::new_class("GeoStatPartition",package="agriGeoStatFlow",properties=list(train=S7::class_any,test=S7::class_any,assignment=S7::class_integer,scheme=S7::class_character,seed=S7::class_numeric,metadata=S7::class_any))
SamplingSpec <- S7::new_class("SamplingSpec", package="agriGeoStatFlow", properties=list(method=S7::class_character,n=S7::class_integer,probs=S7::class_any,covariates=S7::class_character,legacy=S7::class_any,cost=S7::class_any,seed=S7::class_numeric,inference=S7::class_character,options=S7::class_any), validator=function(self){p<-character();allowed<-c("random","regular","hexagonal","balanced","clhs","annealing");if(length(self@method)!=1L||!self@method%in%allowed)p<-c(p,"invalid sampling method");if(length(self@n)>1L||(length(self@n)&&self@n<1L))p<-c(p,"n must be empty or >= 1");if(length(self@seed)>1L||(length(self@seed)&&!is.finite(self@seed)))p<-c(p,"seed must be empty or finite");if(length(self@inference)!=1L||!self@inference%in%c("design_based","calibration","geometric"))p<-c(p,"invalid inference mode");if(length(p))p else NULL})
GeoStatDesign <- S7::new_class("GeoStatDesign", package="agriGeoStatFlow", properties=list(sites=S7::class_any,method=S7::class_character,inference=S7::class_character,inclusion_probs=S7::class_numeric,seed=S7::class_numeric,engine_object=S7::class_any,diagnostics=S7::class_any,provenance=S7::class_any))
GeoStatLMC <- S7::new_class("GeoStatLMC", package="agriGeoStatFlow", properties=list(empirical=S7::class_any,gstat_object=S7::class_any,variables=S7::class_character,models=S7::class_character,eigenvalues=S7::class_any,diagnostics=S7::class_any))

Direction3DSpec <- S7::new_class("Direction3DSpec", package="agriGeoStatFlow", properties=list(azimuth=S7::class_numeric,dip=S7::class_numeric,tol_hor=S7::class_numeric,tol_ver=S7::class_numeric), validator=function(self){p<-character();if(!length(self@azimuth)||any(!is.finite(self@azimuth)))p<-c(p,"azimuth required and finite");if(!length(self@dip)||any(!is.finite(self@dip)|self@dip < -90|self@dip > 90))p<-c(p,"dip must be in [-90,90]");if(length(self@tol_hor)!=1L||!is.finite(self@tol_hor)||self@tol_hor<=0)p<-c(p,"tol_hor positive");if(length(self@tol_ver)!=1L||!is.finite(self@tol_ver)||self@tol_ver<=0)p<-c(p,"tol_ver positive");if(length(p))p else NULL})
Anisotropy3DSpec <- S7::new_class("Anisotropy3DSpec", package="agriGeoStatFlow", properties=list(azimuth=S7::class_numeric,dip=S7::class_numeric,roll=S7::class_numeric,ratio_h=S7::class_numeric,ratio_v=S7::class_numeric,allow_roll=S7::class_logical), validator=function(self){p<-character();for(nm in c("azimuth","dip","roll")){v<-S7::prop(self,nm);if(length(v)!=1L||!is.finite(v))p<-c(p,paste0(nm," must be finite length 1"))};if(self@dip < -90||self@dip>90)p<-c(p,"dip must be in [-90,90]");if(length(self@ratio_h)!=1L||!is.finite(self@ratio_h)||self@ratio_h<=0||self@ratio_h>1)p<-c(p,"ratio_h must be in (0,1]");if(length(self@ratio_v)!=1L||!is.finite(self@ratio_v)||self@ratio_v<=0||self@ratio_v>1)p<-c(p,"ratio_v must be in (0,1]");if(length(self@allow_roll)!=1L)p<-c(p,"allow_roll length 1");if(length(p))p else NULL})
GeoStatVoxel <- S7::new_class("GeoStatVoxel", package="agriGeoStatFlow", properties=list(data=S7::class_any,type=S7::class_character,geometry=S7::class_any,provenance=S7::class_any))

STSpec <- S7::new_class("STSpec", package="agriGeoStatFlow", properties=list(time=S7::class_character,units=S7::class_character,regular=S7::class_logical,geometry=S7::class_any), validator=function(self){p<-character();if(length(self@time)!=1L||!nzchar(self@time))p<-c(p,"time column required");if(length(self@units)!=1L||!self@units%in%c("secs","mins","hours","days","weeks"))p<-c(p,"units must be secs, mins, hours, days, or weeks");if(length(self@regular)!=1L)p<-c(p,"regular length 1");if(!S7::S7_inherits(self@geometry,GeometrySpec))p<-c(p,"geometry must be GeometrySpec");if(length(p))p else NULL})
STCovSpec <- S7::new_class("STCovSpec", package="agriGeoStatFlow", properties=list(model=S7::class_character,space=S7::class_any,time=S7::class_any,joint=S7::class_any,sill=S7::class_numeric,nugget=S7::class_numeric,st_ani=S7::class_numeric,k=S7::class_numeric), validator=function(self){p<-character();allowed<-c("separable","product_sum","metric","sum_metric","simple_sum_metric");if(length(self@model)!=1L||!self@model%in%allowed)p<-c(p,"unsupported ST covariance model");for(nm in c("sill","nugget","st_ani","k")){v<-S7::prop(self,nm);if(length(v)>1L||any(!is.finite(v)))p<-c(p,paste0(nm," must be empty or finite scalar"))};if(length(self@st_ani)&&self@st_ani<=0)p<-c(p,"st_ani must be positive");if(length(self@nugget)&&self@nugget<0)p<-c(p,"nugget must be non-negative");if(length(p))p else NULL})
GeoStatVariogramST <- S7::new_class("GeoStatVariogramST", package="agriGeoStatFlow", properties=list(data=S7::class_any,backend_data=S7::class_any,response=S7::class_character,st=S7::class_any,settings=S7::class_any,engine=S7::class_character))
SpatialCVSpec <- S7::new_class("SpatialCVSpec", package="agriGeoStatFlow", properties=list(method=S7::class_character,size=S7::class_numeric,k=S7::class_integer,reps=S7::class_integer,buffer=S7::class_numeric,scale=S7::class_logical,leave_one=S7::class_logical,space_group=S7::class_character,time_group=S7::class_character,buffer_space=S7::class_numeric,buffer_time=S7::class_numeric,seed=S7::class_numeric,options=S7::class_any), validator=function(self){p<-character();if(length(self@method)!=1L||!self@method%in%c("blocks","kmeans","buffer","ltlo"))p<-c(p,"invalid spatial CV method");if(length(self@size)>1L||(length(self@size)&&(!is.finite(self@size)||self@size<=0)))p<-c(p,"size must be empty or positive");if(length(self@k)>1L||(length(self@k)&&self@k<2L))p<-c(p,"k must be empty or >= 2");if(length(self@reps)!=1L||self@reps<1L)p<-c(p,"reps must be >= 1");if(length(self@buffer)!=1L||!is.finite(self@buffer)||self@buffer<0)p<-c(p,"buffer must be non-negative");if(length(self@scale)!=1L||length(self@leave_one)!=1L)p<-c(p,"scale/leave_one must be logical scalars");if(length(self@buffer_space)!=1L||!is.finite(self@buffer_space)||self@buffer_space<0)p<-c(p,"buffer_space must be non-negative");if(length(self@buffer_time)!=1L||!is.finite(self@buffer_time)||self@buffer_time<0)p<-c(p,"buffer_time must be non-negative");if(length(self@seed)>1L||(length(self@seed)&&!is.finite(self@seed)))p<-c(p,"seed must be empty or finite");if(length(p))p else NULL})
GeoStatSimulation <- S7::new_class("GeoStatSimulation", package="agriGeoStatFlow", properties=list(data=S7::class_any,nsim=S7::class_integer,conditional=S7::class_logical,engine=S7::class_character,seed=S7::class_numeric,support=S7::class_character,provenance=S7::class_any))
GeoStatBootstrap <- S7::new_class("GeoStatBootstrap", package="agriGeoStatFlow", properties=list(predictions=S7::class_any,scheme=S7::class_character,n=S7::class_integer,level=S7::class_numeric,seed=S7::class_numeric,metadata=S7::class_any))
GeoStatUncertainty <- S7::new_class("GeoStatUncertainty", package="agriGeoStatFlow", properties=list(data=S7::class_any,source=S7::class_character,type=S7::class_character,level=S7::class_numeric,metadata=S7::class_any))

PriorSpec <- S7::new_class("PriorSpec", package="agriGeoStatFlow", properties=list(range=S7::class_any,sigma=S7::class_numeric,nugget=S7::class_numeric,fixed=S7::class_numeric,reference=S7::class_logical,options=S7::class_any), validator=function(self){p<-character();if(length(self@sigma)>1L||(length(self@sigma)&&(!is.finite(self@sigma)||self@sigma<=0)))p<-c(p,"sigma must be empty or positive");if(length(self@nugget)>1L||(length(self@nugget)&&(!is.finite(self@nugget)||self@nugget<0)))p<-c(p,"nugget must be empty or non-negative");if(length(self@fixed)>1L||(length(self@fixed)&&(!is.finite(self@fixed)||self@fixed<=0)))p<-c(p,"fixed must be empty or positive");if(length(self@reference)!=1L)p<-c(p,"reference must be a logical scalar");if(length(p))p else NULL})
MeshSpec <- S7::new_class("MeshSpec", package="agriGeoStatFlow", properties=list(strategy=S7::class_character,max_edge=S7::class_numeric,cutoff=S7::class_numeric,offset=S7::class_numeric,crs=S7::class_any,engine_object=S7::class_any,provenance=S7::class_any), validator=function(self){p<-character();if(length(self@strategy)!=1L||!self@strategy%in%c("conservative","balanced","fast","manual"))p<-c(p,"invalid mesh strategy");if(length(self@max_edge)!=2L||any(!is.finite(self@max_edge)|self@max_edge<=0))p<-c(p,"max_edge must contain two positive values");if(length(self@cutoff)!=1L||!is.finite(self@cutoff)||self@cutoff<0)p<-c(p,"cutoff must be non-negative");if(length(self@offset)!=2L||any(!is.finite(self@offset)|self@offset<0))p<-c(p,"offset must contain two non-negative values");if(length(p))p else NULL})


MLSpec <- S7::new_class("MLSpec", package="agriGeoStatFlow", properties=list(
  mtry=S7::class_any,
  min_node_size=S7::class_any,
  num_trees=S7::class_integer,
  quantiles=S7::class_numeric,
  importance=S7::class_character,
  engine=S7::class_character,
  num_threads=S7::class_integer,
  replace=S7::class_logical,
  sample_fraction=S7::class_numeric,
  options=S7::class_any
), validator=function(self){
  p<-character()
  if(length(self@mtry)>1L || (length(self@mtry)&&(!is.finite(self@mtry)||self@mtry<1))) p<-c(p,"mtry must be empty or >= 1")
  if(length(self@min_node_size)>1L || (length(self@min_node_size)&&(!is.finite(self@min_node_size)||self@min_node_size<1))) p<-c(p,"min_node_size must be empty or >= 1")
  if(length(self@num_trees)!=1L || is.na(self@num_trees) || self@num_trees<1L) p<-c(p,"num_trees must be >= 1")
  if(!length(self@quantiles) || any(!is.finite(self@quantiles)|self@quantiles<=0|self@quantiles>=1) || is.unsorted(self@quantiles,strictly=TRUE)) p<-c(p,"quantiles must be strictly increasing and lie in (0,1)")
  if(length(self@importance)!=1L || !self@importance%in%c("none","impurity","impurity_corrected","permutation")) p<-c(p,"invalid importance mode")
  if(length(self@engine)!=1L || self@engine!="ranger") p<-c(p,"0.8.0 ML engine must be ranger")
  if(length(self@num_threads)!=1L || is.na(self@num_threads) || self@num_threads<1L) p<-c(p,"num_threads must be >= 1")
  if(length(self@replace)!=1L) p<-c(p,"replace must be a logical scalar")
  if(length(self@sample_fraction)!=1L || !is.finite(self@sample_fraction) || self@sample_fraction<=0 || self@sample_fraction>1) p<-c(p,"sample_fraction must lie in (0,1]")
  if(length(p)) p else NULL
})

GeoStatExplain <- S7::new_class("GeoStatExplain", package="agriGeoStatFlow", properties=list(
  table=S7::class_any,
  method=S7::class_character,
  variables=S7::class_character,
  metadata=S7::class_any
))

AutoSearchSpec <- S7::new_class("AutoSearchSpec", package="agriGeoStatFlow", properties=list(
  transforms=S7::class_character,
  models=S7::class_character,
  anisotropy=S7::class_logical,
  methods=S7::class_character,
  engines=S7::class_character,
  max_candidates=S7::class_integer,
  options=S7::class_any
), validator=function(self){
  p<-character()
  if(!length(self@transforms))p<-c(p,"transforms cannot be empty")
  if(!length(self@models))p<-c(p,"models cannot be empty")
  if(!length(self@anisotropy))p<-c(p,"anisotropy cannot be empty")
  if(!length(self@methods))p<-c(p,"methods cannot be empty")
  if(!length(self@engines))p<-c(p,"engines cannot be empty")
  if(length(self@max_candidates)!=1L||is.na(self@max_candidates)||self@max_candidates<1L)p<-c(p,"max_candidates must be positive")
  if(length(p))p else NULL
})

GeoStatAuto <- S7::new_class("GeoStatAuto", package="agriGeoStatFlow", properties=list(
  candidates=S7::class_any,
  fits=S7::class_any,
  failures=S7::class_any,
  comparison=S7::class_any,
  search=S7::class_any,
  criterion=S7::class_character,
  metadata=S7::class_any
))
