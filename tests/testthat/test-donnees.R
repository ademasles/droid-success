d <- load_data(fixture_config())

test_that("the sample has the full schema", {
  expect_equal(nrow(d), 1000)
  expect_equal(ncol(d), 88)
  expect_type(d$success, "logical")
  expect_s3_class(d$lab, "factor")
})

test_that("there are 74 quantitative explanatory variables", {
  expect_length(quantitative_vars(d), 74)
})

test_that("leaks, identifiers and grouping variables are never explanatory", {
  x <- explanatory_vars(d)
  expect_length(x, 76)
  expect_false(any(c(leak_cols, id_cols, group_cols, "success") %in% x))
})

test_that("the columns of the split are never explanatory", {
  m <- model_data(d, complete_cases = FALSE, min_collectors_per_lab = 0)
  split <- data.frame(collector = unique(as.character(m$collector)), set = "1")
  x <- explanatory_vars(add_split(m, split))
  expect_false(any(split_cols %in% x))
  expect_length(x, 76)
})

test_that("model_data keeps complete cases on lab and task_category", {
  m <- model_data(d)
  expect_false(anyNA(m$lab))
  expect_false(anyNA(m$task_category))
  expect_lt(nrow(m), nrow(d))
  all_rows <- model_data(d, complete_cases = FALSE, min_collectors_per_lab = 0)
  expect_equal(nrow(all_rows), nrow(d))
  expect_false(anyNA(m[quantitative_vars(d)]))
})

test_that("the success rate is the one of the full data", {
  expect_gt(mean(d$success), 0.80)
  expect_lt(mean(d$success), 0.85)
})

test_that("a wrong checksum stops the loading", {
  csv <- fixture_config()$data_csv
  expect_error(check_sha256(csv, "0000"), "SHA-256 mismatch")
  expect_silent(check_sha256(csv, unname(tools::sha256sum(csv))))
})

test_that("the cache gives back the same object", {
  cfg <- fixture_config()
  first <- load_data(cfg)
  expect_identical(load_data(cfg), first)
})

test_that("a config section overrides the default one", {
  withr_env <- Sys.getenv("R_CONFIG_ACTIVE")
  on.exit(Sys.setenv(R_CONFIG_ACTIVE = withr_env))
  Sys.setenv(R_CONFIG_ACTIVE = "ci")
  cfg <- read_config(file.path(root, "config.yml"))
  expect_null(cfg$data_sha256)
  expect_equal(cfg$seed, 42)
})

test_that("the literal N/A of building is read as missing", {
  expect_false("N/A" %in% levels(d$building))
})
