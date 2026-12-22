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

glm_meta <- fit_glm(f_meta, train)
glm_full <- fit_glm(f_full, train)
# Aliased coefficients: grip_mean and pos_grip_mean are the same column.
aliased <- names(stats::coef(glm_full))[is.na(stats::coef(glm_full))]

# Forward stepwise selection from lab + task, scope = all the variables. k = 2 gives the
# AIC, k = log(n) the BIC. Seven selections, independent of each other: AIC and BIC on all
# the training rows, then BIC again on each set of four training folds. The fold selections
# give two things: how stable the chosen variables are, and an honest CV error for the BIC
# procedure, since each fold is then predicted by a model chosen without it. The selections
# run in parallel (a PSOCK cluster, which also works on Windows). Each returns the chosen
# terms and the path of the criterion; the two final models are refitted here.
scope <- list(lower = f_meta, upper = f_full)
forward_select <- function(job, train, f_meta, scope) {
  a <- if (is.na(job$fold)) train else train[train$fold != job$fold, ]
  k <- if (job$criterion == "AIC") 2 else log(nrow(a))
  # do.call puts the data itself in the call, so that step() can refit inside a worker.
  start <- do.call(stats::glm, list(f_meta, family = stats::binomial, data = a))
  fit <- stats::step(start, scope = scope, direction = "forward", k = k, trace = 0)
  list(terms = attr(stats::terms(fit), "term.labels"), path = fit$anova)
}
folds <- sort(unique(train$fold))
# The AIC selection goes furthest, so it is listed first and starts first.
jobs <- c(
  list(list(criterion = "AIC", fold = NA), list(criterion = "BIC", fold = NA)),
  lapply(folds, function(k) list(criterion = "BIC", fold = k))
)
t0 <- Sys.time()
# One BLAS thread per worker: with a multithreaded BLAS (OpenBLAS), workers that each start
# several threads compete for the cores and a single glm() can become a hundred times slower.
Sys.setenv(OPENBLAS_NUM_THREADS = "1", OMP_NUM_THREADS = "1")
cl <- parallel::makeCluster(min(length(jobs), max(1, parallel::detectCores() - 1)))
sel <- parallel::parLapplyLB(cl, jobs, forward_select,
  train = train, f_meta = f_meta, scope = scope
)
parallel::stopCluster(cl)
step_minutes <- as.numeric(difftime(Sys.time(), t0, units = "mins"))

step_aic <- fit_glm(stats::reformulate(sel[[1]]$terms, "success"), train)
step_bic <- fit_glm(stats::reformulate(sel[[2]]$terms, "success"), train)
selected <- function(fit) setdiff(attr(stats::terms(fit), "term.labels"), qualitative_vars)
vars_bic <- selected(step_bic)
vars_aic <- selected(step_aic)

# Order in which the BIC selection added the variables (first = largest gain).
bic_path <- data.frame(
  step = seq_len(nrow(sel[[2]]$path)) - 1,
  added = sub("^\\+ ", "", sel[[2]]$path$Step),
  bic = sel[[2]]$path$AIC
)

# Stability: variables chosen by the BIC on each set of four training folds.
fold_terms <- lapply(sel[-(1:2)], `[[`, "terms")
fold_selection <- lapply(fold_terms, setdiff, qualitative_vars)
stability <- table(factor(unlist(fold_selection), levels = qvars))
stability <- sort(stability[stability > 0], decreasing = TRUE)

# Honest CV of the BIC procedure: fold k is predicted by the model selected without it.
p_bic_folds <- rep(NA_real_, nrow(train))
for (i in seq_along(folds)) {
  valid <- train$fold == folds[i]
  f <- stats::reformulate(fold_terms[[i]], "success")
  p_bic_folds[valid] <- stats::predict(fit_glm(f, train[!valid, ]), train[valid, ],
    type = "response"
  )
}

# Common criterion (T05) for every model, on the folds of T05, and the same criterion
# without the immobile episodes, which are easy to classify.
cv_row <- function(nm, n_vars, p) {
  data.frame(
    model = nm, n_trajectory_vars = n_vars, t(cv_evaluate(train, p)),
    t(stats::setNames(
      cv_evaluate(train[!train$immobile, ], p[!train$immobile]),
      paste0(c("cross_entropy", "error_rate", "auc"), "_mobile")
    ))
  )
}
formulas <- list(
  "Constant" = NULL,
  "Laboratoire + tâche" = f_meta,
  "Complet (74 var. + labo + tâche)" = f_full,
  "Sélection BIC" = stats::formula(step_bic),
  "Sélection AIC" = stats::formula(step_aic)
)
n_vars <- c(0, 0, length(qvars) - length(aliased), length(vars_bic), length(vars_aic))
cv <- do.call(rbind, lapply(seq_along(formulas), function(i) {
  f <- formulas[[i]]
  fp <- if (is.null(f)) constant_model else predict_formula(f)
  cv_row(names(formulas)[i], n_vars[i], suppressWarnings(cv_predict(train, fp)))
}))
cv <- rbind(
  cv[1:4, ],
  cv_row(
    "Sélection BIC refaite dans chaque pli", round(mean(lengths(fold_selection))),
    p_bic_folds
  ),
  cv[5, ]
)
rownames(cv) <- NULL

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
