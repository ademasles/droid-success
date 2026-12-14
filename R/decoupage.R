# Train/test split and cross-validation folds by collector (task T05).
# Constraint: a model with a lab effect must know every lab it predicts. So every lab keeps
# at least two collectors in training, placed in two different folds; then each lab is
# present in the training part of every cross-validation round.

# Main lab of each collector (a few collectors worked in two labs).
collector_lab <- function(d) {
  tab <- table(as.character(d$collector), as.character(d$lab))
  stats::setNames(colnames(tab)[max.col(tab, ties.method = "first")], rownames(tab))
}

# Collectors are drawn in random order and put in the test set while the test set stays
# under `test_share` of the episodes and every lab keeps two collectors in training.
draw_test_collectors <- function(d, test_share, seed) {
  set.seed(seed)
  lab_of <- collector_lab(d)
  order <- sample(names(lab_of))
  test <- character(0)
  for (col in order) {
    candidate <- c(test, col)
    if (mean(d$collector %in% candidate) > test_share) next
    train_labs <- table(lab_of[!names(lab_of) %in% candidate])
    kept <- train_labs[unique(lab_of)]
    if (anyNA(kept) || any(kept < 2)) next
    test <- candidate
  }
  sort(test)
}

# Training collectors go to `n_folds` folds: largest collector first, into the fold with
# the fewest episodes among the folds that do not hold its lab yet (any fold otherwise).
assign_folds <- function(d, test_collectors, n_folds, seed) {
  set.seed(seed)
  lab_of <- collector_lab(d)
  sizes <- table(as.character(d$collector[!d$collector %in% test_collectors]))
  sizes <- sizes[order(-as.integer(sizes), stats::runif(length(sizes)))]
  totals <- numeric(n_folds)
  labs_in <- replicate(n_folds, character(0), simplify = FALSE)
  fold <- integer(length(sizes))
  for (i in seq_along(sizes)) {
    lab <- lab_of[[names(sizes)[i]]]
    free <- which(!vapply(labs_in, function(l) lab %in% l, logical(1)))
    if (length(free) == 0) free <- seq_len(n_folds)
    k <- free[which.min(totals[free])]
    fold[i] <- k
    totals[k] <- totals[k] + sizes[[i]]
    labs_in[[k]] <- c(labs_in[[k]], lab)
  }
  data.frame(collector = names(sizes), fold = fold)
}

# TRUE if every lab of the training rows appears in at least two folds.
labs_in_two_folds <- function(d, folds) {
  f <- folds$fold[match(as.character(d$collector), folds$collector)]
  per_lab <- tapply(f, as.character(d$lab), function(x) length(unique(stats::na.omit(x))))
  all(per_lab[!is.na(per_lab) & names(per_lab) %in% d$lab[!is.na(f)]] >= 2)
}

split_summary <- function(d, split) {
  set <- split$set[match(as.character(d$collector), split$collector)]
  out <- do.call(rbind, lapply(sort(unique(set)), function(s) {
    rows <- set == s
    data.frame(
      set = s,
      collectors = length(unique(d$collector[rows])),
      episodes = sum(rows),
      share = round(mean(rows), 3),
      success_rate = round(mean(d$success[rows]), 3),
      labs = length(unique(stats::na.omit(d$lab[rows])))
    )
  }))
  rownames(out) <- NULL
  out
}
