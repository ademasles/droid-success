# Reads config.yml. The section is chosen by the R_CONFIG_ACTIVE environment variable
# ("default" if unset); a section only lists the values that differ from "default".
read_config <- function(path = "config.yml") {
  all <- yaml::read_yaml(path)
  active <- Sys.getenv("R_CONFIG_ACTIVE", "default")
  cfg <- all$default
  if (active != "default") {
    cfg <- utils::modifyList(cfg, all[[active]])
  }
  cfg
}
