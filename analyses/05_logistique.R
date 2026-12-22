# Task T10: logistic regression and model selection (AIC, BIC, cross-validation by collector).
# Training rows only; the test set is not opened here.
source("R/config.R")
source("R/donnees.R")
source("R/evaluation.R")

cfg <- read_config()
set.seed(cfg$seed)
d <- load_data(cfg)
m <- add_split(model_data(d), read_split(cfg))
train <- m[!m$is_test, ]
qvars <- quantitative_vars(d)
n <- nrow(train)

# Nested models: constant, lab and task only, then all the trajectory variables.
f_const <- success ~ 1
f_meta <- success ~ lab + task_category
f_full <- stats::reformulate(explanatory_vars(d), "success")

fit_glm <- function(f, data) stats::glm(f, family = binomial, data = data)
predict_formula <- function(f) {
  function(a, b) as.numeric(stats::predict(fit_glm(f, a), b, type = "response"))
}

# step() refits by re-evaluating the call: the starting fits name `train` and `a` directly.
glm_meta <- stats::glm(f_meta, family = binomial, data = train)
glm_full <- fit_glm(f_full, train)
# Aliased coefficients: grip_mean and pos_grip_mean are the same column.
aliased <- names(stats::coef(glm_full))[is.na(stats::coef(glm_full))]

# Forward stepwise selection from lab + task, scope = all the variables. k = 2 gives the
# AIC, k = log(n) the BIC. Selection is done once on all the training rows; the chosen
# formula is then refitted on each cross-validation round. Selecting again inside each
# round would cost 5 more selections; the CV error of the selected models is therefore
# slightly optimistic, which the report says.
scope <- list(lower = f_meta, upper = f_full)
t0 <- Sys.time()
step_bic <- stats::step(glm_meta, scope = scope, direction = "forward", k = log(n), trace = 0)
step_aic <- stats::step(glm_meta, scope = scope, direction = "forward", k = 2, trace = 0)
step_minutes <- as.numeric(difftime(Sys.time(), t0, units = "mins"))

selected <- function(fit) setdiff(attr(stats::terms(fit), "term.labels"), qualitative_vars)
vars_bic <- selected(step_bic)
vars_aic <- selected(step_aic)

# Order in which the BIC selection added the variables (first = largest gain).
bic_path <- data.frame(
  step = seq_len(nrow(step_bic$anova)) - 1,
  added = sub("^\\+ ", "", step_bic$anova$Step),
  bic = step_bic$anova$AIC
)

# Stability: the BIC selection is run again on each set of four training folds.
fold_selection <- lapply(sort(unique(train$fold)), function(k) {
  a <- train[train$fold != k, ]
  # do.call puts the data itself in the call, so that step() can refit inside lapply().
  start <- do.call(stats::glm, list(f_meta, family = binomial, data = a))
  fit <- stats::step(start, scope = scope, direction = "forward", k = log(nrow(a)), trace = 0)
  selected(fit)
})
stability <- table(factor(unlist(fold_selection), levels = qvars))
stability <- sort(stability[stability > 0], decreasing = TRUE)

# Common criterion (T05) for every model, on the folds of T05.
formulas <- list(
  "Constant" = NULL,
  "Laboratoire + tâche" = f_meta,
  "Complet (74 var. + labo + tâche)" = f_full,
  "Sélection BIC" = stats::formula(step_bic),
  "Sélection AIC" = stats::formula(step_aic)
)
cv <- do.call(rbind, lapply(names(formulas), function(nm) {
  fp <- if (is.null(formulas[[nm]])) constant_model else predict_formula(formulas[[nm]])
  p <- suppressWarnings(cv_predict(train, fp))
  data.frame(
    model = nm,
    n_trajectory_vars = switch(nm,
      "Constant" = 0,
      "Laboratoire + tâche" = 0,
      "Complet (74 var. + labo + tâche)" = length(qvars) - length(aliased),
      "Sélection BIC" = length(vars_bic),
      "Sélection AIC" = length(vars_aic)
    ),
    t(cv_evaluate(train, p)),
    # Same criterion without the immobile episodes, which are classified trivially.
    t(stats::setNames(
      cv_evaluate(train[!train$immobile, ], p[!train$immobile]),
      paste0(c("cross_entropy", "error_rate", "auc"), "_mobile")
    ))
  )
}))

info <- data.frame(
  model = c("Constant", "Laboratoire + tâche", "Complet", "Sélection BIC", "Sélection AIC"),
  aic = c(
    AIC(fit_glm(f_const, train)), AIC(glm_meta), AIC(glm_full), AIC(step_bic), AIC(step_aic)
  ),
  bic = c(
    BIC(fit_glm(f_const, train)), BIC(glm_meta), BIC(glm_full), BIC(step_bic), BIC(step_aic)
  )
)

# Coefficients of the BIC model for the trajectory variables, per standard deviation of the
# variable (odds ratio for +1 sd), to read the direction and size of the effects.
co <- summary(step_bic)$coefficients
co <- co[rownames(co) %in% vars_bic, , drop = FALSE]
sds <- vapply(rownames(co), function(v) stats::sd(train[[v]]), numeric(1))
bic_effects <- data.frame(
  variable = rownames(co), coef = co[, 1], se = co[, 2], p_value = co[, 4],
  odds_ratio_per_sd = exp(co[, 1] * sds), row.names = NULL
)
bic_effects <- bic_effects[order(-abs(log(bic_effects$odds_ratio_per_sd))), ]

# Likelihood-ratio test: do the trajectory variables add to lab + task? The test uses the
# full model, fixed in advance: the BIC model is chosen on these same rows, so a test
# against it would use the data twice and its p-value would not be valid.
lrt <- stats::anova(glm_meta, glm_full, test = "LRT")

dir.create(cfg$results_dir, showWarnings = FALSE)
saveRDS(list(
  n_train = n, aliased = aliased, step_minutes = step_minutes,
  vars_bic = vars_bic, vars_aic = vars_aic, bic_path = bic_path,
  fold_selection = fold_selection, stability = stability,
  cv = cv, info = info, bic_effects = bic_effects,
  lrt_p = lrt$`Pr(>Chi)`[2], lrt_df = lrt$Df[2],
  comparison = cv[, c("model", "cross_entropy", "error_rate", "auc")],
  formula_bic = stats::formula(step_bic), formula_aic = stats::formula(step_aic)
), file.path(cfg$results_dir, "logistique.rds"))

print(cv)
print(info)
print(bic_path)
print(bic_effects)
print(stability)
cat("AIC keeps", length(vars_aic), "variables; BIC keeps", length(vars_bic), "\n")
