#' Declare a quantile-random-forest learner
#'
#' @param mtry Number of candidate variables per split. `NULL` uses the ranger default.
#' @param min_node_size Minimum terminal-node size. `NULL` uses the ranger default.
#' @param num_trees Number of trees.
#' @param quantiles Conditional quantiles requested from the fitted QRF.
#' @param importance Variable-importance mode passed to ranger.
#' @param num_threads Number of ranger threads. The default is one for reproducibility.
#' @param replace Sample with replacement when growing trees.
#' @param sample_fraction Fraction of observations sampled per tree.
#' @param ... Reserved learner options recorded in the specification.
#' @return An `MLSpec` object.
#' @export
ml_ranger <- function(mtry = NULL, min_node_size = NULL, num_trees = 1000L,
                      quantiles = c(.05,.5,.95), importance = "permutation",
                      num_threads = 1L, replace = TRUE, sample_fraction = 1, ...) {
  dots <- list(...)
  reserved <- c("mtry", "min.node.size", "num.trees", "quantreg", "importance",
                "num.threads", "replace", "sample.fraction", "dependent.variable.name",
                "data", "seed")
  bad <- intersect(names(dots), reserved)
  if (length(bad)) .gs_abort(paste0("Reserved ranger argument(s) must be declared through the agriGeoStatFlow API: ", paste(bad, collapse=", "), "."), "agrigeostat_error_ml")
  if (!is.null(mtry)) mtry <- as.integer(mtry)
  if (!is.null(min_node_size)) min_node_size <- as.integer(min_node_size)
  MLSpec(mtry=if(is.null(mtry))NULL else mtry,
         min_node_size=if(is.null(min_node_size))NULL else min_node_size,
         num_trees=as.integer(num_trees), quantiles=as.numeric(quantiles),
         importance=as.character(importance), engine="ranger",
         num_threads=as.integer(num_threads), replace=isTRUE(replace),
         sample_fraction=as.numeric(sample_fraction), options=dots)
}
