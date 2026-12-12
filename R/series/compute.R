# ==============================================================================
# Heavy computations behind the SPARK & STATE series (posts/spark-state-*).
# Run from the project root:  Rscript R/series/compute.R
# Results go to data/series/*.rds; the posts only read and draw them, so rendering stays fast.
# Everything is simulated (known truth) and seeded. Takes about 20 minutes.
# ==============================================================================
suppressMessages({ source("R/spark/load.R"); source("R/state/state-lib.R") })
dir.create("data/series", recursive = TRUE, showWarnings = FALSE)
say <- function(...) cat(format(Sys.time(), "%H:%M:%S"), sprintf(...), "\n")

# ---- 1. One recording with known truth, fitted with the reported model M3 (posts 2 and 3) -------------------------
say("1. reconstruction demo")
sim <- simulate_rr(600, seed = 11)                        # tau_p = 4 s, tau_s = 150 s, V_p / V_s = 2.5, 10 minutes
fit <- fit_model(sim$rr, verbose = FALSE)
saveRDS(list(sim = sim[, .(t, rr, x_p, x_s)], states = as.data.table(fit$states), params = fit$params,
             truth = attr(sim, "truth"), implied_rr = fit$implied_rr),
        "data/series/reconstruction.rds")

# ---- 2. Identifiability: many starting points, with and without physiological information (post 4) ------------
say("2. multi-start fits, M0 (RR only) vs M3 (with guard rails)")
rand_theta <- function(spec, seed) {
  set.seed(seed)
  th <- c(log(runif(1, 1 / 400, 1 / 20)), log(exp(runif(1, log(0.01), log(2)))), log(exp(runif(1, log(0.002), log(0.5)))))
  if (!spec$anchor) th <- c(th, log(exp(runif(1, log(0.1), log(20)))))
  th
}
multistart <- function(rr, rec, truth, n_start = 20L) {
  series <- prepare_series(rr)
  rbindlist(lapply(c("M0", "M3"), function(nm) {
    spec <- model_spec(nm)
    rbindlist(lapply(seq_len(n_start), function(i) {
      f <- tryCatch(fit_variant(series, spec, theta0 = rand_theta(spec, 1000 * rec + 10 * i + (nm == "M3")), full = TRUE), error = function(e) list(ok = FALSE))
      if (!isTRUE(f$ok)) return(NULL)
      data.table(rec = rec, spec = nm, start = i, LL = f$LL_star, tau_p = f$tau_p, tau_s = f$tau_s, share_p = f$share_p, rmse_ms = f$rmse_ms,
                 true_tau_p = 1 / truth$kp, true_tau_s = 1 / truth$ks, true_share_p = truth$lp / (1 + truth$lp))
    }))
  }))
}
showcase <- multistart(sim$rr, rec = 0L, truth = attr(sim, "truth"), n_start = 24L)
say("   showcase done: %d fits", nrow(showcase))
reps <- rbindlist(lapply(1:6, function(k) {
  g <- if (k <= 3) "young" else "older"
  s <- sim_rest(900 + k, g, 600)
  say("   replicate recording %d (%s)", k, g)
  multistart(s$rr, rec = k, truth = attr(s, "truth"), n_start = 20L)
}))
saveRDS(list(showcase = showcase, replicates = reps), "data/series/multistart.rds")

# ---- 3. STATE: monostable System A vs bistable System B under the same push (post 6) ----------------------------------
say("3. STATE ensemble")
p <- state_params(); p$delta <- delta_rule(p)
set.seed(20261027)                                        # the seed of the STATE manuscript's main ensemble
st <- simulate_state(2000L, p, keep_P = c("A", "B"))
mA <- state_metrics(st$dist$A, st$t, p, st$S$A); mB <- state_metrics(st$dist$B, st$t, p, st$S$B)
rep_idx <- function(m) { z <- sapply(c("bl_sd", "Dmax", "Trec"), function(f) { x <- m[[f]]; sc <- max(mad(x), 0.05 * abs(median(x)), 1e-6); (x - median(x)) / sc }); which.min(rowSums(z^2)) }
iA <- rep_idx(mA); iB <- rep_idx(mB); keep <- seq(1, length(st$t), by = 2L)
kk <- seq(1, length(st$t), by = 5L)
bands <- rbindlist(lapply(c("A", "B"), function(s) { M <- st$dist[[s]][kk, ]
  data.table(system = s, t = st$t[kk], q05 = apply(M, 1, quantile, .05), q50 = apply(M, 1, median), q95 = apply(M, 1, quantile, .95)) }))
paths <- rbindlist(list(
  data.table(system = "A", t = st$t[keep], S = st$S$A[keep, iA] * p$scale, P = st$P$A[keep, iA] * p$scale, d = st$dist$A[keep, iA]),
  data.table(system = "B", t = st$t[keep], S = st$S$B[keep, iB] * p$scale, P = st$P$B[keep, iB] * p$scale, d = st$dist$B[keep, iB])))
saveRDS(list(p = p, mA = mA, mB = mB, paths = paths, bands = bands, rep = c(A = iA, B = iB),
             T_nom = mfpt_exact(p, p$sigma), var_ratio = { s <- stationary_S(p, p$sigma); v <- sum(s$dens * s$S^2) * s$h - (sum(s$dens * s$S) * s$h)^2; v / (p$sigma^2 / (2 * lambda_rest(p))) }),
        "data/series/state_ensemble.rds")

# ---- 4. SPARK -> STATE: descriptors of exercise-like recordings, estimated vs true (post 7) ---------------------------------
say("4. SPARK -> STATE pipeline on simulated exercise recordings")
H <- 300; HOLD <- 15; DUR <- 700
one <- function(seed) {
  s <- sim_exercise(seed, duration_s = DUR); ev <- attr(s, "events"); tr <- truth <- attr(s, "truth")
  rest <- c(20, ev$t_onset - 5); pert <- c(ev$t_onset, ev$t_end)
  # truth: distance of the true drives, whitened by the true stationary SDs
  gt <- to_grid1(s$t, s$x_p, s$x_s, 0 * s$t, 0 * s$t); r <- gt$t >= rest[1] & gt$t < rest[2]
  Vt <- c(truth$lp * truth$sig2, truth$sig2)
  dt <- dist_of((gt$xp - mean(gt$xp[r])) / sqrt(Vt[1]), (gt$xs - mean(gt$xs[r])) / sqrt(Vt[2]))
  true_d <- descr_d(gt$t, dt, pert, H, HOLD, DELTA_MODEL, r)
  # SPARK: fit M3 to the whole recording (the states) and refit it on the resting beats alone (the scale)
  f <- fit_variant(prepare_series(s$rr), model_spec("M3")); if (!isTRUE(f$ok)) return(NULL)
  rr_rest <- s$rr[s$t < ev$t_onset - 5]; sr <- prepare_series(rr_rest); fr <- fit_variant(sr, model_spec("M3")); if (!isTRUE(fr$ok)) return(NULL)
  Ve <- c(sr$priors$energy_ratio * fr$sig2, fr$sig2)
  ge <- to_grid1(s$t, f$X_p, f$X_s, f$X_p_var, f$X_s_var)
  dr <- summ_draws(descr_draws(ge, rest, pert, Ve, c(fr$tau_p, fr$tau_s), n_draw = 100, H = H, hold = HOLD, seed = seed))
  # whole-recording scale instead of the resting one (the mistake the STATE rule avoids)
  Vw <- c(prepare_series(s$rr)$priors$energy_ratio * f$sig2, f$sig2)
  dw <- summ_draws(descr_draws(ge, rest, pert, Vw, c(f$tau_p, f$tau_s), n_draw = 100, H = H, hold = HOLD, seed = seed))
  # one path of the whitened distance for plotting
  u <- (ge$xp - mean(ge$xp[ge$t >= rest[1] & ge$t < rest[2]])) / sqrt(Ve[1]); v <- (ge$xs - mean(ge$xs[ge$t >= rest[1] & ge$t < rest[2]])) / sqrt(Ve[2])
  list(row = data.table(seed = seed, t_on = ev$t_onset, t_off = ev$t_end,
                        D_true = true_d["Dmax"], T_true = true_d["Trec"], P_true = true_d["Preturn"],
                        D_est = dr["Dmax"], D_lo = dr["Dmax_lo"], D_hi = dr["Dmax_hi"], T_est = dr["Trec"], T_lo = dr["Trec_lo"], T_hi = dr["Trec_hi"], P_est = dr["Preturn"],
                        D_whole = dw["Dmax"], T_whole = dw["Trec"], V_ratio_rest_p = Ve[1] / Vt[1], V_ratio_rest_s = Ve[2] / Vt[2], V_ratio_whole_p = Vw[1] / Vt[1], V_ratio_whole_s = Vw[2] / Vt[2]),
       path = data.table(t = gt$t, d_true = dt, d_est = dist_of(u, v), x_p_true = gt$xp, x_s_true = gt$xs, x_p_est = ge$xp, x_s_est = ge$xs), delta = DELTA_MODEL)
}
out <- lapply(1:30, function(sd) { say("   exercise recording %d", sd); one(sd) })
out <- Filter(Negate(is.null), out)
saveRDS(list(table = rbindlist(lapply(out, `[[`, "row")), paths = setNames(lapply(out, `[[`, "path"), vapply(out, function(o) o$row$seed, 0)),
             H = H, hold = HOLD, delta = DELTA_MODEL, duration = DUR), "data/series/pipeline.rds")
say("done")
