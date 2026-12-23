# Common evaluation for every model (task T05).
# Main criterion: mean cross-entropy (-loglik / n) on the held-out folds, the loss of the
# penalised logistic regression in the course. Also reported: error rate and AUC (TP4).

clip_prob <- function(p, eps = 1e-15) pmin(pmax(p, eps), 1 - eps)

cross_entropy <- function(y, p) {
  p <- clip_prob(p)
  -mean(y * log(p) + (1 - y) * log(1 - p))
}

error_rate <- function(y, p, threshold = 0.5) {
  mean((p > threshold) != y)
}

# AUC as the probability that a success gets a higher score than a failure (ties count 1/2).
auc <- function(y, p) {
  y <- as.logical(y)
  r <- rank(p)
  n1 <- sum(y)
  n0 <- sum(!y)
  (sum(r[y]) - n1 * (n1 + 1) / 2) / (n1 * n0)
}

evaluate <- function(y, p) {
  y <- as.numeric(y)
  c(cross_entropy = cross_entropy(y, p), error_rate = error_rate(y, p), auc = auc(y, p))
}

# Reads the frozen split: one row per collector, with `set` = "test" or the fold "1".."5".
read_split <- function(cfg = read_config()) {
  test <- readLines(file.path(cfg$splits_dir, "operateurs_test.txt"))
  folds <- utils::read.csv(file.path(cfg$splits_dir, "plis_cv.csv"), stringsAsFactors = FALSE)
  rbind(
    data.frame(collector = test, set = "test"),
    data.frame(collector = folds$collector, set = as.character(folds$fold))
  )
}

# Adds `fold` (1..5, NA for test) and `is_test` to a table from model_data().
add_split <- function(m, split) {
  set <- split$set[match(as.character(m$collector), split$collector)]
  if (anyNA(set)) stop("collectors missing from the split: ", sum(is.na(set)), " rows")
  m$is_test <- set == "test"
  m$fold <- suppressWarnings(as.integer(ifelse(m$is_test, NA, set)))
  m
}

# Out-of-fold predictions on the training rows. `fit_predict(train, valid)` returns the
# predicted probabilities of success for `valid`.
cv_predict <- function(train, fit_predict) {
  p <- rep(NA_real_, nrow(train))
  for (k in sort(unique(train$fold))) {
    valid <- train$fold == k
    p[valid] <- fit_predict(train[!valid, , drop = FALSE], train[valid, , drop = FALSE])
  }
  p
}

# K-fold estimate: the criteria are computed on each held-out fold, then averaged over the
# folds (pooling the folds would mix predictions from different fits; the AUC of the
# constant model would then not be 0.5).
cv_evaluate <- function(train, p) {
  colMeans(cv_by_fold(train, p))
}

# The criteria on each held-out fold: one row per fold, named by the fold.
cv_by_fold <- function(train, p) {
  folds <- sort(unique(train$fold))
  per_fold <- t(vapply(folds, function(k) {
    rows <- train$fold == k
    evaluate(train$success[rows], p[rows])
  }, numeric(3)))
  rownames(per_fold) <- folds
  per_fold
}

# Reference model: the success rate of the training folds.
constant_model <- function(train, valid) rep(mean(train$success), nrow(valid))
