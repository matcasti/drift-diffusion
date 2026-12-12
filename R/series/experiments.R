# ==============================================================================
# Simulated experiments that let the SPARK and STATE series build every idea from scratch,
# without quoting numbers from the papers. Run from the project root:
#   Rscript R/series/experiments.R
# Results go to data/series/labs.rds; the posts only read and draw them.
# Everything is simulated (known truth) and seeded. Takes about 15 minutes.
# ==============================================================================
suppressMessages({ source("R/spark/load.R"); source("R/state/state-lib.R") })
dir.create("data/series", recursive = TRUE, showWarnings = FALSE)
say <- function(...) cat(format(Sys.time(), "%H:%M:%S"), sprintf(...), "\n")
labs <- list()

rand_theta <- function(spec, seed) {
  set.seed(seed)
  th <- c(log(runif(1, 1 / 400, 1 / 20)), log(exp(runif(1, log(0.01), log(2)))), log(exp(runif(1, log(0.002), log(0.5)))))
  if (!spec$anchor) th <- c(th, log(exp(runif(1, log(0.1), log(20)))))
  th
}
best_of <- function(series, spec, seeds) {
  fits <- lapply(seeds, function(s) tryCatch(fit_variant(series, spec, theta0 = rand_theta(spec, s), full = TRUE), error = function(e) list(ok = FALSE)))
  fits <- Filter(function(f) isTRUE(f$ok), fits)
  if (!length(fits)) return(NULL)
  fits[[which.max(vapply(fits, `[[`, 0, "LL_star"))]]
}

# ---- 1. Guard rails when the truth lies inside or outside their range (SPARK Part 4) -----------------------------
say("1. priors inside vs outside")
labs$priors <- rbindlist(lapply(c("inside", "outside"), function(where) rbindlist(lapply(1:8, function(k) {
  seed <- 5000 + 100 * (where == "outside") + k; set.seed(seed)
  tau_p <- runif(1, 3.5, 5); tau_s <- if (where == "inside") runif(1, 120, 250) else runif(1, 25, 50)
  s <- simulate_rr(600, kp = 1 / tau_p, ks = 1 / tau_s, lp = runif(1, 2, 4), seed = seed)
  series <- prepare_series(s$rr)
  m0 <- best_of(series, model_spec("M0"), seed * 10 + 1:5)
  m3 <- tryCatch(fit_variant(series, model_spec("M3")), error = function(e) list(ok = FALSE))
  say("   %s %d", where, k)
  data.table(where = where, rec = k, true_tau_s = tau_s,
             tau_s_M0 = if (is.null(m0)) NA_real_ else m0$tau_s, tau_s_M3 = if (isTRUE(m3$ok)) m3$tau_s else NA_real_,
             rmse_M0 = if (is.null(m0)) NA_real_ else m0$rmse_ms, rmse_M3 = if (isTRUE(m3$ok)) m3$rmse_ms else NA_real_)
}))))

# ---- 2. The spectral anchor sets the split (SPARK Part 4) ---------------------------------------------------------
say("2. anchor vs true split")
labs$anchor <- rbindlist(lapply(c(0.5, 1, 2, 4, 8), function(lp) rbindlist(lapply(1:4, function(k) {
  seed <- 6000 + round(10 * lp) * 10 + k
  s <- simulate_rr(600, lp = lp, seed = seed)
  er <- prepare_series(s$rr)$priors$energy_ratio
  data.table(lp_true = lp, rec = k, share_true = lp / (1 + lp), share_anchor = er / (1 + er))
}))))

# ---- 3. Virtual drugs: switch each drive off and see what the model reports (SPARK Part 5) ---------------------------
say("3. virtual drugs")
conds <- list(placebo = c(fast = 1, slow = 1), atropine = c(fast = 0.1, slow = 1),
              propranolol = c(fast = 1, slow = 0.1), both = c(fast = 0.1, slow = 0.1))
labs$drugs <- rbindlist(lapply(1:8, function(k) {
  set.seed(7000 + k)
  base <- list(nu0 = runif(1, 1.05, 1.25), kp = 1 / runif(1, 3, 6), ks = 1 / runif(1, 100, 300), sig2 = runif(1, 8e-4, 1.4e-3), lp = runif(1, 2, 4), lR = 0.02)
  say("   person %d", k)
  rbindlist(lapply(names(conds), function(cn) {
    f <- conds[[cn]]
    # fast variance = lp * sig2, slow variance = sig2, timing noise = sig2 * lR: scale each one separately
    sig2 <- base$sig2 * f[["slow"]]; lp <- base$lp * f[["fast"]] / f[["slow"]]; lR <- base$lR / f[["slow"]]
    s <- simulate_rr(600, nu0 = base$nu0, kp = base$kp, ks = base$ks, sig2 = sig2, lp = lp, lR = lR, seed = 7100 + k)
    m <- tryCatch(fit_variant(prepare_series(s$rr), model_spec("M3")), error = function(e) list(ok = FALSE))
    if (!isTRUE(m$ok)) return(NULL)
    data.table(person = k, cond = cn, sd_p_true = sd(s$x_p), sd_s_true = sd(s$x_s), sd_p_est = sd(m$X_p), sd_s_est = sd(m$X_s),
               mean_rr = mean(s$rr))
  }))
}))

# ---- 4. Standing up, and a negative control at rest (SPARK Part 5) --------------------------------------------------
say("4. tilts and resting controls")
change <- function(t, x, t0) mean(x[t >= t0 + 60 & t < t0 + 150]) - mean(x[t >= t0 - 120 & t < t0 - 10])
tilt_rows <- list(); example <- NULL
for (k in 1:12) for (kind in c("tilt", "rest")) {
  seed <- 8000 + k
  s <- if (kind == "tilt") sim_tilt(seed, duration_s = 420) else sim_rest(seed + 500, "young", 420)
  t0 <- if (kind == "tilt") attr(s, "events")$t_onset else { set.seed(seed); runif(1, 0.28, 0.45) * 420 }
  series <- prepare_series(s$rr)
  m <- tryCatch(fit_variant(series, model_spec("M3")), error = function(e) list(ok = FALSE))
  if (!isTRUE(m$ok)) next
  tt <- cumsum(series$dy)
  tt <- tt - tt[1] + s$t[1]                                   # beat times of the fitted series
  n <- min(length(tt), length(m$X_p))
  tilt_rows[[length(tilt_rows) + 1L]] <- data.table(kind = kind, rec = k, t0 = t0,
    d_p_est = change(tt[1:n], m$X_p[1:n], t0), d_s_est = change(tt[1:n], m$X_s[1:n], t0),
    d_p_true = change(s$t, s$x_p, t0), d_s_true = change(s$t, s$x_s, t0))
  if (kind == "tilt" && k == 1L) example <- data.table(t = tt[1:n], x_p_est = m$X_p[1:n], x_s_est = m$X_s[1:n],
                                                       x_p_true = approx(s$t, s$x_p, tt[1:n], rule = 2)$y,
                                                       x_s_true = approx(s$t, s$x_s, tt[1:n], rule = 2)$y, t0 = t0)
  say("   %s %d", kind, k)
}
labs$tilt <- list(table = rbindlist(tilt_rows), example = example)

# ---- 5. STATE: what happens to the peak and to recovery as the push grows (STATE Part 1) ---------------------------
say("5. STATE push sizes")
p <- state_params(); p$delta <- delta_rule(p)
labs$push <- rbindlist(lapply(c(0.5, 0.75, 1, 1.25, 1.5, 2), function(u) {
  set.seed(9000 + round(100 * u))
  st <- simulate_state(400L, p, u_scale = u)
  mA <- state_metrics(st$dist$A, st$t, p, st$S$A); mB <- state_metrics(st$dist$B, st$t, p, st$S$B)
  data.table(u = u, system = c("A", "B"), Dmax = c(median(mA$Dmax), median(mB$Dmax)),
             returned = c(mean(mA$returned), mean(mB$returned)))
}))

# ---- 6. The pipeline on a body the model does not fully describe: breathing added (STATE Part 2) --------------------
say("6. pipeline with an unmodelled breathing rhythm")
H <- 300; HOLD <- 15; DUR <- 700
one_osc <- function(seed) {
  pars <- draw_exercise_pars(seed, DUR); set.seed(seed + 77)
  osc <- list(alpha = 0.18, f_hz = runif(1, 0.2, 0.35), lo = exp(runif(1, log(0.2), log(1))))
  kp <- 1 / 4; ks <- 1 / 150; lp <- 2.5; sig2 <- 9e-4
  s <- simulate_rr_osc(DUR, kp = kp, ks = ks, lp = lp, sig2 = sig2, lR = 0.02, seed = seed, osc = osc,
                       m_p_fun = prof_exercise(pars$t_on, pars$t_off, -pars$amp_p, pars$ton_p, pars$toff_p),
                       m_s_fun = prof_exercise(pars$t_on, pars$t_off, pars$amp_s, pars$ton_s, pars$toff_s))
  rest <- c(20, pars$t_on - 5); pert <- c(pars$t_on, pars$t_off)
  gt <- to_grid1(s$t, s$x_p, s$x_s, 0 * s$t, 0 * s$t); r <- gt$t >= rest[1] & gt$t < rest[2]
  Vt <- c(lp * sig2, sig2)
  dt <- dist_of((gt$xp - mean(gt$xp[r])) / sqrt(Vt[1]), (gt$xs - mean(gt$xs[r])) / sqrt(Vt[2]))
  true_d <- descr_d(gt$t, dt, pert, H, HOLD, DELTA_MODEL, r)
  f <- fit_variant(prepare_series(s$rr), model_spec("M3")); if (!isTRUE(f$ok)) return(NULL)
  sr <- prepare_series(s$rr[s$t < pars$t_on - 5]); fr <- fit_variant(sr, model_spec("M3")); if (!isTRUE(fr$ok)) return(NULL)
  Ve <- c(sr$priors$energy_ratio * fr$sig2, fr$sig2)
  ge <- to_grid1(s$t, f$X_p, f$X_s, f$X_p_var, f$X_s_var)
  dr <- summ_draws(descr_draws(ge, rest, pert, Ve, c(fr$tau_p, fr$tau_s), n_draw = 100, H = H, hold = HOLD, seed = seed))
  data.table(seed = seed, T_true = true_d["Trec"], T_est = dr["Trec"], T_lo = dr["Trec_lo"], T_hi = dr["Trec_hi"],
             D_true = true_d["Dmax"], D_est = dr["Dmax"], D_lo = dr["Dmax_lo"], D_hi = dr["Dmax_hi"])
}
labs$breathing <- rbindlist(lapply(1:20, function(sd) { say("   exercise + breathing %d", sd); tryCatch(one_osc(sd), error = function(e) NULL) }))

saveRDS(labs, "data/series/labs.rds")
say("done")
