# SPARK code used by the posts

Copies from the SPARK repository (<https://github.com/matcasti/SPARK-model>, release **v1.1.1**, MIT licence, see `LICENSE`):

| File | Origin | Changed? |
|---|---|---|
| `model_engine.R` | `engine/model_engine.R` | no |
| `simulation.R` | `R/model/simulation.R` | no |
| `model_variants.R` | `R/model/model_variants.R` | no |
| `state_descriptors.R` | `experiments/state_descriptors/lib.R` | only the pieces used here (no HMM, no plug-in) |

They let the posts of the SPARK and STATE series simulate recordings with known truth and fit the real model, so every figure can be regenerated. Source them with `source("R/spark/load.R")`. Needs `biwavelet`, `patchwork`, `numDeriv`, `MASS` and `data.table` (declared in `DESCRIPTION`).
