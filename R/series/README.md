# Computations behind the SPARK and STATE series

`compute.R` (about 20 minutes) and `experiments.R` (about 15 minutes) run the heavy parts once and save them to `data/series/`; the posts only read those files and draw them, so rendering stays fast and `_freeze/` stays valid.

```bash
Rscript R/series/compute.R       # from the project root
Rscript R/series/experiments.R
```

No post quotes numbers from the SPARK or STATE papers: every claim is shown with these simulations, where the truth is known.

It needs, besides the packages in `DESCRIPTION`: `data.table`, `biwavelet`, `patchwork`, `numDeriv`, `MASS` (the SPARK engine). Everything is simulated and seeded:

| Output | Used in | What it is |
|---|---|---|
| `reconstruction.rds` | SPARK 1–3, 5 | one 10-minute recording with known drives, fitted with SPARK (M3) |
| `multistart.rds` | SPARK 4 | many random-start fits with (M3) and without (M0) the guard rails |
| `state_ensemble.rds` | STATE 1 | the monostable and bistable systems of STATE |
| `pipeline.rds` | STATE 2 | 30 simulated exercise tests through SPARK and the STATE descriptors |
| `labs.rds` | SPARK 4–5, STATE 1–2 | `experiments.R`: guard rails with the truth inside and outside their range; the spectral anchor against the true split; virtual drugs; tilts with resting controls; STATE under several push sizes; the pipeline with an unmodelled breathing rhythm |

The SPARK and STATE code is copied, not modified, from their repositories (see `R/spark/README.md` and `R/state/README.md`).
