test_that("1.0 communication functions preserve authoritative numbers", {
  cv <- GeoStatCV(
    predictions = tibble::tibble(observed=c(1,2,3), predicted=c(1.1,1.9,3.2), se=c(.2,.2,.3), error=c(.1,-.1,.2), std_error=c(.5,-.5,.6667), fold=1:3),
    metrics = tibble::tibble(me=0.0666666667, rmse=sqrt(.02), mean_se=.2333333333, rms_std=.5600),
    engine="gstat", method="ok", metadata=list(scheme="loo")
  )
  raw <- gs_table(cv, "metrics", "data.frame")
  md <- gs_table(cv, "metrics", "markdown", digits=2)
  html <- gs_table(cv, "metrics", "html", digits=2)
  expect_identical(raw, as.data.frame(cv@metrics))
  expect_type(md, "character")
  expect_type(html, "character")
  expect_identical(gs_table(cv, "metrics", "data.frame"), raw)
})

test_that("1.0 plotting is a view over stored validation data", {
  skip_if_not_installed("ggplot2")
  cv <- GeoStatCV(
    predictions=tibble::tibble(observed=c(1,2),predicted=c(1.1,1.8),se=c(.1,.2),error=c(.1,-.2),std_error=c(1,-1),fold=1:2),
    metrics=tibble::tibble(me=-.05,rmse=.158,mean_se=.15,rms_std=1),
    engine="gstat",method="ok",metadata=list()
  )
  before <- cv@predictions
  p <- gs_plot(cv, "observed_predicted")
  expect_s3_class(p, "ggplot")
  expect_identical(cv@predictions, before)
})

test_that("1.0 report skeleton is written without hidden fitting", {
  x <- GeoStatCompare(table=tibble::tibble(model=c("a","b"),rmse=c(1,1.2)),criterion="rmse",metadata=list(seed=260901))
  f <- tempfile(fileext=".md")
  expect_silent(gs_report(x,f,title="Test report"))
  z <- readLines(f,warn=FALSE)
  expect_true(any(grepl("Validation and diagnostics",z,fixed=TRUE)))
  expect_true(any(grepl("Reproducibility provenance",z,fixed=TRUE)))
})

test_that("1.0 reproducibility bundle excludes data by default", {
  cv <- GeoStatCV(
    predictions=tibble::tibble(observed=c(1,2),predicted=c(1.1,1.9),se=c(.1,.1),error=c(.1,-.1),std_error=c(1,-1),fold=1:2),
    metrics=tibble::tibble(me=0,rmse=.1,mean_se=.1,rms_std=1),engine="gstat",method="ok",metadata=list(seed=1)
  )
  d <- tempfile("bundle-")
  expect_silent(gs_reproducibility_bundle(cv,d,include_data=FALSE,include_predictions=TRUE,include_session=FALSE))
  expect_true(file.exists(file.path(d,"MANIFEST.json")))
  expect_true(file.exists(file.path(d,"SHA256SUMS.txt")))
  expect_true(file.exists(file.path(d,"predictions.rds")))
  expect_false(file.exists(file.path(d,"data.rds")))
  sums <- readLines(file.path(d,"SHA256SUMS.txt"))
  expect_true(any(grepl("MANIFEST.json",sums,fixed=TRUE)))
})

test_that("1.0 tours remain lightweight by default", {
  z <- gs_tour("soil_mapping")
  expect_null(z$artifact)
  expect_equal(nrow(z$steps),8L)
  expect_identical(z$dataset,"agri_soil_grid")
  expect_equal(z$seed,260901)
})
