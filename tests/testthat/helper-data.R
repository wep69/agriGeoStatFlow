make_soil <- function() {
  x <- seq(0, 400, length.out = 8)
  y <- seq(0, 300, length.out = 6)
  d <- expand.grid(x = x, y = y)
  d$pH <- 5.4 + 0.0012*d$x - 0.0008*d$y + sin(d$x/130)/8 + cos(d$y/100)/10
  d$elevation_m <- 120 + 0.02*d$x + 0.01*d$y
  sf::st_as_sf(d, coords = c("x","y"), crs = 31985)
}
