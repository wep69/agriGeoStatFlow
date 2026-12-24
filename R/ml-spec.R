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
#' @param ... Learner options recorded in the specification.
#'   Declared guard options: `preprocess` (function(train, test)
#'   called inside every fold and on the full data for prediction;
#'   preprocessing fitted on all data before validation is leakage
#'   and is not accepted as a pre-transformed input declaration.
#'   Contract validated on every call: data.frame outputs, exact
#'   row counts (no recycling), row order preserved (checked via
#'   an injected `.agri_row_id` column and rownames when retained;
#'   unverifiable if both are dropped), finite predictor columns,
#'   and an unchanged training response -- response transformation
#'   inside preprocess is refused, as predictions would be on the
#'   transformed scale against raw observations with no declared
#'   inverse. Limitation: the function receives the test
#'   predictors, so transductive use of the test distribution
#'   cannot be prevented; a batch-dependence probe is recorded in
#'   the leakage guard and the CV estimand is inductive only if
#'   the function uses training-fold statistics exclusively) and
#'   `allow_coordinate_predictors` (coordinates as predictors --
#'   by name, exact value, correlation/monotone transform of a
#'   coordinate, or exact linear combination of coordinates --
#'   are refused by default: they encode location identity and
#'   inflate spatial validation unless the estimand is
#'   interpolation with AOA control). Response-derived predictors
#'   are likewise refused (Pearson/Spearman/transformed-response
#'   correlation > 0.999, covering monotone log/rank and lightly
#'   noised copies; > 0.99 warns and is recorded). These are
#'   declared checks, not a proof that no leakage exists: a
#'   sufficiently noised/non-monotone derivation cannot be
#'   detected from the training frame alone, and the guard status
#'   says so. Other options pass to ranger.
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
  if (!is.null(dots$preprocess) && !is.function(dots$preprocess))
    .gs_abort("`preprocess` must be a function(train, test) returning list(train=, test=) with the declared predictor columns; it is refit inside every CV fold and on the full data for prediction, never fitted once on all data before validation.", "agrigeostat_error_ml")
  if (!is.null(dots$allow_coordinate_predictors) &&
      (!is.logical(dots$allow_coordinate_predictors) ||
       length(dots$allow_coordinate_predictors) != 1L ||
       is.na(dots$allow_coordinate_predictors)))
    .gs_abort("`allow_coordinate_predictors` must be TRUE or FALSE.", "agrigeostat_error_ml")
  if (!is.null(mtry)) mtry <- as.integer(mtry)
  if (!is.null(min_node_size)) min_node_size <- as.integer(min_node_size)
  MLSpec(mtry=if(is.null(mtry))NULL else mtry,
         min_node_size=if(is.null(min_node_size))NULL else min_node_size,
         num_trees=as.integer(num_trees), quantiles=as.numeric(quantiles),
         importance=as.character(importance), engine="ranger",
         num_threads=as.integer(num_threads), replace=isTRUE(replace),
         sample_fraction=as.numeric(sample_fraction), options=dots)
}
