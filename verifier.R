# Checks run before every push and in CI: style, lint, tests.
# Usage: Rscript verifier.R   (or source("verifier.R") in an R session)
files <- list.files(c("R", "analyses", "scripts", "tests"),
  pattern = "\\.R$", recursive = TRUE,
  full.names = TRUE
)
files <- c(files, list.files(".", pattern = "\\.R$"))

# In CI, styler only checks and fails; locally it rewrites the files.
dry <- if (nzchar(Sys.getenv("CI"))) "fail" else "off"
changed <- styler::style_file(files, style = styler::tidyverse_style, dry = dry)
if (any(changed$changed)) {
  message("styler reformatted: ", paste(changed$file[changed$changed], collapse = ", "))
}

lints <- unlist(lapply(files, lintr::lint), recursive = FALSE)
if (length(lints) > 0) {
  print(structure(lints, class = "lints"))
  stop(length(lints), " lint(s) to fix")
}

testthat::test_dir("tests/testthat", stop_on_failure = TRUE)
