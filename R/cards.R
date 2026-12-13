# ==============================================================================
# Social cards (1200 x 630 PNG) for the home page and every post, in the style of
# the cover: the drift slope field and Ornstein-Uhlenbeck paths, with the title.
# Run from the project root:  Rscript R/cards.R
# Writes posts/<slug>/card.png and assets/cards/home.png. Needs ragg and
# systemfonts, and the Latin Modern OpenType files (TinyTeX or TeX Live).
# ==============================================================================
suppressMessages({ library(grid); library(systemfonts); library(ragg) })

lm_dir <- Sys.glob(c("~/Library/TinyTeX/texmf-dist/fonts/opentype/public/lm",
                     "/usr/share/texlive/texmf-dist/fonts/opentype/public/lm",
                     "/usr/local/texlive/*/texmf-dist/fonts/opentype/public/lm"))[1]
stopifnot(!is.na(lm_dir))
f <- function(x) file.path(lm_dir, x)
register_font("DD Roman", plain = f("lmroman10-regular.otf"), italic = f("lmroman10-italic.otf"), bold = f("lmroman10-bold.otf"))
register_font("DD Display", plain = f("lmroman17-regular.otf"))
register_font("DD Caps", plain = f("lmromancaps10-regular.otf"))

paper <- "#fbfaf6"; ink <- "#17150f"; muted <- "#57534b"; carmine <- "#a3161d"; prussian <- "#1d3d70"

front <- function(path) {
  x <- readLines(path, warn = FALSE, encoding = "UTF-8")
  b <- which(x == "---"); h <- x[(b[1] + 1):(b[2] - 1)]
  get <- function(k) { l <- grep(paste0("^", k, ":"), h, value = TRUE)[1]; if (is.na(l)) NA_character_ else gsub('^[^:]+:\\s*"?|"?\\s*$', "", l) }
  list(title = get("title"), kind = get("article-type"), date = get("date"))
}

ou_paths <- function(n, K, seed, theta = 0.55, sigma = 0.3, dt = 1 / 30) {
  set.seed(seed); a <- exp(-theta * dt); sd <- sigma * sqrt((1 - a^2) / (2 * theta))
  replicate(K, { x <- numeric(n); x[1] <- rnorm(1, 0, sigma / sqrt(2 * theta)); for (i in 2:n) x[i] <- a * x[i - 1] + sd * rnorm(1); x })
}

card <- function(file, title, kicker, seed) {
  dir.create(dirname(file), showWarnings = FALSE, recursive = TRUE)
  agg_png(file, width = 1200, height = 630, res = 144, background = paper)
  W <- 1200; H <- 630
  pushViewport(viewport(xscale = c(0, W), yscale = c(0, H)))
  # the drift field and the paths, in the lower part of the card
  mid <- 150; amp <- 95; cell <- 34; theta <- 0.55
  for (y in seq(mid %% cell, 330, by = cell)) {
    x <- (y - mid) / amp; slope <- theta * (0 - x) * amp / 60
    w <- exp(-((y - mid) / (amp * 1.9))^2); if (w < 0.05) next
    xs <- seq(cell / 2, W, by = cell); u <- 10 / sqrt(1 + slope^2); v <- 10 * slope / sqrt(1 + slope^2)
    grid.segments(xs - u, y - v, xs + u, y + v, default.units = "native", gp = gpar(col = ink, alpha = 0.26 * w, lwd = 0.8))
  }
  P <- ou_paths(W + 1, 9, seed); xx <- 0:W
  for (k in 2:9) grid.lines(xx, mid + P[, k] * amp, default.units = "native", gp = gpar(col = prussian, alpha = 0.18 + 0.25 * k / 9, lwd = 0.9))
  grid.lines(xx, mid + P[, 1] * amp, default.units = "native", gp = gpar(col = ink, alpha = 0.9, lwd = 1.5))
  grid.lines(c(0, W), c(mid, mid), default.units = "native", gp = gpar(col = carmine, lwd = 1.3, lty = "22"))
  # fade both ends into the paper
  for (i in 0:59) { a <- 1 - i / 60
    grid.rect(i * 2, 0, 2.2, 330, just = c("left", "bottom"), default.units = "native", gp = gpar(fill = paper, col = NA, alpha = a))
    grid.rect(W - i * 2, 0, 2.2, 330, just = c("right", "bottom"), default.units = "native", gp = gpar(fill = paper, col = NA, alpha = a)) }
  # text
  grid.text("drift & diffusion", 70, H - 66, just = c("left", "centre"), default.units = "native",
            gp = gpar(fontfamily = "DD Caps", fontsize = 15, col = carmine))
  if (!is.na(kicker)) grid.text(kicker, W - 70, H - 66, just = c("right", "centre"), default.units = "native",
                                gp = gpar(fontfamily = "DD Roman", fontface = "italic", fontsize = 13, col = muted))
  wrapped <- strwrap(title, width = if (nchar(title) > 40) 30 else 24)
  size <- if (length(wrapped) > 2) 30 else 36
  grid.text(paste(wrapped, collapse = "\n"), 70, H - 130, just = c("left", "top"), default.units = "native",
            gp = gpar(fontfamily = "DD Display", fontsize = size, col = ink, lineheight = 1.05))
  grid.text("driftdiffusion.com", W - 70, 34, just = c("right", "centre"), default.units = "native",
            gp = gpar(fontfamily = "DD Roman", fontsize = 11, col = muted))
  popViewport(); invisible(dev.off())
}

card("assets/cards/home.png", "Bayesian statistics, stochastic processes and physiology in R", NA, 1)
for (p in Sys.glob("posts/*/index.qmd")) {
  m <- front(p); slug <- basename(dirname(p))
  kicker <- if (!is.na(m$kind)) m$kind else format(as.Date(m$date), "%B %Y")
  card(file.path(dirname(p), "card.png"), m$title, kicker, seed = sum(utf8ToInt(slug)))
  cat("card:", slug, "\n")
}
