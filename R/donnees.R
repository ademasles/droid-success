# Download, check and load the DROID episode table.

# Columns that reveal the outcome: never explanatory variables.
leak_cols <- c("reward_sum", "instr_present", "instr1")

# Identifiers and grouping variables: not explanatory variables either.
id_cols <- c("ep", "scene", "date", "matched")

factor_cols <- c("lab", "building", "collector", "task_category")

# The repository is private, so the release asset is fetched with the GitHub CLI (`gh`),
# which uses the account already signed in (`gh auth login` once).
download_data <- function(cfg = read_config()) {
  dest <- cfg$data_csv
  if (!file.exists(dest)) {
    dir.create(dirname(dest), showWarnings = FALSE, recursive = TRUE)
    if (!nzchar(Sys.which("gh"))) {
      stop(
        "Install the GitHub CLI and run `gh auth login`, or download ", basename(dest),
        " from release ", cfg$data_tag, " of ", cfg$data_repo, " into ", dirname(dest), "."
      )
    }
    status <- system2("gh", c(
      "release", "download", cfg$data_tag, "--repo", cfg$data_repo,
      "--pattern", basename(dest), "--dir", dirname(dest)
    ))
    if (status != 0) stop("gh release download failed")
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
  d <- utils::read.csv(cfg$data_csv, na.strings = c("", "NA"), stringsAsFactors = FALSE)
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
  setdiff(num, c("T", id_cols, leak_cols))
}

# Explanatory variables: quantitative + qualitative, never the leaks or the identifiers.
explanatory_vars <- function(d) {
  c(quantitative_vars(d), factor_cols)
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
