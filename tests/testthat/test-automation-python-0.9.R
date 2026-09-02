test_that("auto_search enumerates a bounded auditable space", {
  s <- auto_search(transforms=c("none","log"), models=c("Sph","Exp"), anisotropy=c(FALSE,TRUE), methods="ok", engines="gstat", max_candidates=20)
  expect_s7_class(s, AutoSearchSpec)
  tab <- agriGeoStatFlow:::.gs_auto_candidates(s)
  expect_equal(nrow(tab), 8L)
  expect_equal(length(unique(tab$candidate_id)), 8L)
  expect_error(auto_search(transforms=c("none","log"), models=c("Sph","Exp"), anisotropy=c(FALSE,TRUE), methods=c("ok","idw"), max_candidates=3), "exceeding")
})

test_that("ranking is reproducible and deterministic under ties", {
  cmp <- GeoStatCompare(table=tibble::tibble(candidate_id=c("C002","C001","C003"),status="ok",rmse=c(1,1,2),me=c(.1,.1,.2),rms_std=c(1,1,1.3)),criterion="rmse",metadata=list())
  z <- gs_rank_models(cmp,criteria=c("rmse","abs_me"),pareto=TRUE)
  expect_equal(z@table$candidate_id[1:2], c("C001","C002"))
  expect_true(z@table$pareto[1])
  expect_equal(z@table$rank, seq_len(nrow(z@table)))
})

test_that("engine registry does not require Python for R-native discovery", {
  x <- geostat_engines(python=FALSE)
  expect_true(all(x$language=="R"))
  expect_true(all(c("engine","package","capability","available") %in% names(x)))
  expect_true("gstat" %in% x$engine)
})

test_that("Python status has a stable schema even without a configured Python", {
  x <- gs_py_status()
  expect_true(all(c("package","module","available","version","python","environment","reticulate","initialized") %in% names(x)))
  expect_true(all(c("gstools","pykrige","scikit-gstat","gstatsim","pymc") %in% x$package))
})

test_that("provenance hashes are stable for an unchanged object", {
  x <- GeoStatCompare(table=tibble::tibble(model="a",rmse=1),criterion="rmse",metadata=list(seed=260901,engine="gstat",geometry=geom_2d()))
  p1 <- gs_provenance(x)
  p2 <- gs_provenance(x)
  expect_equal(p1$sha256,p2$sha256)
  expect_equal(p1$provenance$seed,260901)
  js <- gs_provenance(x,"json")
  expect_true(jsonlite::validate(js))
})

test_that("gs_auto records pruning, failures, fits, and common validation", {
  d <- make_soil()
  s <- auto_search(transforms=c("none","nst"), models=c("Sph","Exp"), anisotropy=FALSE, methods="ok", max_candidates=10)
  z <- gs_auto(d,pH,search=s,criterion="rmse",resampling="loo",seed=909)
  expect_s7_class(z,GeoStatAuto)
  expect_true(any(z@candidates$status=="pruned"))
  expect_true(any(z@candidates$status=="ok"))
  expect_match(z@candidates$reason[z@candidates$transform=="nst"][1],"fold-local")
  expect_true(nrow(z@comparison@table)>=1L)
})

test_that("Python numeric round-trip is exact to the bridge tolerance when NumPy is available", {
  skip_if_not_installed("reticulate")
  st <- gs_py_status()
  # NumPy is a transitive dependency of all supported numerical Python engines,
  # but do not force Python initialization on machines without a configured environment.
  if (!reticulate::py_available(initialize=FALSE)) skip("Python is not configured")
  d <- make_soil()[1:8,]
  z <- agriGeoStatFlow:::.gs_py_roundtrip(d,pH)
  expect_lt(z$max_abs_error,1e-10)
})
