# Download, check and load the DROID episode table.

# Columns that reveal the outcome: never explanatory variables.
leak_cols <- c("reward_sum", "instr_present", "instr1")

# Identifiers: not explanatory variables either.
id_cols <- c("ep", "scene", "date", "matched")

# Grouping variables: used to split the data, never explanatory (the test set holds
# collectors never seen in training, so their levels would be unknown to a model).
group_cols <- c("collector", "building", "scene")

# Columns added by add_split(): never explanatory (`fold` is numeric).
split_cols <- c("fold", "is_test")

# Qualitative explanatory variables.
qualitative_vars <- c("lab", "task_category")

factor_cols <- c("lab", "building", "collector", "task_category")

# The repository is public: the release asset is downloaded directly, no account needed.
download_data <- function(cfg = read_config()) {
  dest <- cfg$data_csv
  if (!file.exists(dest)) {
    dir.create(dirname(dest), showWarnings = FALSE, recursive = TRUE)
    url <- sprintf(
      "https://github.com/%s/releases/download/%s/%s",
      cfg$data_repo, cfg$data_tag, basename(dest)
    )
    utils::download.file(url, dest, mode = "wb")
  }
  check_sha256(dest, cfg$data_sha256)
  invisible(dest)
}

check_sha256 <- function(path, expected) {
  if (is.null(expected)) {
    return(invisible(TRUE))
  }
  actual <- unname(tools::sha256sum(path))
  if (!identical(actual, expected)) {
    stop("SHA-256 mismatch for ", path, ": expected ", expected, ", got ", actual)
  }
  invisible(TRUE)
}

# Reads the CSV once, types the columns and caches the result as .rds.
load_data <- function(cfg = read_config(), refresh = FALSE) {
  if (file.exists(cfg$data_rds) && !refresh) {
    return(readRDS(cfg$data_rds))
  }
  if (file.exists(cfg$data_csv)) {
    check_sha256(cfg$data_csv, cfg$data_sha256)
  } else {
    download_data(cfg)
  }
  d <- utils::read.csv(cfg$data_csv, na.strings = c("", "NA", "N/A"), stringsAsFactors = FALSE)
  d$success <- as.logical(d$success)
  d$matched <- as.logical(d$matched)
  d$immobile <- as.logical(d$immobile)
  d$date <- as.Date(d$date)
  for (col in factor_cols) {
    d[[col]] <- factor(d[[col]])
  }
  check_data(d)
  dir.create(dirname(cfg$data_rds), showWarnings = FALSE, recursive = TRUE)
  saveRDS(d, cfg$data_rds)
  d
}

# Names of the 74 quantitative explanatory variables (T is dropped: duration_s = T / 15).
quantitative_vars <- function(d) {
  num <- names(d)[vapply(d, is.numeric, logical(1))]
  setdiff(num, c("T", id_cols, leak_cols, split_cols))
}

# Explanatory variables: 74 quantitative + lab + task_category; never the leaks, the
# identifiers or the grouping variables.
explanatory_vars <- function(d) {
  c(quantitative_vars(d), qualitative_vars)
}

# The table every model uses: same rows, same variables. By default, complete cases on
# lab and task_category (decision of task T09): a "missing" level would leak the outcome,
# because the matching to the original metadata used success as a key.
# Labs with a single collector are left out: their effect cannot be told apart from the
# collector's, and a fold by collector would leave them unseen (GuptaLab).
# `collector` is kept only to build the folds and the test set.
model_data <- function(d, complete_cases = TRUE, min_collectors_per_lab = 2) {
  keep <- rep(TRUE, nrow(d))
  if (complete_cases) {
    keep <- !is.na(d$lab) & !is.na(d$task_category)
  }
  n_coll <- tapply(
    as.character(d$collector[keep]), as.character(d$lab[keep]),
    function(x) length(unique(x))
  )
  small_labs <- names(n_coll)[n_coll < min_collectors_per_lab]
  keep <- keep & !(as.character(d$lab) %in% small_labs)
  out <- d[keep, c("ep", "success", "collector", "immobile", explanatory_vars(d))]
  out <- droplevels(out)
  rownames(out) <- NULL
  out
}

check_data <- function(d) {
  stopifnot(
    !anyDuplicated(d$ep),
    is.logical(d$success), !anyNA(d$success),
    !anyNA(d[quantitative_vars(d)]),
    all(d$duration_s > 0)
  )
  invisible(TRUE)
}
