# Task T09: missing data in lab and task_category.
source("R/config.R")
source("R/donnees.R")

cfg <- read_config()
set.seed(cfg$seed)
d <- load_data(cfg)
dir.create(cfg$results_dir, showWarnings = FALSE)
dir.create(cfg$figures_dir, showWarnings = FALSE)

meta <- c("lab", "task_category", "scene", "date")

# Missingness patterns (1 = missing).
pattern <- apply(is.na(d[meta]), 1, function(r) paste(as.integer(r), collapse = ""))
patterns <- as.data.frame(sort(table(pattern), decreasing = TRUE), stringsAsFactors = FALSE)
names(patterns) <- c("pattern", "episodes")
patterns$share <- patterns$episodes / nrow(d)

# Where the missing values come from: task_category is missing only for episodes that were
# not matched to their original metadata.
by_match <- as.data.frame.matrix(table(
  matched = d$matched, task_missing = is.na(d$task_category)
))

# Success rate by missingness.
task_missing <- is.na(d$task_category)
lab_missing <- is.na(d$lab)
success_by_missing <- data.frame(
  variable = c("task_category", "task_category", "lab", "lab"),
  missing = c(TRUE, FALSE, TRUE, FALSE),
  episodes = c(sum(task_missing), sum(!task_missing), sum(lab_missing), sum(!lab_missing)),
  success_rate = c(
    mean(d$success[task_missing]), mean(d$success[!task_missing]),
    mean(d$success[lab_missing]), mean(d$success[!lab_missing])
  )
)

# Missing rate of task_category per lab.
by_lab <- data.frame(
  lab = levels(d$lab),
  episodes = as.integer(table(d$lab)),
  task_missing_rate = as.numeric(tapply(task_missing, d$lab, mean))
)

# Global trajectory variables: means when task_category is missing or not.
global <- c(
  "duration_s", "path_len", "mean_speed", "idle_frac", "grip_changes", "z_range"
)
means_by_missing <- data.frame(
  variable = global,
  observed = vapply(global, function(v) mean(d[[v]][!task_missing]), numeric(1)),
  missing = vapply(global, function(v) mean(d[[v]][task_missing]), numeric(1))
)

# Logistic regression of the missingness indicator, on the episodes whose lab is known.
# Does success still matter once lab and a few trajectory variables are accounted for?
dm <- d[!lab_missing, ]
dm$task_missing <- is.na(dm$task_category)
fit_without <- glm(task_missing ~ lab + duration_s + idle_frac + path_len,
  family = binomial, data = dm
)
fit_with <- update(fit_without, . ~ . + success)
lrt <- anova(fit_without, fit_with, test = "Chisq")
success_coef <- summary(fit_with)$coefficients["successTRUE", ]

# Missing lab: how many of these episodes have a collector with a single lab known on the
# collector's other episodes (T13 imputes the lab; it could have been copied for those).
known_labs <- tapply(
  as.character(d$lab), d$collector, function(x) length(unique(stats::na.omit(x)))
)
lab_missing <- is.na(d$lab)
n_lab_from_collector <- sum(known_labs[as.character(d$collector[lab_missing])] == 1)

saveRDS(list(
  n_lab_missing = sum(lab_missing), n_lab_from_collector = n_lab_from_collector,
  n = nrow(d), patterns = patterns, by_match = by_match,
  success_by_missing = success_by_missing, by_lab = by_lab,
  means_by_missing = means_by_missing,
  success_coef = success_coef, odds_ratio = exp(success_coef[["Estimate"]]),
  lrt = as.data.frame(lrt), aic = c(without = AIC(fit_without), with = AIC(fit_with)),
  n_model = nrow(dm), n_complete = nrow(model_data(d))
), file.path(cfg$results_dir, "manque.rds"))

png(file.path(cfg$figures_dir, "manque_par_labo.png"), width = 1600, height = 700, res = 200)
par(mfrow = c(1, 2), mar = c(4, 7, 2, 1))
o <- order(by_lab$task_missing_rate)
barplot(by_lab$task_missing_rate[o],
  names.arg = by_lab$lab[o], horiz = TRUE, las = 1,
  xlab = "Part de task_category manquante", main = "Par laboratoire"
)
par(mar = c(4, 4, 2, 1))
barplot(success_by_missing$success_rate[1:2],
  names.arg = c("manquante", "observ\u00e9e"), ylim = c(0, 1),
  ylab = "Taux de succ\u00e8s", main = "task_category"
)
dev.off()
