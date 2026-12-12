# Loads the SPARK engine, simulator and model variants quietly. Source once per session:  source("R/spark/load.R")
suppressMessages({
  library(data.table)
  source("R/spark/model_engine.R")
  source("R/spark/simulation.R")
  source("R/spark/model_variants.R")
  source("R/spark/state_descriptors.R")
})
