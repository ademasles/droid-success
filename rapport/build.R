# Builds the report rapport/Demasles_Harrek_rapport_MSDC.pdf and the code file
# rapport/Demasles_Harrek_code_MSDC.R from the results of run_all.R.
# Usage, from the root of the repository: Rscript rapport/build.R
# Needs knitr and yaml, pandoc (3.8 or later) and typst.
needed <- c(
  "description.rds", "manque.rds", "tests_multiples.rds", "logistique.rds",
  "regularisation.rds", "reduction_dimension.rds", "gam.rds", "imputation.rds"
)
missing <- needed[!file.exists(file.path("resultats", needed))]
if (length(missing) > 0) {
  stop("missing results (run run_all.R first): ", paste(missing, collapse = ", "))
}
if (!nzchar(Sys.which("pandoc")) || !nzchar(Sys.which("typst"))) {
  stop("pandoc and typst must be on the PATH")
}

# 1. The code file: the shared functions, then the analysis scripts in their order.
code_files <- c(
  file.path("R", c("config.R", "donnees.R", "decoupage.R", "evaluation.R")),
  sort(list.files("analyses", pattern = "^[0-9]{2}_.*\\.R$", full.names = TRUE))
)
code <- unlist(lapply(code_files, function(f) {
  c("", strrep("#", 80), paste("#", f), strrep("#", 80), readLines(f, encoding = "UTF-8"))
}))
header <- c(
  "# Code of the project: Anton Demasles and Nadim Harrek.",
  "# Gathered from https://github.com/ademasles/droid-success; run each part from the root",
  "# of the repository, where the source() calls find the files of R/."
)
writeLines(c(header, code), file.path("rapport", "Demasles_Harrek_code_MSDC.R"), useBytes = TRUE)

# 2. knitr runs the chunks from rapport/, where the sections read ../resultats. Then pandoc
# writes typst, and typst the PDF; the figures are in ../figures, so the typst root is the
# repository. The working directory comes back even if a step fails.
old <- setwd("rapport")
status <- tryCatch(
  {
    knitr::knit("rapport.Rmd", output = "rapport.md", encoding = "UTF-8", quiet = TRUE)
    if (system2("pandoc", c("rapport.md", "-s", "-o", "rapport.typ")) != 0) stop("pandoc failed")
    pdf <- "Demasles_Harrek_rapport_MSDC.pdf"
    system2("typst", c("compile", "--root", "..", "rapport.typ", pdf))
  },
  finally = setwd(old)
)
if (status != 0) stop("typst failed")
message("rapport/Demasles_Harrek_rapport_MSDC.pdf and rapport/Demasles_Harrek_code_MSDC.R written")
