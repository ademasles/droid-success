# Runs every analysis script in order, from a fresh R session each time.
# Usage: Rscript run_all.R
scripts <- sort(list.files("analyses", pattern = "^[0-9]{2}_.*\\.R$", full.names = TRUE))
for (s in scripts) {
  message("== ", s)
  status <- system2(file.path(R.home("bin"), "Rscript"), s)
  if (status != 0) stop(s, " failed")
}
