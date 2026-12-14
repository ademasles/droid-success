# Creates the frozen split (task T05). Run once; the files in splits/ are versioned and
# must not be regenerated after the first modelling pull request.
# Usage: Rscript scripts/creer_decoupage.R
source("R/config.R")
source("R/donnees.R")
source("R/decoupage.R")
source("R/evaluation.R")

cfg <- read_config()
d <- load_data(cfg)
m <- model_data(d)

# The split is drawn on the rows the models use (model_data); the collectors that have no
# such row go to the folds as well, so that every episode has a set (needed by T13).
test <- draw_test_collectors(m, cfg$test_share, cfg$seed)
folds <- assign_folds(m, test, cfg$n_folds, cfg$seed)
others <- setdiff(unique(as.character(d$collector)), c(test, folds$collector))
folds <- rbind(folds, data.frame(collector = others, fold = rep_len(
  seq_len(cfg$n_folds),
  length(others)
)))
stopifnot(labs_in_two_folds(m, folds))

dir.create(cfg$splits_dir, showWarnings = FALSE)
writeLines(test, file.path(cfg$splits_dir, "operateurs_test.txt"))
utils::write.csv(folds, file.path(cfg$splits_dir, "plis_cv.csv"), row.names = FALSE)

summary_all <- split_summary(d, read_split(cfg))
summary_model <- split_summary(m, read_split(cfg))
utils::write.csv(summary_all, file.path(cfg$splits_dir, "resume_decoupage.csv"), row.names = FALSE)
utils::write.csv(summary_model, file.path(cfg$splits_dir, "resume_decoupage_cas_complets.csv"),
  row.names = FALSE
)
print(summary_all)
print(summary_model)
