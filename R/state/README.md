# STATE code used by the posts

Copies from the STATE repository (<https://github.com/matcasti/STATE-paper>, MIT licence, see `LICENSE`):

| File | Origin | Changed? |
|---|---|---|
| `state-lib.R` | `R/lib/state-lib.R` | only `library(data.table)` instead of `pacman` |
| `recovery-descriptors.R` | `R/recovery-descriptors.R` | no |

`state-lib.R` simulates the monostable System A and the bistable System B of the theory and computes the resilience descriptors (`D_max`, `T_rec`, `P_return`, `P_transition`).
