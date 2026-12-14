# Downloads the data, checks its SHA-256 and caches the typed table in data/.
source("R/config.R")
source("R/donnees.R")

cfg <- read_config()
set.seed(cfg$seed)
d <- load_data(cfg, refresh = TRUE)
message(nrow(d), " episodes, ", ncol(d), " columns, success rate ", round(mean(d$success), 3))
