# Phase 2 re-verification residual (1.1.0.9003): a stored negative
# interval_width column is domain-invalid however it is selected,
# and invalid SE/width values are counted in the descriptive
# surface interpretation rows, never entering their quantiles.

rv_surf <- function(g)
  GeoStatSurface(data = g, type = "prediction", provenance = list())

test_that("stored negative interval_width errors in plot, any selection", {
  g <- data.frame(x = 1:4, y = 1:4, prediction = 1:4, se = 0.2,
                  lower = c(0, 1, 2, 3), upper = c(2, 3, 4, 5),
                  interval_width = c(2, -1, 2, 2))
  surf <- rv_surf(g)
  expect_error(gs_plot(surf, "interval_width"), "outside their domain")
  expect_error(gs_plot(surf, variable = "interval_width"),
               "outside their domain")
  # Exact column name as `type`, and the `width` alias, are the
  # same stored quantity and carry the same domain.
  g2 <- g; names(g2)[names(g2) == "interval_width"] <- "width"
  surf2 <- rv_surf(g2)
  expect_error(gs_plot(surf2, "width"), "outside their domain")
  expect_error(gs_plot(surf2, variable = "width"),
               "outside their domain")
  # Negative stored width with lower > upper (the -98 scenario).
  g3 <- data.frame(x = 1:2, y = 1:2, prediction = 1:2,
                   lower = c(99, 1), upper = c(1, 3),
                   interval_width = c(-98, 2))
  expect_error(gs_plot(rv_surf(g3), "interval_width"),
               "lower > upper|outside their domain")
  expect_error(gs_plot(rv_surf(g3), variable = "interval_width"),
               "lower > upper|outside their domain")
  # A valid stored width still plots, titled as interval width,
  # with the fill scale starting at 0.
  g$interval_width <- c(2, 1, 2, 2)
  p <- gs_plot(rv_surf(g), "interval_width")
  expect_match(p$labels$title, "Interval width", fixed = TRUE)
  expect_match(gs_plot(rv_surf(g), variable = "interval_width")$labels$title,
               "Interval width", fixed = TRUE)
})

test_that("invalid stored width is a counted status in interpretation", {
  g <- data.frame(x = 1:5, y = 1:5, prediction = 1:5, se = 0.2,
                  interval_width = c(2, -1, 4, NA, 6))
  tab <- gs_table(g, "interpretation")
  w <- tab[tab$item == "interval_width", ]
  expect_equal(nrow(w), 1L)
  expect_equal(w$status, "invalid_interval_width_values_counted")
  expect_match(w$reading, "1 value(s) outside their domain",
               fixed = TRUE)
  expect_equal(w$n_missing, 1L)
  # Quantiles use the valid widths only (2, 4, 6): the negative
  # value is excluded, not treated as missing or as data.
  expect_equal(w$estimate, 4)
  expect_true(w$lower > 0)
  # The `width` alias gets the same counted row.
  g2 <- g; names(g2)[names(g2) == "interval_width"] <- "width"
  tab2 <- gs_table(g2, "interpretation")
  expect_equal(tab2$status[tab2$item == "width"],
               "invalid_interval_width_values_counted")
})

test_that("invalid SE is counted in the descriptive surface row", {
  g <- data.frame(x = 1:4, y = 1:4, prediction = 1:4,
                  se = c(0.1, -0.3, 0.4, 0.5))
  # Without a threshold there is no Gaussian row: the descriptive
  # `se` row itself must count and exclude the invalid value.
  tab <- gs_table(g, "interpretation")
  s <- tab[tab$item == "se", ]
  expect_equal(s$status, "invalid_se_values_counted")
  expect_match(s$reading, "1 value(s) outside their domain",
               fixed = TRUE)
  expect_equal(s$estimate, 0.4)
  expect_true(s$lower > 0)
  # SE aliases carry the same descriptive row and counting.
  for (alias in c("sd", "posterior_sd", "standard_error", "stderr")) {
    ga <- g; names(ga)[names(ga) == "se"] <- alias
    ta <- gs_table(ga, "interpretation")
    sa <- ta[ta$item == alias, ]
    expect_equal(nrow(sa), 1L)
    expect_equal(sa$status, "invalid_se_values_counted")
    expect_equal(sa$estimate, 0.4)
  }
})
