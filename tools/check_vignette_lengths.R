#!/usr/bin/env Rscript
root <- normalizePath(file.path(dirname(commandArgs(trailingOnly = FALSE)[grep("--file=", commandArgs(trailingOnly = FALSE))]), ".."), mustWork = FALSE)
if (!dir.exists(root)) root <- getwd()
vd <- file.path(root, "vignettes")
count_words <- function(path) {
  x <- paste(readLines(path, warn = FALSE, encoding = "UTF-8"), collapse = " ")
  length(regmatches(x, gregexpr("[[:alnum:]_'-]+", x, perl = TRUE))[[1]])
}
main <- file.path(vd, "v00-foundations-to-advanced-tutorial.Rmd")
base <- count_words(main)
focus <- list.files(vd, "^v(0[1-9]|1[0-4]).*\\.Rmd$", full.names = TRUE)
res <- data.frame(file = basename(focus), words = vapply(focus, count_words, integer(1)))
res$ratio <- res$words / base
print(res, row.names = FALSE)
if (any(res$ratio < .50 | res$ratio > .60)) stop("Focused vignette outside 50-60% length policy.")
cat("Integrated words:", base, "\nPASS\n")
