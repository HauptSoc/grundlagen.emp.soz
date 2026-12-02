# Kleiner IRT-Schätzer in Base R (keine Zusatzpakete auf dem Server nötig)
#
# Partial-Credit-Modell (PCM) mit gemeinsamer Trennschärfe a; für zwei
# Kategorien ist das genau das Rasch-Modell (1PL).
#   P(X_i = k | theta) ∝ exp( sum_{j <= k} a * (theta - d_ij) ),  k = 0..K-1
# Schätzung: Marginal-Maximum-Likelihood, theta ~ N(0, 1) über ein festes
# Quadraturgitter. Ein schwacher Normal-Prior (SD = 3) auf den Schwellen hält
# die Schätzung stabil, wenn in kleinen Stichproben Kategorien leer bleiben.
# Personenwerte: EAP (Erwartungswert der Posterior-Verteilung).

irt_grid <- function(n = 41) {
  q <- seq(-5, 5, length.out = n)
  w <- dnorm(q)
  list(q = q, w = w / sum(w))
}

# Kategorienwahrscheinlichkeiten eines Items: Matrix (Gitterpunkte x Kategorien)
pcm_probs <- function(theta, a, d) {
  eta <- matrix(0, nrow = length(theta), ncol = length(d) + 1)
  for (k in seq_along(d)) eta[, k + 1] <- a * (k * theta - sum(d[seq_len(k)]))
  eta <- eta - apply(eta, 1, max)
  p <- exp(eta)
  p / rowSums(p)
}

# x: Matrix mit Werten 0..K-1 (gleiche Kategorienzahl je Item)
pcm_fit <- function(x, prior_sd = 3, grid = irt_grid()) {
  x <- as.matrix(x)
  n_items <- ncol(x)
  K <- max(x, na.rm = TRUE) + 1
  n_d <- K - 1
  idx <- lapply(seq_len(n_items), \(i) x[, i] + 1)

  unpack <- function(par) {
    list(a = exp(par[1]), d = matrix(par[-1], nrow = n_items, byrow = TRUE))
  }

  # log L(x_v | theta_q) für alle Personen v und Gitterpunkte q
  loglik_mat <- function(a, d) {
    ll <- matrix(0, nrow(x), length(grid$q))
    for (i in seq_len(n_items)) {
      lp <- log(pcm_probs(grid$q, a, d[i, ]))
      ll <- ll + t(lp[, idx[[i]], drop = FALSE])
    }
    ll
  }

  negll <- function(par) {
    p <- unpack(par)
    ll <- loglik_mat(p$a, p$d)
    m <- apply(ll, 1, max)
    -sum(m + log(exp(ll - m) %*% grid$w)) + sum(par[-1]^2) / (2 * prior_sd^2)
  }

  start <- c(0, rep(seq(-1, 1, length.out = n_d), n_items))
  opt <- optim(start, negll, method = "BFGS", control = list(maxit = 500))
  p <- unpack(opt$par)

  ll <- loglik_mat(p$a, p$d)
  post <- exp(ll - apply(ll, 1, max)) * rep(grid$w, each = nrow(x))
  post <- post / rowSums(post)
  theta <- as.vector(post %*% grid$q)
  se <- sqrt(as.vector(post %*% grid$q^2) - theta^2)

  list(a = p$a, d = p$d, theta = theta, se = se, K = K,
       converged = opt$convergence == 0)
}

# Thurstonsche Schwellen: theta, ab dem P(X >= k) = 0,5 (für Wright-Map)
pcm_thresholds <- function(fit, from = -15, to = 15) {
  m <- t(apply(fit$d, 1, \(d) {
    sapply(seq_along(d), \(k) {
      f <- function(th) sum(pcm_probs(th, fit$a, d)[, (k + 1):fit$K]) - 0.5
      tryCatch(uniroot(f, c(from, to))$root, error = \(e) NA_real_)
    })
  }))
  matrix(m, nrow = nrow(fit$d))
}
