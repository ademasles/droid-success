# Task T14: logistic GAM with smooth effects and a random lab effect (mgcv).
source("R/config.R")
source("R/donnees.R")
source("R/evaluation.R")
library(mgcv)

cfg <- read_config()
set.seed(cfg$seed)
d <- load_data(cfg)
m <- add_split(model_data(d), read_split(cfg))
train <- m[!m$is_test, ]

# Variables: the two trajectory variables kept by the lasso at lambda.1se (T11)
# and three global indicators.
smooth_vars <- c("idle_frac", "cmd_grip_sd", "duration_s", "mean_speed", "grip_changes")

f_linear <- stats::reformulate(c(smooth_vars, "task_category", "s(lab, bs = \"re\")"), "success")
# k doubled (20) for mean_speed and grip_changes: with the default k = 10, gam.check gave a
# k-index of 0.94 (p = 0.005) for both.
k_of <- c(idle_frac = 10, cmd_grip_sd = 10, duration_s = 10, mean_speed = 20, grip_changes = 20)
f_smooth <- stats::reformulate(
  c(
    sprintf("s(%s, k = %d)", smooth_vars, k_of[smooth_vars]), "task_category",
    "s(lab, bs = \"re\")"
  ), "success"
)

fit_gam <- function(f) {
  function(a, b) {
    fit <- gam(f, family = binomial, data = a, method = "REML")
    as.numeric(stats::predict(fit, b, type = "response"))
  }
}

cv_linear <- cv_evaluate(train, cv_predict(train, fit_gam(f_linear)))
cv_smooth <- cv_evaluate(train, cv_predict(train, fit_gam(f_smooth)))

# Fits on all the training rows, for AIC, edf and the figures.
gam_linear <- gam(f_linear, family = binomial, data = train, method = "REML")
gam_smooth <- gam(f_smooth, family = binomial, data = train, method = "REML")

dir.create(cfg$results_dir, showWarnings = FALSE)
dir.create(cfg$figures_dir, showWarnings = FALSE)
saveRDS(list(
  smooth_vars = smooth_vars,
  cv = rbind(linear = cv_linear, smooth = cv_smooth),
  aic = c(linear = AIC(gam_linear), smooth = AIC(gam_smooth)),
  edf = summary(gam_smooth)$edf,
  s_table = summary(gam_smooth)$s.table,
  gam_smooth = gam_smooth
), file.path(cfg$results_dir, "gam.rds"))

png(file.path(cfg$figures_dir, "gam_effets.png"), width = 2100, height = 1100, res = 200)
par(mfrow = c(2, 3), mar = c(4, 4, 1, 1))
for (i in seq_along(smooth_vars)) plot(gam_smooth, select = i, shade = TRUE, scale = 0)
dev.off()

png(file.path(cfg$figures_dir, "gam_check.png"), width = 1600, height = 1400, res = 200)
gam.check(gam_smooth)
dev.off()

print(rbind(linear = cv_linear, smooth = cv_smooth))
print(c(linear = AIC(gam_linear), smooth = AIC(gam_smooth)))
print(summary(gam_smooth)$s.table)
