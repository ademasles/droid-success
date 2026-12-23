# Task T16: evaluation of the candidate models on the test operators, done once.
# Each model is refitted on all the training rows with the settings chosen by cross-validation
# (T08, T10, T11, T14), then scored on the test operators, with and without the immobile
# episodes. The chosen model is written in config.yml (final_model) before this script is
# run: the choice is made on the cross-validation alone, and no model changes afterwards.
source("R/config.R")
source("R/donnees.R")
source("R/evaluation.R")

cfg <- read_config()

evaluate_test <- function(cfg) {
  suppressPackageStartupMessages({
    library(glmnet)
    library(mgcv)
    library(mixOmics)
  })
  set.seed(cfg$seed)
  d <- load_data(cfg)
  m <- add_split(model_data(d), read_split(cfg))
  train <- m[!m$is_test, ]
  test <- m[m$is_test, ]

  fit_glm <- function(f) stats::glm(f, family = binomial, data = train)
  glm_prob <- function(f) as.numeric(stats::predict(fit_glm(f), test, type = "response"))
  design <- function(data) {
    stats::model.matrix(stats::reformulate(explanatory_vars(d)), data)[, -1]
  }
  x_train <- design(train)
  x_test <- design(test)
  stopifnot(identical(colnames(x_train), colnames(x_test)))

  # Logistic regressions of T10, with the formulas chosen there.
  lg <- readRDS(file.path(cfg$results_dir, "logistique.rds"))
  prob <- list(
    "Constant" = rep(mean(train$success), nrow(test)),
    "Laboratoire + tâche" = glm_prob(success ~ lab + task_category),
    "Logistique complète" = suppressWarnings(
      glm_prob(stats::reformulate(explanatory_vars(d), "success"))
    ),
    "Logistique, sélection AIC" = glm_prob(lg$formula_aic),
    "Logistique, sélection BIC" = glm_prob(lg$formula_bic)
  )

  # Penalised regressions of T11: the cv.glmnet fits hold the fit on all the training rows.
  reg <- readRDS(file.path(cfg$results_dir, "regularisation.rds"))
  glmnet_prob <- function(fit, s) {
    stopifnot(identical(colnames(x_test), rownames(fit$glmnet.fit$beta)))
    as.numeric(stats::predict(fit, x_test, s = s, type = "response"))
  }
  prob[["Ridge"]] <- glmnet_prob(reg$fits$ridge, "lambda.min")
  prob[["Elastic-net"]] <- glmnet_prob(reg$fits$elastic_net, "lambda.min")
  prob[["Lasso (lambda.min)"]] <- glmnet_prob(reg$fits$lasso, "lambda.min")
  prob[["Lasso (lambda.1se)"]] <- glmnet_prob(reg$fits$lasso, "lambda.1se")

  # PLS-DA and sPLS-DA of T08: the score is calibrated by a logistic regression on the
  # training rows, as in the cross-validation.
  rd <- readRDS(file.path(cfg$results_dir, "reduction_dimension.rds"))
  outcome <- factor(ifelse(train$success, "success", "failure"), levels = c("failure", "success"))
  pls_prob <- function(fit, h) {
    s_train <- stats::predict(fit, x_train, dist = "max.dist")$predict[, "success", h]
    s_test <- stats::predict(fit, x_test, dist = "max.dist")$predict[, "success", h]
    cal <- stats::glm(y ~ s, family = binomial, data = data.frame(y = train$success, s = s_train))
    as.numeric(stats::predict(cal, data.frame(s = s_test), type = "response"))
  }
  b <- rd$best_s
  prob[[sprintf("PLS-DA (%d comp.)", rd$best_ncomp)]] <- pls_prob(
    plsda(x_train, outcome, ncomp = rd$best_ncomp), rd$best_ncomp
  )
  prob[[sprintf("sPLS-DA (%d comp., %d var.)", b$ncomp, b$keepX)]] <- pls_prob(
    splsda(x_train, outcome, ncomp = 2, keepX = rep(b$keepX, 2)), b$ncomp
  )

  # GAM of T14, fitted on all the training rows.
  gm <- readRDS(file.path(cfg$results_dir, "gam.rds"))
  prob[["GAM"]] <- as.numeric(stats::predict(gm$gam_smooth, test, type = "response"))

  mobile <- !test$immobile
  results <- do.call(rbind, lapply(names(prob), function(nm) {
    p <- prob[[nm]]
    data.frame(
      model = nm, t(evaluate(test$success, p)),
      t(stats::setNames(
        evaluate(test$success[mobile], p[mobile]),
        paste0(c("cross_entropy", "error_rate", "auc"), "_mobile")
      ))
    )
  }))
  rownames(results) <- NULL

  saveRDS(list(
    final_model = cfg$final_model, results = results,
    n_test = nrow(test), n_test_collectors = length(unique(test$collector)),
    n_test_immobile = sum(test$immobile), success_rate_test = mean(test$success)
  ), file.path(cfg$results_dir, "test.rds"))
  print(results)
}

if (is.null(cfg$final_model)) {
  message("T16 not run: write the chosen model in config.yml (final_model) first.")
} else {
  evaluate_test(cfg)
}
