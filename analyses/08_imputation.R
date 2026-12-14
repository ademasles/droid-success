# Task T13: does the treatment of missing lab and task_category change the lasso?
# Complete cases (main analysis) against a single imputation with mice (course 5).
source("R/config.R")
source("R/donnees.R")
source("R/evaluation.R")
library(glmnet)
library(mice)

cfg <- read_config()
set.seed(cfg$seed)
d <- load_data(cfg)
split <- read_split(cfg)

# Imputation model: lab, task_category and the 10 global trajectory variables. The success
# is left out on purpose: the imputed values are then used in cross-validation, and they
# must not carry information on the response of the held-out episodes.
global <- c(
  "duration_s", "path_len", "mean_speed", "max_speed", "idle_frac", "mean_jerk",
  "grip_changes", "grip_mean", "z_range", "xy_range"
)
to_impute <- d[c("lab", "task_category", global)]
imp <- mice(to_impute, m = 1, maxit = 5, printFlag = FALSE, seed = cfg$seed)
completed <- complete(imp, 1)
d_imp <- d
d_imp$lab <- completed$lab
d_imp$task_category <- completed$task_category
was_complete <- !is.na(d$lab) & !is.na(d$task_category)

# Same rows as the main analysis plus the imputed ones; GuptaLab still left out.
m_imp <- model_data(d_imp, complete_cases = FALSE)
m_imp$was_complete <- was_complete[match(m_imp$ep, d$ep)]
m_imp <- add_split(m_imp, split)
train_imp <- m_imp[!m_imp$is_test, ]

m_cc <- add_split(model_data(d), split)
train_cc <- m_cc[!m_cc$is_test, ]

design <- function(data) {
  stats::model.matrix(stats::reformulate(explanatory_vars(data)), data)[, -1]
}
fit_lasso <- function(train) {
  cv.glmnet(design(train), as.numeric(train$success),
    family = "binomial", alpha = 1, foldid = train$fold, keep = TRUE
  )
}
cv_cc <- fit_lasso(train_cc)
cv_imp <- fit_lasso(train_imp)

oof <- function(cv) stats::plogis(cv$fit.preval[, match(cv$lambda.min, cv$lambda)])
p_imp <- oof(cv_imp)
criteria <- rbind(
  complete_cases = cv_evaluate(train_cc, oof(cv_cc)),
  imputed_all_rows = cv_evaluate(train_imp, p_imp),
  imputed_complete_rows = cv_evaluate(
    train_imp[train_imp$was_complete, ], p_imp[train_imp$was_complete]
  )
)

coefs <- function(cv) {
  b <- as.matrix(coef(cv, s = "lambda.min"))
  stats::setNames(b[, 1], rownames(b))
}
b_cc <- coefs(cv_cc)
b_imp <- coefs(cv_imp)
common <- intersect(names(b_cc), names(b_imp))
quant <- intersect(common, quantitative_vars(d))
comparison <- data.frame(
  variable = quant, complete_cases = b_cc[quant], imputed = b_imp[quant], row.names = NULL
)

# Imputed vs observed distribution of task_category.
task_dist <- rbind(
  observed = prop.table(table(d$task_category)),
  imputed = prop.table(table(completed$task_category[is.na(d$task_category)]))
)

saveRDS(list(
  n_imputed_task = sum(is.na(d$task_category)), n_imputed_lab = sum(is.na(d$lab)),
  n_train = c(complete_cases = nrow(train_cc), imputed = nrow(train_imp)),
  criteria = criteria, comparison = comparison,
  same_sign = mean(sign(comparison$complete_cases) == sign(comparison$imputed)),
  kept = c(
    complete_cases = sum(b_cc[-1] != 0), imputed = sum(b_imp[-1] != 0),
    both = sum(b_cc[quant] != 0 & b_imp[quant] != 0)
  ),
  correlation = stats::cor(comparison$complete_cases, comparison$imputed),
  task_dist = task_dist
), file.path(cfg$results_dir, "imputation.rds"))

print(criteria)
print(readRDS(file.path(cfg$results_dir, "imputation.rds"))[c("kept", "correlation", "same_sign")])
