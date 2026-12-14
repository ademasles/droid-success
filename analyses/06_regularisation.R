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
fits <- lapply(alphas, function(a) {
  cv.glmnet(x, y,
    family = "binomial", alpha = a, foldid = train$fold,
    type.measure = "deviance", keep = TRUE
  )
})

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
