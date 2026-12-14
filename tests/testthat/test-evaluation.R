test_that("cross-entropy, error rate and AUC give known values", {
  y <- c(1, 1, 0, 0)
  p <- c(0.9, 0.6, 0.4, 0.2)
  expect_equal(cross_entropy(y, p), -mean(log(c(0.9, 0.6, 0.6, 0.8))))
  expect_equal(error_rate(y, p), 0)
  expect_equal(auc(y, p), 1)
  expect_equal(auc(c(1, 0), c(0.5, 0.5)), 0.5)
  expect_equal(auc(c(1, 1, 0, 0), c(0.2, 0.9, 0.5, 0.1)), 0.75)
})

test_that("cross-entropy stays finite when a probability is 0 or 1", {
  expect_true(is.finite(cross_entropy(c(1, 0), c(0, 1))))
})

test_that("cross-validation predicts every training row once", {
  train <- data.frame(success = rep(c(TRUE, FALSE), 10), fold = rep(1:5, 4))
  p <- cv_predict(train, constant_model)
  expect_false(anyNA(p))
  expect_equal(p[train$fold == 1], rep(0.5, 4))
})

test_that("the constant model has an AUC of 0.5 in cross-validation", {
  set.seed(2)
  train <- data.frame(success = runif(100) < 0.8, fold = rep(1:5, 20))
  res <- cv_evaluate(train, cv_predict(train, constant_model))
  expect_equal(unname(res["auc"]), 0.5)
})
