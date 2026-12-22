# Task T07: multiple tests. Which quantitative variables differ between success and failure,
# and which labs differ in success rate, with FWER (Bonferroni, Holm) and FDR
# (Benjamini-Hochberg) control. Training rows only.
source("R/config.R")
source("R/donnees.R")
source("R/evaluation.R")

cfg <- read_config()
set.seed(cfg$seed)
d <- load_data(cfg)
m <- add_split(model_data(d), read_split(cfg))
train <- m[!m$is_test, ]
qvars <- quantitative_vars(train)
alpha <- 0.05

# grip_mean is the same column as pos_grip_mean: test each distinct column once.
duplicate <- duplicated(as.list(train[qvars]))
copies <- data.frame(
  variable = qvars[duplicate],
  same_as = vapply(qvars[duplicate], function(v) {
    kept <- qvars[!duplicate]
    kept[vapply(kept, function(w) identical(train[[v]], train[[w]]), logical(1))][1]
  }, character(1)),
  row.names = NULL
)
qvars <- qvars[!duplicate]

# One Welch t-test per variable. With about 54 000 rows the means are close to normal, so
# the t-test is valid even for skewed variables. The size of the difference is reported as
# a standardised mean difference (difference of means / pooled standard deviation).
one_test <- function(v) {
  x <- train[[v]][train$success]
  y <- train[[v]][!train$success]
  pooled_var <- ((length(x) - 1) * stats::var(x) + (length(y) - 1) * stats::var(y)) /
    (length(x) + length(y) - 2)
  pooled_sd <- sqrt(pooled_var)
  data.frame(
    variable = v,
    mean_success = mean(x),
    mean_failure = mean(y),
    std_diff = (mean(x) - mean(y)) / pooled_sd,
    p_value = stats::t.test(x, y)$p.value
  )
}
tests <- do.call(rbind, lapply(qvars, one_test))
tests$p_bonferroni <- stats::p.adjust(tests$p_value, "bonferroni")
tests$p_holm <- stats::p.adjust(tests$p_value, "holm")
tests$p_bh <- stats::p.adjust(tests$p_value, "BH")
tests <- tests[order(-abs(tests$std_diff)), ]
rownames(tests) <- NULL

n_rejected <- c(
  raw = sum(tests$p_value < alpha),
  bonferroni = sum(tests$p_bonferroni < alpha),
  holm = sum(tests$p_holm < alpha),
  bh = sum(tests$p_bh < alpha)
)
n_large <- c(
  above_02 = sum(abs(tests$std_diff) > 0.2),
  above_05 = sum(abs(tests$std_diff) > 0.5)
)

# Labs compared two by two: test of equality of two proportions, one per pair of labs.
labs <- levels(train$lab)
pairs <- utils::combn(labs, 2)
lab_tests <- do.call(rbind, lapply(seq_len(ncol(pairs)), function(j) {
  a <- train$success[train$lab == pairs[1, j]]
  b <- train$success[train$lab == pairs[2, j]]
  data.frame(
    lab_1 = pairs[1, j], lab_2 = pairs[2, j],
    rate_1 = mean(a), rate_2 = mean(b),
    p_value = stats::prop.test(c(sum(a), sum(b)), c(length(a), length(b)))$p.value
  )
}))
lab_tests$p_holm <- stats::p.adjust(lab_tests$p_value, "holm")
lab_tests$p_bh <- stats::p.adjust(lab_tests$p_value, "BH")
lab_rejected <- c(
  pairs = nrow(lab_tests),
  raw = sum(lab_tests$p_value < alpha),
  holm = sum(lab_tests$p_holm < alpha),
  bh = sum(lab_tests$p_bh < alpha)
)

dir.create(cfg$results_dir, showWarnings = FALSE)
saveRDS(list(
  alpha = alpha, n_tests = nrow(tests), n_train = nrow(train), copies = copies,
  n_success = sum(train$success), n_failure = sum(!train$success),
  tests = tests, n_rejected = n_rejected, n_large = n_large,
  lab_tests = lab_tests, lab_rejected = lab_rejected
), file.path(cfg$results_dir, "tests_multiples.rds"))

# Figure: the 20 largest standardised differences. Many Holm p-values are 0 in floating
# point, so a -log10(p) axis would stack them; the size of the difference is what matters.
dir.create(cfg$figures_dir, showWarnings = FALSE)
png(file.path(cfg$figures_dir, "tests_multiples.png"), width = 1600, height = 1100, res = 200)
par(mar = c(4, 8, 1, 1))
top <- tests[20:1, ]
barplot(top$std_diff,
  names.arg = top$variable, horiz = TRUE, las = 1, cex.names = 0.6,
  col = ifelse(top$p_holm < alpha, "grey30", "grey80"),
  xlab = "Différence standardisée (succès - échec)"
)
abline(v = c(-0.5, -0.2, 0.2, 0.5), lty = 3)
dev.off()

print(n_rejected)
print(n_large)
print(head(tests, 15))
print(lab_rejected)
