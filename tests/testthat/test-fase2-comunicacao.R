# Phase 2: communication draws stored uncertainty, labelled by
# source/level; NA is explicit; interpretation follows a declared
# rule; nothing truncates silently.

fase2_surface <- function() {
  g <- expand.grid(x = seq(0, 100, by = 25), y = seq(0, 100, by = 25))
  # SE first on purpose: column order must never choose the variable.
  g$se <- 0.2 + g$x / 500
  g$prediction <- 5 + g$x / 100 - g$y / 200
  g$prob_le_5.5 <- stats::plogis((5.5 - g$prediction) / g$se)
  g$prob_le_6 <- stats::plogis((6 - g$prediction) / g$se)
  g$prediction[3] <- NA_real_
  GeoStatSurface(data = g, type = "prediction",
                 provenance = list(engine = "gstat", method = "ok",
                                   units = "pH"))
}

test_that("map variable is explicit, never column order, NA counted", {
  surf <- fase2_surface()
  p <- gs_plot(surf, "prediction")
  expect_identical(p$data$value, surf@data$prediction)
  expect_match(p$labels$subtitle, "missing/non-finite values = 1",
               fixed = TRUE)
  expect_match(p$labels$subtitle, "ok / gstat", fixed = TRUE)
  b <- ggplot2::ggplot_build(p)
  # NA overlay layer: exactly the missing cell, shape 4 (x marker).
  na_layer <- b$data[[length(b$data)]]
  expect_equal(nrow(na_layer), 1L)
  expect_true(all(na_layer$shape == 4))
  expect_equal(na_layer$x, surf@data$x[3])
  expect_equal(na_layer$y, surf@data$y[3])

  p_se <- gs_plot(surf, "se")
  expect_identical(p_se$data$value, surf@data$se)
  expect_match(p_se$labels$title, "Standard error", fixed = TRUE)

  p_prob <- gs_plot(surf, "probability", threshold = 5.5)
  expect_identical(p_prob$data$value, surf@data$prob_le_5.5)
  fill_scale <- Filter(function(s) "fill" %in% s$aesthetics,
                       p_prob$scales$scales)[[1]]
  expect_equal(fill_scale$limits, c(0, 1))

  # Ambiguity and nonsense are errors, never silent choices.
  expect_error(gs_plot(surf, "probability"), "Ambiguous")
  expect_error(gs_plot(surf, "nonsense"), "Unsupported")
  expect_error(gs_plot(surf, "prediction", bogus = 1), "Unknown")
  amb <- GeoStatSurface(
    data = data.frame(x = 1:3, y = 1:3, a = 1:3, b = 4:6),
    type = "prediction", provenance = list())
  expect_error(gs_plot(amb), "Ambiguous map variable")
  p_var <- gs_plot(amb, variable = "b")
  expect_identical(p_var$data$value, c(4, 5, 6))
})

test_that("CV plots draw stored intervals and calibration faithfully", {
  cv <- GeoStatCV(
    predictions = tibble::tibble(
      observed = c(1, 2, 3, 4), predicted = c(1.1, 1.9, NA, 4.2),
      se = c(.2, .3, .2, .4), error = c(.1, -.1, NA, .2),
      std_error = c(.5, -.3333, NA, .5), fold = 1:4),
    metrics = tibble::tibble(me = NA_real_, rmse = NA_real_,
                             n = 4L, n_used = 3L,
                             n_missing_prediction = 1L),
    engine = "gstat", method = "ok",
    metadata = list(scheme = "spatial_blocks"))
  z <- stats::qnorm(0.975)
  p <- gs_plot(cv, "observed_predicted")
  b <- ggplot2::ggplot_build(p)
  bars <- b$data[[1]]
  expect_equal(bars$ymin, cv@predictions$predicted - z * cv@predictions$se)
  expect_equal(bars$ymax, cv@predictions$predicted + z * cv@predictions$se)
  expect_match(p$labels$subtitle, "95% interval", fixed = TRUE)
  expect_match(p$labels$subtitle, "missing/non-finite held-out rows = 1",
               fixed = TRUE)
  # Common equal limits on both axes.
  expect_equal(b$layout$panel_params[[1]]$x.range,
               b$layout$panel_params[[1]]$y.range)

  pr <- gs_plot(cv, "residuals")
  br <- ggplot2::ggplot_build(pr)
  expect_equal(br$data[[1]]$ymin, -z * cv@predictions$se)
  expect_equal(br$data[[1]]$ymax, z * cv@predictions$se)

  pc <- gs_plot(cv, "calibration")
  bc <- ggplot2::ggplot_build(pc)
  line <- bc$data[[2]]
  ok <- is.finite(cv@predictions$predicted)
  expected <- vapply(seq(0.1, 0.95, by = 0.05), function(lv)
    mean(abs(cv@predictions$predicted[ok] -
               cv@predictions$observed[ok]) <=
           stats::qnorm(1 - (1 - lv) / 2) * cv@predictions$se[ok]),
    numeric(1))
  expect_equal(line$y, expected)
  expect_error(gs_plot(cv, "bogus"), "Unsupported")
})

test_that("variogram plot: npairs size, fitted curve, envelope, status", {
  emp <- GeoStatVariogram(
    data = tibble::tibble(np = c(50, 80, 60, 40),
                          dist = c(50, 150, 250, 350),
                          gamma = c(.2, .5, .7, NA),
                          dir.hor = 0, dir.ver = 0, id = "pH"),
    backend_data = NULL, response = "pH",
    settings = list(estimator = "matheron"), engine = "gstat")
  fit <- GeoStatVariogramFit(
    model = tibble::tibble(model = c("Nug", "Sph"),
                           psill = c(.1, .8), range = c(0, 300),
                           kappa = c(0, .5)),
    backend_fit = NULL, spec = NULL, empirical = emp, engine = "gstat",
    diagnostics = list(status = "ok", sserr = 0.01))
  p <- gs_plot(fit)
  b <- ggplot2::ggplot_build(p)
  # Fitted line layer fidelity against the stored Nug+Sph parameters.
  line <- b$data[[1]]
  u <- pmin(line$x / 300, 1)
  expected <- ifelse(line$x > 0, 0.1, 0) + 0.8 * (1.5 * u - 0.5 * u^3)
  expect_equal(line$y, expected, tolerance = 1e-10)
  expect_match(p$labels$subtitle, "fit status: ok", fixed = TRUE)
  expect_match(p$labels$subtitle, "No simulation envelope stored",
               fixed = TRUE)
  expect_match(p$labels$subtitle, "missing/non-finite lags = 1",
               fixed = TRUE)

  env <- data.frame(dist = c(0, 200, 400), lower = c(0, .3, .6),
                    upper = c(.2, .8, 1.0))
  pe <- gs_plot(fit, envelope = env)
  be <- ggplot2::ggplot_build(pe)
  ribbon <- be$data[[1]]
  expect_equal(ribbon$ymin, env$lower)
  expect_equal(ribbon$ymax, env$upper)
  expect_error(gs_plot(fit, "nonsense"), "Unsupported")
})

test_that("interpretation boundaries follow the declared rule", {
  unc <- GeoStatUncertainty(
    data = tibble::tibble(
      mean = c(5, 6, 7, 5.5), sd = .3,
      lower = c(4.4, 5.6, 6.0, 5.3), median = c(5, 6, 7, 5.5),
      upper = c(5.5, 6.4, 8.0, 5.7),
      mcse_mean = .01, mcse_lower = .02, mcse_upper = .03,
      n_rep = 200L, n_missing_rep = 0L),
    source = "conditional_simulation", type = "interval",
    level = 0.95, metadata = list())
  tab <- gs_table(unc, "interpretation", threshold = 5.5, delta = 0.2)
  expect_equal(tab$estimate, c(5, 6, 7, 5.5))
  expect_equal(tab$mcse, rep(0.03, 4))
  expect_true(all(tab$n == 200L))
  # upper == threshold: whole interval at/below (boundary inclusive).
  expect_match(tab$reading[1], "at or below", fixed = TRUE)
  # lower > threshold: whole interval above.
  expect_match(tab$reading[2], "above the declared threshold",
               fixed = TRUE)
  expect_match(tab$reading[3], "above the declared threshold",
               fixed = TRUE)
  # Interval inside threshold +/- delta: practical equivalence.
  expect_match(tab$reading[4], "practically equivalent", fixed = TRUE)
  expect_true(all(grepl("non-causal", tab$reading, fixed = TRUE)))
  expect_match(attr(tab, "rule"), "Declared rule", fixed = TRUE)
  # No threshold declared -> no verdict invented.
  tab0 <- gs_table(unc, "interpretation")
  expect_true(all(grepl("no threshold declared", tab0$reading,
                        fixed = TRUE)))
  # Crossing interval is inconclusive.
  unc2 <- unc
  unc2@data$lower[1] <- 5.0; unc2@data$upper[1] <- 6.0
  tab2 <- gs_table(unc2, "interpretation", threshold = 5.5)
  expect_match(tab2$reading[1], "inconclusive", fixed = TRUE)
})

test_that("interpretation for simulation/bootstrap/CV/compare/surface", {
  set.seed(1)
  M <- matrix(stats::rnorm(3 * 400, mean = rep(c(5, 6, 7), 400),
                           sd = 0.5), nrow = 3)
  sim <- GeoStatSimulation(data = M, nsim = 400L, conditional = TRUE,
                           engine = "gstat", seed = 1,
                           support = "points", provenance = list())
  tab <- gs_table(sim, "interpretation", threshold = 5.5)
  expect_equal(tab$probability,
               apply(M, 1, function(z) mean(z <= 5.5)))
  expect_true(all(is.finite(tab$mcse)))
  expect_true(all(tab$n == 400L))

  boot <- GeoStatBootstrap(
    predictions = M, scheme = "spatial_blocks", n = 400L,
    level = 0.95, seed = 1,
    metadata = list(predictive = FALSE, n_failed = 2L,
                    requested_n = 402L, failure_rate = 2 / 402))
  tabb <- gs_table(boot, "interpretation", threshold = 5.5)
  expect_true(all(tabb$status == "sensitivity_not_predictive"))
  expect_equal(attr(tabb, "failures")$n_failed, 2L)

  cmp <- GeoStatCompare(
    table = tibble::tibble(model = c("a", "b", "c"),
                           rmse = c(1, NA, 1.05)),
    criterion = "rmse", metadata = list())
  tabc <- gs_table(cmp, "interpretation", delta = 0.1)
  expect_equal(tabc$status, c("ok", "criterion_na", "ok"))
  expect_match(tabc$reading[3], "within the declared delta",
               fixed = TRUE)
  p <- gs_plot(cmp)
  expect_match(p$labels$subtitle, "missing/non-finite candidates = 1",
               fixed = TRUE)
  expect_match(p$labels$subtitle, "Lower is better", fixed = TRUE)

  surf <- fase2_surface()
  tabs <- gs_table(surf, "interpretation", threshold = 5.5)
  gauss <- tabs[tabs$item == "gaussian_prob_le_threshold", ]
  ok <- is.finite(surf@data$prediction)
  pr <- stats::pnorm(5.5, surf@data$prediction[ok], surf@data$se[ok])
  expect_equal(gauss$probability, stats::median(pr))
  expect_equal(gauss$n_missing, 1L)
  expect_true(all(tabs$status %in%
                    c("spatial_distribution_not_interval",
                      "model_assumption_declared")))
})

test_that("tables never truncate silently; formats escape and scale", {
  unc <- GeoStatUncertainty(
    data = tibble::tibble(mean = 1:5, sd = .1, lower = 1:5 - .2,
                          median = 1:5, upper = 1:5 + .2,
                          mcse_mean = .01, mcse_lower = .01,
                          mcse_upper = .01, n_rep = 100L,
                          n_missing_rep = 0L),
    source = "conditional_simulation", type = "interval",
    level = 0.95, metadata = list())
  full <- gs_table(unc, "interpretation")
  expect_equal(nrow(full), 5L)
  md <- gs_table(unc, "interpretation", format = "markdown",
                 max_rows = 2)
  expect_match(md, "showing 2 of 5 rows; 3 omitted", fixed = TRUE)
  expect_equal(attr(md, "truncation")$omitted, 3L)
  csv <- gs_table(unc, "interpretation", format = "csv", max_rows = 2)
  expect_match(csv, "# Truncated as declared", fixed = TRUE)
  df2 <- gs_table(unc, "interpretation", max_rows = 2)
  expect_equal(nrow(df2), 2L)
  expect_equal(attr(df2, "truncation")$total, 5L)
  # Default data.frame return stays identical to the stored table.
  cv <- GeoStatCV(
    predictions = tibble::tibble(observed = 1, predicted = 1.1,
                                 se = .1, error = .1, std_error = 1),
    metrics = tibble::tibble(me = 0, rmse = .1),
    engine = "gstat", method = "ok", metadata = list())
  expect_identical(gs_table(cv, "metrics"), as.data.frame(cv@metrics))
  expect_error(gs_table(cv, "bogus"), "Available:")
  expect_error(gs_table(cv, "metrics", bogus = 1), "Unknown")

  edge <- gs_table(data.frame(a = c(1e-7, 123456789, NA, Inf),
                              b = c("x|y", "a\nb", "<t>", "ok")),
                   "data", "markdown")
  expect_match(edge, "1.00e-07", fixed = TRUE)
  expect_match(edge, "x\\|y", fixed = TRUE)
  expect_match(edge, "a<br>b", fixed = TRUE)
  expect_match(edge, "&lt;t&gt;", fixed = TRUE)
})

test_that("report carries metadata, counts, interpretation, truncation", {
  unc <- GeoStatUncertainty(
    data = tibble::tibble(mean = 1:5, sd = .1, lower = 1:5 - .2,
                          median = 1:5, upper = 1:5 + .2,
                          mcse_mean = .01, mcse_lower = .01,
                          mcse_upper = .01, n_rep = 100L,
                          n_missing_rep = 0L),
    source = "conditional_simulation", type = "interval",
    level = 0.95, metadata = list())
  f <- tempfile(fileext = ".md")
  gs_report(unc, f, max_rows = 2, threshold = 3)
  z <- paste(readLines(f, warn = FALSE), collapse = "\n")
  expect_match(z, "conditional_simulation", fixed = TRUE)
  expect_match(z, "Level: 95%", fixed = TRUE)
  expect_match(z, "showing 2 of 5 rows; 3 omitted", fixed = TRUE)
  expect_match(z, "Interpretation (declared rule)", fixed = TRUE)
  expect_match(z, "non-causal", fixed = TRUE)
  expect_match(z, "<!-- TODO:", fixed = TRUE)
  # No invented figure.
  expect_false(grepl("![", z, fixed = TRUE))
  expect_match(z, "none is embedded or referenced", fixed = TRUE)
  expect_error(gs_report(unc, tempfile(fileext = ".md"), bogus = 1),
               "Unknown")
})
