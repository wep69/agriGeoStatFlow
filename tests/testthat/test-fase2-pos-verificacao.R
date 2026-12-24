# Phase 2 post-verification fixes (1.1.0.9002): stored levels are
# never relabelled, unsupported types error by class, NA wording is
# honest, domain-invalid values are distinct from missing, and the
# comparison delta/direction mean what the columns say.

pv_unc <- function() GeoStatUncertainty(
  data = tibble::tibble(
    mean = c(5, 6), sd = .3, lower = c(4, 5), median = c(5, 6),
    upper = c(6, 7), mcse_mean = .01,
    mcse_lower = c(NA_real_, .02), mcse_upper = c(.03, NA_real_),
    n_rep = 200L, n_missing_rep = 0L),
  source = "conditional_simulation", type = "interval",
  level = 0.95, metadata = list())

pv_cov <- function() GeoStatUncertainty(
  data = tibble::tibble(coverage = .9, mcse_coverage = .02,
                        mean_width = 1, level = .95, n = 100L,
                        n_used = 98L, n_missing = 2L),
  source = "conditional_simulation", type = "coverage",
  level = 0.95, metadata = list())

pv_sim <- function() {
  set.seed(1)
  M <- matrix(stats::rnorm(3 * 100, rep(c(5, 6, 7), 100), .5), nrow = 3)
  GeoStatSimulation(data = M, nsim = 100L, conditional = TRUE,
                    engine = "gstat", seed = 1, support = "points",
                    provenance = list())
}

test_that("stored interval/coverage level is never relabelled", {
  unc <- pv_unc()
  expect_error(gs_plot(unc, level = 0.80), "cannot relabel")
  expect_error(gs_table(unc, "interpretation", level = 0.80),
               "cannot relabel")
  p <- gs_plot(unc)
  expect_match(p$labels$title, "95% interval", fixed = TRUE)
  tab <- gs_table(unc, "interpretation", threshold = 5.5)
  expect_true(all(tab$level == 0.95))
  expect_match(attr(tab, "rule"), "level = 95%", fixed = TRUE)
  expect_equal(attr(tab, "level"), 0.95)
  # Same level declared explicitly is fine.
  expect_silent(gs_plot(unc, level = 0.95))
  cov <- pv_cov()
  expect_error(gs_plot(cov, level = 0.80), "cannot relabel")
  expect_error(gs_table(cov, "interpretation", level = 0.80),
               "cannot relabel")
  # Replicates may be re-summarized at a requested level.
  p80 <- gs_plot(pv_sim(), "interval", level = 0.80)
  expect_match(p80$labels$title, "80% interval", fixed = TRUE)
  tab80 <- gs_table(pv_sim(), "interpretation", level = 0.80)
  expect_true(all(tab80$level == 0.80))
  # Surface interval bounds: stored provenance level wins.
  g <- data.frame(x = 1:3, y = 1:3, prediction = 1:3,
                  lower = 0:2, upper = 2:4)
  surf <- GeoStatSurface(data = g, type = "prediction",
                         provenance = list(level = 0.95))
  expect_error(gs_plot(surf, "lower", level = 0.80), "cannot relabel")
  expect_match(gs_plot(surf, "lower")$labels$title, "95%",
               fixed = TRUE)
  surf2 <- GeoStatSurface(data = g, type = "prediction",
                          provenance = list())
  expect_match(gs_plot(surf2, "lower")$labels$title,
               "Interval lower bound", fixed = TRUE)
  expect_match(gsub("\\s+", " ", gs_plot(surf2, "lower")$labels$subtitle),
               "level not stored", fixed = TRUE)
})

test_that("unsupported type errors by stored class, never substitutes", {
  cov <- pv_cov()
  for (tp in c("interval", "sd", "mean", "probability", "map"))
    expect_error(gs_plot(cov, tp), "Unsupported")
  expect_silent(gs_plot(cov, "coverage"))
  sim <- pv_sim()
  expect_match(gs_plot(sim, "mean")$labels$title, "mean",
               fixed = TRUE)
  expect_match(gs_plot(sim, "sd")$labels$title, "standard deviation",
               fixed = TRUE)
  expect_error(gs_plot(sim, "map"), "needs stored coordinates")
  expect_error(gs_plot(sim, "se"), "Unsupported")
  expect_error(gs_plot(sim, "coverage"), "Unsupported")
  unc <- pv_unc()
  expect_match(gs_plot(unc, "mean")$labels$title, "mean",
               fixed = TRUE)
  expect_error(gs_plot(unc, "probability", threshold = 5.5),
               "needs stored replicates")
  expect_error(gs_plot(unc, "coverage"), "Unsupported")
  expect_error(gs_plot(unc, "map"), "needs stored coordinates")
  # Irrelevant declarations are not silently ignored.
  expect_error(gs_plot(sim, "interval", threshold = 5.5),
               "does not apply")
  expect_error(gs_plot(sim, "mean", envelope = data.frame(
    dist = 1, lower = 0, upper = 1)), "envelope")
})

test_that("NA wording is honest and np/envelope/SE gaps are counted", {
  cv <- GeoStatCV(
    predictions = tibble::tibble(
      observed = c(1, 2, 3, 4), predicted = c(1.1, 1.9, NA, 4.2),
      se = c(.2, NA, .2, 0), error = c(.1, -.1, NA, .2),
      std_error = c(.5, NA, NA, NA), fold = 1:4),
    metrics = tibble::tibble(me = NA_real_, rmse = NA_real_, n = 4L,
                             n_used = 3L, n_missing_prediction = 1L),
    engine = "gstat", method = "ok",
    metadata = list(scheme = "spatial_blocks"))
  sub <- gsub("\\s+", " ", gs_plot(cv, "observed_predicted")$labels$subtitle)
  expect_match(sub, "missing/non-finite held-out rows = 1", fixed = TRUE)
  expect_match(sub, "declared not plotted", fixed = TRUE)
  expect_false(grepl("shown as x", sub, fixed = TRUE))
  expect_match(sub, "no usable SE", fixed = TRUE)
  subc <- gsub("\\s+", " ", gs_plot(cv, "calibration")$labels$subtitle)
  expect_match(subc, "rows without usable SE = 3", fixed = TRUE)
  expect_match(subc, "excluded from this summary", fixed = TRUE)
  expect_false(grepl("shown as x", subc, fixed = TRUE))

  emp <- GeoStatVariogram(
    data = tibble::tibble(np = c(50, NA, 60), dist = c(50, 150, 250),
                          gamma = c(.2, .5, NA), dir.hor = 0,
                          dir.ver = 0, id = "pH"),
    backend_data = NULL, response = "pH",
    settings = list(estimator = "matheron"), engine = "gstat")
  pv <- gs_plot(emp, envelope = data.frame(
    dist = c(0, 150, 300), lower = c(0, NA, .5),
    upper = c(.3, .7, 1)))
  subv <- gsub("\\s+", " ", pv$labels$subtitle)
  expect_match(subv, "missing pair count (np) = 1", fixed = TRUE)
  expect_match(subv, "envelope row(s) missing/non-finite", fixed = TRUE)
  expect_false(grepl("shown as x / grey", subv, fixed = TRUE))
  b <- ggplot2::ggplot_build(pv)
  # The np-missing lag is drawn (x at stored gamma), not dropped.
  xs <- unlist(lapply(b$data, function(z) z$x))
  expect_true(any(xs == 150))
})

test_that("domain-invalid values error or carry a distinct status", {
  g <- expand.grid(x = 0:2, y = 0:2)
  g$prediction <- 1:9; g$se <- .2
  g$prob_le_5 <- c(.1, .2, 1.2, rep(.5, 6))
  surf <- GeoStatSurface(data = g, type = "prediction",
                         provenance = list())
  expect_error(gs_plot(surf, "probability", threshold = 5),
               "outside their domain")
  g$se[2] <- -0.5
  surf_se <- GeoStatSurface(data = g, type = "prediction",
                            provenance = list())
  expect_error(gs_plot(surf_se, "se"), "outside their domain")
  g$lower <- 1:9; g$upper <- g$lower + 1; g$upper[3] <- 0
  surf_w <- GeoStatSurface(data = g, type = "prediction",
                           provenance = list())
  expect_error(gs_plot(surf_w, "interval_width"), "lower > upper")
  # Interpretation: distinct status, Inf never enters quantiles.
  g2 <- data.frame(x = 1:5, y = 1:5,
                   prediction = c(1, 2, 3, 4, Inf),
                   se = c(.1, .2, -.3, .4, .5),
                   prob_le_5 = c(.1, .2, .3, 1.4, .5))
  tabs <- gs_table(g2, "interpretation", threshold = 5)
  pred <- tabs[tabs$item == "prediction", ]
  expect_true(is.finite(pred$upper))
  expect_equal(pred$n_missing, 1L)
  expect_match(tabs$status[tabs$item == "se"],
               "invalid_se_values_counted", fixed = TRUE)
  expect_match(tabs$status[tabs$item == "prob_le_5"],
               "invalid_probability", fixed = TRUE)
  # Invalid interval bounds in an uncertainty summary.
  unc <- pv_unc(); unc@data$upper[1] <- 1
  tabu <- gs_table(unc, "interpretation", threshold = 5)
  expect_equal(tabu$status[1], "invalid_interval_lower_gt_upper")
  expect_match(tabu$reading[1], "invalid", fixed = TRUE)
  expect_error(gs_plot(unc), "lower > upper")
})

test_that("compare delta is the declared delta; me/rms_std targets", {
  cmp <- GeoStatCompare(
    table = tibble::tibble(model = c("a", "b", "c"),
                           me = c(-2, 0.1, 0.4),
                           rmse = c(2, 1, 1.05)),
    criterion = "me", metadata = list())
  tab <- gs_table(cmp, "interpretation", delta = 0.5)
  expect_true(all(tab$delta == 0.5))
  expect_match(tab$reading[2], "within the declared delta",
               fixed = TRUE)
  expect_false(grepl("within the declared delta", tab$reading[1],
                     fixed = TRUE))
  expect_match(tab$reading[1], "distance to the best", fixed = TRUE)
  expect_match(tab$reading[1], "optimum is 0", fixed = TRUE)
  tabr <- gs_table(cmp, "interpretation", criterion = "rmse",
                   delta = 0.1, threshold = 1.02)
  expect_true(all(tabr$delta == 0.1))
  expect_match(tabr$reading[3], "within the declared delta",
               fixed = TRUE)
  expect_match(tabr$reading[2], "user-declared threshold",
               fixed = TRUE)
  expect_match(gs_plot(cmp, "me")$labels$subtitle, "Optimum is 0",
               fixed = TRUE)
  # Unknown criterion direction must be declared, not assumed.
  cmp2 <- GeoStatCompare(
    table = tibble::tibble(model = c("a", "b"), score = c(1, 2)),
    criterion = "score", metadata = list())
  expect_error(gs_table(cmp2, "interpretation"), "criterion_direction")
  tab2 <- gs_table(cmp2, "interpretation",
                   criterion_direction = "higher", delta = 0.5)
  expect_match(tab2$reading[2], "best stored candidate", fixed = TRUE)
})

test_that("minors: MCSE, coverage threshold, bootstrap failures, report", {
  tab <- gs_table(pv_unc(), "interpretation")
  expect_equal(tab$mcse, c(0.03, 0.02))
  tabc <- gs_table(pv_cov(), "interpretation", threshold = 0.80)
  expect_equal(tabc$threshold, 0.80)
  expect_match(tabc$reading, "user-declared", fixed = TRUE)
  expect_equal(gs_table(pv_cov(), "interpretation")$threshold, 0.95)

  set.seed(1)
  M <- matrix(stats::rnorm(2 * 50, 5, .5), nrow = 2)
  boot <- GeoStatBootstrap(
    predictions = M, scheme = "spatial_blocks", n = 50L, level = 0.95,
    seed = 1, metadata = list(predictive = FALSE, n_failed = 3L,
                              requested_n = 53L,
                              failure_rate = 3 / 53))
  for (fmt in c("markdown", "html", "csv")) {
    out <- gs_table(boot, "interpretation", format = fmt)
    expect_match(out, "Bootstrap refits failed: 3 of 53", fixed = TRUE)
  }
  # Ambiguous criterion in a report is declared, not denied.
  cmp <- GeoStatCompare(
    table = tibble::tibble(model = c("a", "b"), rmse = c(1, 2),
                           mae = c(.8, 1.5)),
    criterion = character(), metadata = list())
  f <- tempfile(fileext = ".md")
  gs_report(cmp, f)
  z <- paste(readLines(f, warn = FALSE), collapse = "\n")
  expect_match(z, "IS defined for this object class", fixed = TRUE)
  expect_match(z, "criterion", fixed = TRUE)
  expect_false(grepl("No declared-rule interpretation table is defined",
                     z, fixed = TRUE))
})

test_that("minors: Cir warning, boundaries, integer validation, defaults", {
  emp <- GeoStatVariogram(
    data = tibble::tibble(np = c(50, 80), dist = c(50, 150),
                          gamma = c(.2, .5), dir.hor = 0, dir.ver = 0,
                          id = "pH"),
    backend_data = NULL, response = "pH",
    settings = list(estimator = "matheron"), engine = "gstat")
  fit <- GeoStatVariogramFit(
    model = tibble::tibble(model = c("Nug", "Cir"), psill = c(.1, .8),
                           range = c(0, 300), kappa = c(0, .5)),
    backend_fit = NULL, spec = NULL, empirical = emp, engine = "gstat",
    diagnostics = list(status = "ok", sserr = 0.01))
  expect_warning(p <- gs_plot(fit), "fitted curve NOT drawn")
  expect_match(gsub("\\s+", " ", p$labels$subtitle),
               "fitted curve NOT drawn", fixed = TRUE)
  expect_error(gs_plot(fit, "empirical"), "Unsupported")

  unc <- pv_unc()
  unc@data$lower <- c(5, 5); unc@data$upper <- c(6, 5)
  unc@data$median <- c(5.5, 5)
  tab <- gs_table(unc, "interpretation", threshold = 5, delta = 0)
  expect_match(tab$reading[1], "touches", fixed = TRUE)
  expect_false(grepl("crosses", tab$reading[1], fixed = TRUE))
  expect_match(tab$reading[2], "practically equivalent", fixed = TRUE)

  expect_error(gs_table(unc, "interpretation", digits = 2.5),
               "whole number")
  expect_error(gs_table(unc, "interpretation", digits = Inf),
               "whole number")
  expect_error(gs_table(unc, "interpretation", max_rows = 2.5),
               "whole number")
  expect_error(gs_report(unc, tempfile(fileext = ".md"),
                         max_rows = 2.5), "whole number")

  pp <- GeoStatSurface(
    data = data.frame(x = 1:3, y = 1:3, prediction = 1:3, se = .1),
    type = "posterior_predictive", provenance = list())
  expect_match(gs_plot(pp)$labels$title, "Prediction", fixed = TRUE)
  expect_error(gs_plot(pp, variable = "x"), "not a mappable")
  expect_error(gs_plot(pp, variable = "y"), "not a mappable")
})
