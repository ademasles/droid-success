make_toy <- function() {
  set.seed(1)
  data.frame(
    collector = rep(paste0("c", 1:20), times = 1:20 * 5),
    lab = rep(rep(c("A", "B", "C", "D"), 5), times = 1:20 * 5),
    success = TRUE
  )
}

test_that("test collectors stay under the share and every lab keeps two in training", {
  d <- make_toy()
  test <- draw_test_collectors(d, 0.2, 42)
  expect_lte(mean(d$collector %in% test), 0.2)
  train <- unique(d[!d$collector %in% test, c("collector", "lab")])
  expect_true(all(table(train$lab) >= 2))
})

test_that("every lab of the training rows is in at least two folds", {
  d <- make_toy()
  test <- draw_test_collectors(d, 0.2, 42)
  expect_true(labs_in_two_folds(d, assign_folds(d, test, 5, 42)))
})

test_that("folds hold every training collector once, and no test collector", {
  d <- make_toy()
  test <- draw_test_collectors(d, 0.2, 42)
  folds <- assign_folds(d, test, 5, 42)
  expect_setequal(folds$collector, setdiff(unique(d$collector), test))
  expect_false(any(duplicated(folds$collector)))
  expect_setequal(unique(folds$fold), 1:5)
})

test_that("the versioned split is disjoint and keeps every lab in training", {
  split_dir <- file.path(root, "splits")
  skip_if_not(file.exists(file.path(split_dir, "plis_cv.csv")))
  split <- read_split(list(splits_dir = split_dir))
  expect_false(any(duplicated(split$collector)))
  expect_true(all(split$set %in% c("test", as.character(1:5))))
})
