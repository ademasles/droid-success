root <- normalizePath(testthat::test_path("..", ".."))
for (f in list.files(file.path(root, "R"), pattern = "\\.R$", full.names = TRUE)) {
  source(f)
}

fixture_config <- function() {
  list(
    data_csv = file.path(root, "tests", "testthat", "fixtures", "droid_echantillon.csv"),
    data_rds = tempfile(fileext = ".rds"),
    data_sha256 = NULL
  )
}
