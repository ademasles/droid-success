# Task T11: ridge, lasso and elastic-net logistic regression (glmnet).
source("R/config.R")
source("R/donnees.R")
source("R/evaluation.R")
library(glmnet)

cfg <- read_config()
set.seed(cfg$seed)
d <- load_data(cfg)
m <- add_split(model_data(d), read_split(cfg))
train <- m[!m$is_test, ]

# Design matrix: 74 quantitative variables + dummies of lab and task_category.
# glmnet standardises the columns itself (standardize = TRUE, the default).
design <- function(data) {
  f <- stats::reformulate(explanatory_vars(data))
  stats::model.matrix(f, data)[, -1]
}
x <- design(train)
y <- as.numeric(train$success)

alphas <- c(ridge = 0, elastic_net = 0.5, lasso = 1)
# Smallest lambda of the grid, as a share of the largest. 1e-4 is the glmnet default here
# (n > p). With it, the minimum of the ridge was the last lambda of the grid: its grid goes
# lower.
ratios <- c(ridge = 1e-8, elastic_net = 1e-4, lasso = 1e-4)
glmnet.control(eps = 1e-10) # without this, glmnet keeps lambda.min.ratio above 1e-6
fits <- lapply(names(alphas), function(n) {
  cv.glmnet(x, y,
    family = "binomial", alpha = alphas[[n]], foldid = train$fold,
    type.measure = "deviance", keep = TRUE, lambda.min.ratio = ratios[[n]]
  )
})
names(fits) <- names(alphas)
glmnet.control(factory = TRUE)
# TRUE if lambda.min is the smallest lambda of the grid (the minimum may then lie beyond).
at_edge <- vapply(fits, function(cv) cv$lambda.min == min(cv$lambda), logical(1))

# Common criterion on the out-of-fold predictions (fit.preval) at lambda.min and lambda.1se.
at_lambda <- function(cv, which) {
  j <- match(cv[[which]], cv$lambda)
  p <- stats::plogis(cv$fit.preval[, j]) # fit.preval is on the logit scale
  c(
    lambda = cv[[which]],
    nonzero = cv$nzero[[j]],
    cv_evaluate(train, p)
  )
}
results <- do.call(rbind, lapply(names(fits), function(n) {
  rbind(
    data.frame(model = n, lambda_rule = "lambda.min", t(at_lambda(fits[[n]], "lambda.min"))),
    data.frame(model = n, lambda_rule = "lambda.1se", t(at_lambda(fits[[n]], "lambda.1se")))
  )
}))

# Reference models on the same folds.
reference <- rbind(
  data.frame(model = "constant", t(cv_evaluate(train, cv_predict(train, constant_model)))),
  data.frame(model = "lab + task", t(cv_evaluate(train, cv_predict(train, function(a, b) {
    stats::predict(stats::glm(success ~ lab + task_category, binomial, a), b,
      type = "response"
    )
  }))))
)

# Cross-entropy on each fold, to compare the models fold by fold. The full logistic
# regression (T10) is refitted here on the same folds for that comparison.
oof <- function(cv, which) stats::plogis(cv$fit.preval[, match(cv[[which]], cv$lambda)])
p_full <- suppressWarnings(cv_predict(train, function(a, b) {
  f <- stats::reformulate(explanatory_vars(d), "success")
  as.numeric(stats::predict(stats::glm(f, binomial, a), b, type = "response"))
}))
p_lasso <- oof(fits$lasso, "lambda.min")
fold_ce <- data.frame(
  fold = sort(unique(train$fold)),
  ridge = cv_by_fold(train, oof(fits$ridge, "lambda.min"))[, "cross_entropy"],
  elastic_net = cv_by_fold(train, oof(fits$elastic_net, "lambda.min"))[, "cross_entropy"],
  lasso = cv_by_fold(train, p_lasso)[, "cross_entropy"],
  lasso_1se = cv_by_fold(train, oof(fits$lasso, "lambda.1se"))[, "cross_entropy"],
  full_logistic = cv_by_fold(train, p_full)[, "cross_entropy"],
  constant = cv_by_fold(train, cv_predict(train, constant_model))[, "cross_entropy"]
)
# Share of predictions below 0.01 or above 0.99 on each fold, without and with penalty.
extreme <- function(p) tapply(p < 0.01 | p > 0.99, train$fold, mean)
extreme_share <- data.frame(
  fold = fold_ce$fold, full_logistic = as.numeric(extreme(p_full)),
  lasso = as.numeric(extreme(p_lasso))
)

# Variables kept by the lasso at lambda.1se, with their coefficients.
lasso_coef <- as.matrix(coef(fits$lasso, s = "lambda.1se"))
lasso_kept <- data.frame(variable = rownames(lasso_coef), coef = lasso_coef[, 1])
lasso_kept <- lasso_kept[lasso_kept$coef != 0 & lasso_kept$variable != "(Intercept)", ]
lasso_kept <- lasso_kept[order(-abs(lasso_kept$coef)), ]

# Without the immobile episodes (they are classified trivially).
mobile <- !train$immobile
p_mobile <- stats::plogis(
  fits$lasso$fit.preval[, match(fits$lasso$lambda.1se, fits$lasso$lambda)]
)
without_immobile <- cv_evaluate(train[mobile, ], p_mobile[mobile])

for (n in names(fits)) fits[[n]]$fit.preval <- NULL
dir.create(cfg$results_dir, showWarnings = FALSE)
saveRDS(list(
  results = results, reference = reference, lasso_kept = lasso_kept,
  without_immobile = without_immobile, n_train = nrow(train), n_columns = ncol(x),
  at_edge = at_edge, fold_ce = fold_ce, extreme_share = extreme_share,
  fits = fits
), file.path(cfg$results_dir, "regularisation.rds"))

dir.create(cfg$figures_dir, showWarnings = FALSE)
png(file.path(cfg$figures_dir, "regularisation_cv.png"), width = 2100, height = 700, res = 200)
par(mfrow = c(1, 3), mar = c(4, 4, 4, 1))
for (n in names(fits)) {
  plot(fits[[n]], main = "")
  title(n, line = 2.5)
}
dev.off()

png(file.path(cfg$figures_dir, "lasso_chemin.png"), width = 1400, height = 900, res = 200)
plot(fits$lasso$glmnet.fit, xvar = "lambda")
abline(v = log(c(fits$lasso$lambda.min, fits$lasso$lambda.1se)), lty = 2)
dev.off()

print(results)
print(reference)
print(head(lasso_kept, 15))
