cat("agriGeoStatFlow 1.0.0 consolidated numerical gate\n")
stopifnot(as.character(packageVersion("agriGeoStatFlow")) == "1.0.0")
library(agriGeoStatFlow)

ok <- function(label, expr) {
  cat("[RUN]", label, "\n")
  force(expr)
  cat("[PASS]", label, "\n")
}

ok("authoritative table identity", {
  cv0 <- GeoStatCV(
    predictions = tibble::tibble(observed=c(1,2,3), predicted=c(1.1,1.9,3.2), se=c(.2,.2,.3), error=c(.1,-.1,.2), std_error=c(.5,-.5,.6666667), fold=1:3),
    metrics = tibble::tibble(me=0.0666666666667, rmse=sqrt(.02), mean_se=.2333333333333, rms_std=.5600),
    engine="gstat", method="ok", metadata=list(seed=260901)
  )
  before <- as.data.frame(cv0@metrics)
  stopifnot(identical(gs_table(cv0,"metrics","data.frame"), before))
  invisible(gs_table(cv0,"metrics","markdown",digits=2))
  invisible(gs_table(cv0,"metrics","html",digits=2))
  stopifnot(identical(as.data.frame(cv0@metrics),before))
  assign("cv_comm",cv0,envir=.GlobalEnv)
})

ok("plot is non-mutating", {
  before <- cv_comm@predictions
  p <- gs_plot(cv_comm,"observed_predicted")
  stopifnot(inherits(p,"ggplot"), identical(cv_comm@predictions,before))
})

ok("report is non-mutating", {
  f <- tempfile(fileext=".md")
  ph <- gs_provenance(cv_comm)$sha256
  gs_report(cv_comm,f,title="1.0 validation")
  stopifnot(file.exists(f), identical(gs_provenance(cv_comm)$sha256,ph))
  z <- readLines(f,warn=FALSE)
  stopifnot(any(grepl("Validation and diagnostics",z,fixed=TRUE)))
})

ok("bundle privacy and checksum integrity", {
  d <- tempfile("agriGeoStatFlow-bundle-")
  gs_reproducibility_bundle(cv_comm,d,include_data=FALSE,include_predictions=TRUE,include_session=FALSE)
  stopifnot(file.exists(file.path(d,"MANIFEST.json")),
            file.exists(file.path(d,"SHA256SUMS.txt")),
            file.exists(file.path(d,"predictions.rds")),
            !file.exists(file.path(d,"data.rds")))
  ln <- readLines(file.path(d,"SHA256SUMS.txt"),warn=FALSE)
  sha <- substr(ln,1,64); rel <- sub("^[0-9a-f]{64}\\s+", "", ln)
  got <- vapply(file.path(d,rel), function(f) digest::digest(file=f,algo="sha256",serialize=FALSE), character(1))
  stopifnot(identical(unname(got),unname(sha)), !any(rel=="SHA256SUMS.txt"))
})

ok("provenance stability and sensitivity", {
  a <- gs_provenance(cv_comm); b <- gs_provenance(cv_comm)
  stopifnot(identical(a$sha256,b$sha256))
  x <- GeoStatCompare(table=tibble::tibble(model="a",rmse=1),criterion="rmse",metadata=list(seed=260901))
  y <- GeoStatCompare(table=x@table,criterion="rmse",metadata=list(seed=260902))
  stopifnot(!identical(gs_provenance(x)$sha256,gs_provenance(y)$sha256))
})

ok("guided tours are deterministic and lightweight", {
  a <- gs_tour("soil_mapping",run=FALSE)
  stopifnot(is.null(a$artifact),nrow(a$steps)==8L)
  b <- gs_tour("soil_mapping",run=TRUE,seed=260901)
  c <- gs_tour("soil_mapping",run=TRUE,seed=260901)
  stopifnot(identical(b$artifact,c$artifact),nzchar(b$artifact$sha256))
})

ok("representative classical workflow survives final API freeze", {
  d <- gs_data("agri_soil_grid",response="pH",coords=c("x","y"),crs=31985)
  d <- d[seq_len(min(80L,nrow(d))),]
  fit <- gs_fit(gs_spec(d,pH,method="ok"))
  cv <- gs_cv(fit)
  stopifnot(S7::S7_inherits(cv,GeoStatCV),all(is.finite(as.matrix(cv@metrics[,c("me","rmse")]))) )
  stopifnot(identical(gs_table(cv,"metrics","data.frame"),as.data.frame(cv@metrics)))
})

if (requireNamespace("testthat",quietly=TRUE)) {
  cat("[INFO] Run the full installed/source testthat suite separately as documented in WINDOWS_LOCAL_VALIDATION_1.0.0.md\n")
}

cat("NUMERICAL VALIDATION 1.0.0: PASS MANDATORY COMMUNICATION/REPRESENTATIVE GATES\n")
