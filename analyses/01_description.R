# Task T06: description of the data and of the outcome (training rows only).
source("R/config.R")
source("R/donnees.R")
source("R/evaluation.R")

cfg <- read_config()
set.seed(cfg$seed)
d <- load_data(cfg)
m <- add_split(model_data(d), read_split(cfg))
train <- m[!m$is_test, ]
qvars <- quantitative_vars(train)

# Counts and success rate by level of a factor, largest first.
rate_by <- function(data, var) {
  n <- table(data[[var]])
  s <- tapply(data$success, data[[var]], mean)
  out <- data.frame(level = names(n), episodes = as.integer(n), success_rate = as.numeric(s))
  out[order(-out$episodes), ]
}
by_lab <- rate_by(train, "lab")
by_task <- rate_by(train, "task_category")

# Global indicators: medians by outcome.
global_vars <- c(
  "duration_s", "path_len", "mean_speed", "max_speed", "idle_frac", "mean_jerk",
  "grip_changes", "grip_mean", "z_range", "xy_range"
)
medians <- t(vapply(global_vars, function(v) {
  c(
    success = stats::median(train[[v]][train$success]),
    failure = stats::median(train[[v]][!train$success])
  )
}, numeric(2)))
medians <- data.frame(variable = global_vars, medians, row.names = NULL)

# Correlations between the 74 quantitative variables.
r <- stats::cor(train[qvars])
upper <- r[upper.tri(r)]
pos_cmd <- vapply(
  sub("^pos_", "", grep("^pos_", qvars, value = TRUE)),
  function(s) r[paste0("pos_", s), paste0("cmd_", s)],
  numeric(1)
)
correlation <- list(
  n_pairs = length(upper),
  share_above_09 = mean(abs(upper) > 0.9),
  share_above_07 = mean(abs(upper) > 0.7),
  n_above_09 = sum(abs(upper) > 0.9),
  # How many of those pairs are a measured position and its command (same joint, same statistic).
  n_above_09_pos_cmd = sum(abs(pos_cmd) > 0.9),
  median_pos_cmd = stats::median(pos_cmd),
  min_pos_cmd = min(pos_cmd)
)

# Immobile episodes: the arm does not move; most of them are failures.
immobile <- data.frame(
  episodes = sum(train$immobile),
  failures = sum(train$immobile & !train$success),
  successes = sum(train$immobile & train$success),
  share_of_failures = sum(train$immobile & !train$success) / sum(!train$success)
)

dir.create(cfg$results_dir, showWarnings = FALSE)
# The folds of T05: size and success rate, to read the cross-validation errors.
folds <- do.call(rbind, lapply(sort(unique(train$fold)), function(k) {
  rows <- train$fold == k
  data.frame(
    fold = k, collectors = length(unique(train$collector[rows])), episodes = sum(rows),
    share = mean(rows), success_rate = mean(train$success[rows])
  )
}))

saveRDS(list(
  folds = folds,
  n_all = nrow(d), n_model = nrow(m), n_train = nrow(train), n_test = sum(m$is_test),
  n_labs = nlevels(train$lab), n_tasks = nlevels(train$task_category),
  n_collectors_train = length(unique(train$collector)),
  success_rate_train = mean(train$success),
  by_lab = by_lab, by_task = by_task, medians = medians,
  correlation = correlation, immobile = immobile
), file.path(cfg$results_dir, "description.rds"))

dir.create(cfg$figures_dir, showWarnings = FALSE)

# Figure 1: success rate by lab and by task category.
png(file.path(cfg$figures_dir, "description_taux.png"), width = 2200, height = 1000, res = 200)
par(mfrow = c(1, 2), mar = c(4, 11, 2, 1))
for (tab in list(list(by_lab, "Laboratoire"), list(by_task, "Catégorie de tâche"))) {
  x <- tab[[1]][order(tab[[1]]$success_rate), ]
  barplot(100 * x$success_rate,
    names.arg = x$level, horiz = TRUE, las = 1, xlim = c(0, 100),
    xlab = "Taux de succès (%)", main = tab[[2]], cex.names = 0.7, col = "grey70"
  )
  abline(v = 100 * mean(train$success), lty = 2)
}
dev.off()

# Figure 2: four indicators by outcome (log scale for the duration, whose tail is long).
# cmd_grip_sd rather than grip_changes, whose box is flat (median 2 for both outcomes).
shown <- c(
  duration_s = "Durée (s)", idle_frac = "Part du temps à l'arrêt",
  cmd_grip_sd = "Variabilité de la commande de pince", path_len = "Distance parcourue"
)
fig <- file.path(cfg$figures_dir, "description_indicateurs.png")
png(fig, width = 2200, height = 700, res = 200)
par(mfrow = c(1, 4), mar = c(3, 4, 2, 1))
outcome <- factor(ifelse(train$success, "Succès", "Échec"), levels = c("Échec", "Succès"))
for (v in names(shown)) {
  y <- train[[v]]
  log_scale <- v == "duration_s"
  if (log_scale) y <- pmax(y, 1e-3)
  boxplot(y ~ outcome,
    log = if (log_scale) "y" else "", outline = FALSE, main = shown[[v]],
    xlab = "", ylab = "", col = c("grey85", "grey60")
  )
}
dev.off()

# Figure 3: correlation matrix of the 74 variables.
fig <- file.path(cfg$figures_dir, "description_correlations.png")
png(fig, width = 1500, height = 1400, res = 200)
par(mar = c(1, 1, 2, 1))
image(seq_along(qvars), seq_along(qvars), r[, rev(seq_along(qvars))],
  col = grDevices::hcl.colors(21, "Blue-Red 3"), zlim = c(-1, 1), axes = FALSE,
  xlab = "", ylab = "", main = "Corrélations entre les 74 variables"
)
dev.off()

print(by_lab)
print(by_task)
print(medians)
str(correlation)
print(immobile)
