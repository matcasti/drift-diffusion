# ==============================================================================
# R/spark/state_descriptors.R -- STATE perturbation-response descriptors computed on SPARK (M3) states.
#
# Copied from the SPARK repository (experiments/state_descriptors/lib.R, release v1.1.1 tree, MIT license;
# see R/spark/LICENSE). Kept: the distance, Dmax, Trec, Preturn and the posterior-draws estimator. Left out:
# Ptransition (it needs the second-stage HMM of the SPARK repository) and the plug-in estimator.
# The rule behind them is in the STATE preprint (doi 10.64898/2026.11.02.763675, section 3.3):
#   rest region = a disc around the resting mean in whitened coordinates; delta, the dwell time tau and the
#   horizon H are part of the definition and are fixed BEFORE looking at the perturbation response.
# ==============================================================================
suppressMessages(library(data.table))
DELTA_MODEL <- sqrt(-2 * log(0.001))   # 3.717: 0.999 quantile of the stationary distance of two independent OU drives

ma <- function(x, k) if (k <= 1) x else { y <- as.numeric(stats::filter(x, rep(1 / k, k), sides = 2)); ifelse(is.na(y), x, y) }

to_grid1 <- function(t, xp, xs, vp, vs) { g <- seq(ceiling(t[1]), floor(t[length(t)])); f <- function(z) approx(t, z, xout = g, rule = 2)$y; data.table(t = g, xp = f(xp), xs = f(xs), vp = f(vp), vs = f(vs)) }

first_hold <- function(inside, hold) { r <- rle(inside); e <- cumsum(r$lengths); s <- e - r$lengths + 1; j <- which(r$values & r$lengths >= hold)[1]; if (is.na(j)) NA_integer_ else s[j] }

descr_d <- function(tg, d, win_pert, H, hold, delta, rest_mask = NULL) {
  t_end <- win_pert[2]; inpert <- tg >= win_pert[1] & tg <= t_end; after <- tg >= t_end; L <- max(tg) - t_end
  i <- first_hold(d[after] <= delta, hold); trec <- if (is.na(i)) NA_real_ else tg[after][i] - t_end
  ret <- if (!is.na(trec) && trec <= H) 1 else if (L >= H) 0 else NA_real_
  dh <- if (L >= H) mean(d[tg > t_end + H - hold & tg <= t_end + H]) else NA_real_
  c(Dmax = max(d[inpert]), Trec = trec, Preturn = ret, d_H = dh, follow_s = L, rest_exceed = if (is.null(rest_mask)) NA_real_ else mean(d[rest_mask] > delta)) }

dist_of <- function(u, v, smooth_s = 5) sqrt(ma(u, smooth_s)^2 + ma(v, smooth_s)^2)

rest_V <- function(g, r) c(var(g$xp[r]) + mean(g$vp[r]), var(g$xs[r]) + mean(g$vs[r]))

descr_draws <- function(g, rest, pert, V, tau, n_draw = 100, H = 300, hold = 15, smooth_s = 5, delta = DELTA_MODEL, seed = 1) {
  r <- g$t >= rest[1] & g$t < rest[2]; if (sum(r) < 30) return(NULL); set.seed(seed); n <- nrow(g); cp <- mean(g$xp[r]); cs <- mean(g$xs[r])
  if (is.null(V)) V <- rest_V(g, r)                                              # scale from the rest window alone (law of total variance), independent of the perturbation
  ar1 <- function(rho) { z <- rnorm(n); w <- sqrt(1 - rho^2) * z; w[1] <- z[1]; as.numeric(stats::filter(w, rho, method = "recursive")) }   # unit-variance AR(1)
  rp <- exp(-1 / tau[1]); rs <- exp(-1 / tau[2])
  out <- t(vapply(seq_len(n_draw), function(k) { u <- (g$xp + sqrt(g$vp) * ar1(rp) - cp) / sqrt(V[1]); v <- (g$xs + sqrt(g$vs) * ar1(rs) - cs) / sqrt(V[2])
    descr_d(g$t, dist_of(u, v, smooth_s), pert, H, hold, delta, r) }, numeric(6)))
  out }

summ_draws <- function(m) { if (is.null(m)) return(NULL); f <- function(x) { x <- x[is.finite(x)]; if (!length(x)) c(NA, NA, NA) else quantile(x, c(.5, .05, .95), names = FALSE) }
  a <- f(m[, "Dmax"]); b <- f(m[, "Trec"])
  c(Dmax = a[1], Dmax_lo = a[2], Dmax_hi = a[3], Trec = b[1], Trec_lo = b[2], Trec_hi = b[3], Trec_ret_share = mean(is.finite(m[, "Trec"])), Preturn = mean(m[, "Preturn"], na.rm = TRUE),
    d_H = median(m[, "d_H"], na.rm = TRUE), follow_s = m[1, "follow_s"], rest_exceed = mean(m[, "rest_exceed"])) }
