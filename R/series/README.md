# Computations behind the SPARK and STATE series

`compute.R` runs the heavy parts once (about 20 minutes) and saves them to `data/series/`; the posts only read those files and draw them, so rendering stays fast and `_freeze/` stays valid.

```bash
Rscript R/series/compute.R     # from the project root
```

It needs, besides the packages in `DESCRIPTION`: `data.table`, `biwavelet`, `patchwork`, `numDeriv`, `MASS` (the SPARK engine). Everything is simulated and seeded:

| Output | Used in | What it is |
|---|---|---|
| `reconstruction.rds` | posts 1–3 | one 10-minute recording with known drives, fitted with SPARK (M3) |
| `multistart.rds` | post 4 | many random-start fits with (M3) and without (M0) the guard rails |
| `state_ensemble.rds` | post 6 | the monostable and bistable systems of STATE (seed of the STATE manuscript) |
| `pipeline.rds` | post 7 | 30 simulated exercise tests through SPARK and the STATE descriptors |

The SPARK and STATE code is copied, not modified, from their repositories (see `R/spark/README.md` and `R/state/README.md`).
