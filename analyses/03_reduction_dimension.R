# Task T08: dimension reduction. Normed PCA of the 74 trajectory variables, then PLS-DA and
# sparse PLS-DA (mixOmics) as classifiers, evaluated on the folds of T05. Training rows only.
source("R/config.R")
source("R/donnees.R")
source("R/evaluation.R")
suppressPackageStartupMessages(library(mixOmics))

cfg <- read_config()
set.seed(cfg$seed)
d <- load_data(cfg)
m <- add_split(model_data(d), read_split(cfg))
train <- m[!m$is_test, ]
qvars <- quantitative_vars(d)
outcome <- factor(ifelse(train$success, "success", "failure"), levels = c("failure", "success"))

# ---- Normed PCA of the 74 trajectory variables -------------------------------------------
# grip_mean and pos_grip_mean are the same column: the PCA keeps both, it changes nothing
# but the weight of that variable; we keep the 74 variables of the project sheet.
pca <- stats::prcomp(train[qvars], center = TRUE, scale. = TRUE)
eig <- pca$sdev^2
inertia <- eig / sum(eig)
n_kaiser <- sum(eig > 1)
n_80 <- which(cumsum(inertia) >= 0.8)[1]
cor_circle <- pca$rotation[, 1:2] %*% diag(pca$sdev[1:2]) # correlations with PC1 and PC2
colnames(cor_circle) <- c("PC1", "PC2")

# Do success and failure separate on the first components? Mean score by outcome, in units
# of the component's standard deviation, and AUC of each component taken alone.
pc_sep <- t(vapply(1:5, function(k) {
  s <- pca$x[, k]
  c(
    std_diff = (mean(s[train$success]) - mean(s[!train$success])) / stats::sd(s),
    auc = max(auc(train$success, s), 1 - auc(train$success, s))
  )
}, numeric(2)))
rownames(pc_sep) <- paste0("PC", 1:5)

# ---- PLS-DA and sPLS-DA ----------------------------------------------------------------
# Same variables as the other models (model_data()): 74 quantitative variables and the
# dummies of lab and task category. mixOmics centres and scales the columns.
design <- function(data) {
  stats::model.matrix(stats::reformulate(explanatory_vars(d)), data)[, -1]
}
x <- design(train)
# At 20 components the CV error was still falling: the grid goes further.
max_comp <- 50

# PLS-DA gives a score (the predicted value of the "success" dummy), not a probability. To use
# the common criterion (cross-entropy), the score is turned into a probability by a logistic
# regression of the outcome on the score, fitted on the training folds only.
calibrate <- function(score_train, y_train, score_valid) {
  fit <- stats::glm(y ~ s, family = binomial, data = data.frame(y = y_train, s = score_train))
  as.numeric(stats::predict(fit, data.frame(s = score_valid), type = "response"))
}

# Out-of-fold predictions for every number of components 1..ncomp, for one fit function.
# Returns a list: calibrated probabilities and max.dist classes, one column per component.
cv_plsda <- function(fit_fun, ncomp) {
  prob <- matrix(NA_real_, nrow(train), ncomp)
  cls <- matrix(NA_character_, nrow(train), ncomp)
  for (k in sort(unique(train$fold))) {
    valid <- train$fold == k
    fit <- fit_fun(x[!valid, ], outcome[!valid])
    # Only max.dist: the Mahalanobis distance, computed by default, is very slow.
    pr_train <- stats::predict(fit, x[!valid, ], dist = "max.dist")
    pr_valid <- stats::predict(fit, x[valid, ], dist = "max.dist")
    for (h in seq_len(ncomp)) {
      prob[valid, h] <- calibrate(
        pr_train$predict[, "success", h], train$success[!valid],
        pr_valid$predict[, "success", h]
      )
      cls[valid, h] <- pr_valid$class$max.dist[, h]
    }
  }
  list(prob = prob, class = cls)
}

# Common criterion per number of components, plus the error of the max.dist rule.
summarise_cv <- function(cv, label) {
  do.call(rbind, lapply(seq_len(ncol(cv$prob)), function(h) {
    err_max_dist <- mean(vapply(sort(unique(train$fold)), function(k) {
      rows <- train$fold == k
      mean(cv$class[rows, h] != as.character(outcome[rows]))
    }, numeric(1)))
    data.frame(
      model = label, ncomp = h, t(cv_evaluate(train, cv$prob[, h])),
      error_max_dist = err_max_dist
    )
  }))
}

cv_pls <- cv_plsda(function(a, b) plsda(a, b, ncomp = max_comp), max_comp)
plsda_cv <- summarise_cv(cv_pls, "PLS-DA")
best_ncomp <- plsda_cv$ncomp[which.min(plsda_cv$cross_entropy)]
# Cross-entropy of each fold (rows) for each number of components (columns).
plsda_fold_ce <- vapply(seq_len(max_comp), function(h) {
  cv_by_fold(train, cv_pls$prob[, h])[, "cross_entropy"]
}, numeric(length(unique(train$fold))))

# sPLS-DA: two components, same number of variables kept on each, chosen by cross-validation
# on the folds of T05. The grid starts at 1 variable: with 5 as its lowest value, the
# smallest model was the best one.
keep_grid <- c(1, 2, 3, 5, 10, 20, 40)
splsda_cv <- do.call(rbind, lapply(keep_grid, function(kx) {
  cv <- cv_plsda(function(a, b) splsda(a, b, ncomp = 2, keepX = c(kx, kx)), 2)
  out <- summarise_cv(cv, "sPLS-DA")
  out$keepX <- kx
  out
}))
best_s <- splsda_cv[which.min(splsda_cv$cross_entropy), ]

# Final fits on all the training rows, for the figures and the variables kept.
plsda_fit <- plsda(x, outcome, ncomp = max(2, best_ncomp))
splsda_fit <- splsda(x, outcome, ncomp = 2, keepX = rep(best_s$keepX, 2))
splsda_kept <- lapply(1:2, function(h) {
  ld <- splsda_fit$loadings$X[, h]
  ld <- ld[ld != 0]
  data.frame(variable = names(ld), loading = ld, row.names = NULL)[order(-abs(ld)), ]
})
plsda_load1 <- sort(plsda_fit$loadings$X[, 1], decreasing = TRUE)

dir.create(cfg$results_dir, showWarnings = FALSE)
saveRDS(list(
  n_train = nrow(train), n_vars = length(qvars), n_columns = ncol(x),
  max_comp = max_comp, keep_grid = keep_grid,
  eig = eig, inertia = inertia, n_kaiser = n_kaiser, n_80 = n_80,
  cor_circle = cor_circle, pc_sep = pc_sep,
  plsda_cv = plsda_cv, best_ncomp = best_ncomp, plsda_fold_ce = plsda_fold_ce,
  splsda_cv = splsda_cv, best_s = best_s, splsda_kept = splsda_kept,
  plsda_load1 = plsda_load1,
  # One row per model for the comparison table of T16.
  comparison = rbind(
    data.frame(
      model = sprintf("PLS-DA (%d comp.)", best_ncomp),
      plsda_cv[plsda_cv$ncomp == best_ncomp, c("cross_entropy", "error_rate", "auc")]
    ),
    data.frame(
      model = sprintf("sPLS-DA (%d comp., %d var.)", best_s$ncomp, best_s$keepX),
      best_s[, c("cross_entropy", "error_rate", "auc")]
    )
  ),
  plsda_loadings = plsda_fit$loadings$X, splsda_loadings = splsda_fit$loadings$X
), file.path(cfg$results_dir, "reduction_dimension.rds"))

# ---- Figures ---------------------------------------------------------------------------
dir.create(cfg$figures_dir, showWarnings = FALSE)
png(file.path(cfg$figures_dir, "acp.png"), width = 2400, height = 800, res = 200)
par(mfrow = c(1, 3), mar = c(4, 4, 2, 1))
barplot(100 * inertia[1:15],
  names.arg = 1:15, xlab = "Composante", ylab = "Inertie (%)",
  main = "Éboulis", col = "grey70"
)
plot(0, 0,
  type = "n", xlim = c(-1, 1), ylim = c(-1, 1), asp = 1,
  xlab = sprintf("CP1 (%.0f %%)", 100 * inertia[1]),
  ylab = sprintf("CP2 (%.0f %%)", 100 * inertia[2]), main = "Cercle des corrélations"
)
graphics::symbols(0, 0, circles = 1, inches = FALSE, add = TRUE)
abline(h = 0, v = 0, lty = 3)
arrows(0, 0, cor_circle[, 1], cor_circle[, 2], length = 0.03, col = "grey50")
far <- sqrt(rowSums(cor_circle^2)) > 0.75 & !grepl("^cmd_", rownames(cor_circle))
text(cor_circle[far, 1], cor_circle[far, 2], rownames(cor_circle)[far], cex = 0.5, pos = 3)
shown <- sample(nrow(train), 5000)
plot(pca$x[shown, 1], pca$x[shown, 2],
  pch = 16, cex = 0.3,
  col = ifelse(train$success[shown], grDevices::adjustcolor("grey40", 0.4), "red3"),
  xlab = "CP1", ylab = "CP2", main = "Individus (5 000 tirés au hasard)"
)
legend("topright", c("Succès", "Échec"), col = c("grey40", "red3"), pch = 16, bty = "n")
dev.off()

png(file.path(cfg$figures_dir, "plsda_cv.png"), width = 1600, height = 800, res = 200)
par(mfrow = c(1, 2), mar = c(4, 4, 2, 1))
plot(plsda_cv$ncomp, plsda_cv$cross_entropy,
  type = "b", pch = 19,
  xlab = "Nombre de composantes", ylab = "Entropie croisée (VC)", main = "PLS-DA"
)
s1 <- splsda_cv[splsda_cv$ncomp == 1, ]
s2 <- splsda_cv[splsda_cv$ncomp == 2, ]
plot(s1$keepX, s1$cross_entropy,
  type = "b", pch = 19, log = "x", ylim = range(splsda_cv$cross_entropy),
  xlab = "Variables gardées par composante", ylab = "Entropie croisée (VC)", main = "sPLS-DA"
)
lines(s2$keepX, s2$cross_entropy, type = "b", pch = 1, lty = 2)
legend("bottomright", c("1 composante", "2 composantes"), pch = c(19, 1), lty = 1:2, bty = "n")
dev.off()

print(round(100 * inertia[1:10], 1))
cat("Kaiser:", n_kaiser, " 80 %:", n_80, "\n")
print(pc_sep)
print(plsda_cv)
print(splsda_cv)
print(splsda_kept)
