# Live-Auswertung zum Einbinden in die Slides (iframe)
# URL-Parameter:
#   plot = items | summe | kurven | theta | summe_theta | rasch | guttman
#          (Default: theta)
#   item = Itemnummer 1-10 für plot=kurven (Default: 4, "unnütze Sorgen")
#   adjust, hist = Kerndichte-Bandbreite bzw. Histogramm für plot=summe
#   w    = Erhebungswelle (Default: heutiges Datum; "alle" = alle Wellen)
library(shiny)
library(ggplot2)
library(grid)

source("neuro.R", encoding = "UTF-8")
source("irt.R", encoding = "UTF-8")

theme_set(theme_minimal(base_size = 20))

cat_names <- names(neuro_labels)

empty_plot <- function(n, min_n = MIN_N) {
  ggplot() +
    annotate("text", x = 0, y = 0, size = 9,
             label = sprintf("Bisher %d Antworten – Anzeige ab %d", n, min_n)) +
    theme_void()
}

read_data <- function() {
  if (!file.exists(DATA_FILE)) return(NULL)
  read.csv(DATA_FILE, colClasses = c(id = "character", welle = "character"))
}

# Modellschätzungen einmal pro Datenstand (gilt für alle offenen iframes)
fit_cache <- new.env()
cached_fit <- function(key, expr) {
  if (!identical(fit_cache[[paste0(key, "_id")]], fit_cache$current)) {
    fit_cache[[key]] <- tryCatch(expr, error = \(e) NULL)
    fit_cache[[paste0(key, "_id")]] <- fit_cache$current
  }
  fit_cache[[key]]
}
fit_pcm   <- function(d) cached_fit("pcm",   pcm_fit(as.matrix(d[neuro_vars]) - 1))
fit_rasch <- function(d) cached_fit("rasch", pcm_fit(dichotom(as.matrix(d[neuro_vars]))))

# Likert: Antwortverteilung je Item --------------------------------------------
plot_items <- function(d) {
  long <- do.call(rbind, lapply(seq_along(neuro_vars), \(i) {
    data.frame(item = neuro_short[i], antwort = factor(d[[neuro_vars[i]]], 1:4, cat_names))
  }))
  ord <- neuro_short[order(colMeans(d[neuro_vars]))]
  long$item <- factor(long$item, levels = ord)
  ggplot(long, aes(y = item, fill = antwort)) +
    geom_bar(position = position_fill(reverse = TRUE), width = 0.75) +
    scale_fill_brewer(palette = "RdBu", direction = -1, drop = FALSE) +
    scale_x_continuous(labels = \(x) paste0(x * 100, " %")) +
    labs(x = NULL, y = NULL, fill = NULL,
         subtitle = sprintf("n = %d · Items sortiert nach Mittelwert", nrow(d))) +
    theme(legend.position = "bottom")
}

# Likert: Summenscore ----------------------------------------------------------
plot_summe <- function(d, adjust, hist) {
  x <- rowSums(d[neuro_vars])
  ref <- sum(neuro_norm$M)
  ggplot(data.frame(x), aes(x = x)) +
    (if (hist) geom_histogram(aes(y = after_stat(density)), binwidth = 1,
                              fill = "grey85", colour = "white")) +
    geom_density(adjust = adjust, linewidth = 1.2, fill = "grey60", alpha = 0.3) +
    geom_rug(aes(x = jitter(x, amount = 0.15)), alpha = 0.5, length = unit(0.04, "npc")) +
    geom_vline(xintercept = mean(x), linewidth = 1) +
    geom_vline(xintercept = ref, linetype = "dashed", linewidth = 1) +
    scale_x_continuous(limits = c(8, 42), breaks = seq(10, 40, by = 5)) +
    labs(title = "Neurotizismus: Summenscore (Likert)",
         x = "Summe der Rohpunkte (möglich: 10–40)", y = "Dichte",
         subtitle = sprintf("n = %d · M = %.1f · SD = %.1f", length(x), mean(x), sd(x)),
         caption = sprintf("Durchgezogen: unser Mittelwert · gestrichelt: Summe der Itemmittelwerte (Satow 2021) = %.1f", ref))
}

# IRT: Kategorienkurven eines Items (wie Reeve 2008) ----------------------------
plot_kurven <- function(d, item) {
  fit <- fit_pcm(d)
  if (is.null(fit)) return(empty_plot(nrow(d), MIN_N_MODEL))
  th <- seq(-3, 3, length.out = 300)
  p <- pcm_probs(th, fit$a, fit$d[item, ])
  long <- data.frame(theta = th, p = as.vector(p), kat = rep(cat_names, each = length(th)))
  peaks <- do.call(rbind, lapply(split(long, long$kat), \(s) s[which.max(s$p), ]))
  peaks$theta <- pmin(pmax(peaks$theta, -2.6), 2.6)
  ggplot(long, aes(theta, p, group = kat)) +
    geom_line(linewidth = 1) +
    geom_text(data = peaks, aes(label = gsub("trifft ", "trifft\n", kat)),
              vjust = -0.3, size = 5.5, lineheight = 0.9) +
    geom_rug(data = data.frame(theta = fit$theta), aes(x = theta), inherit.aes = FALSE,
             alpha = 0.5, length = unit(0.04, "npc")) +
    scale_y_continuous(limits = c(0, 1.12), breaks = seq(0, 1, 0.2)) +
    scale_x_continuous(breaks = -3:3) +
    labs(title = sprintf("„%s“", neuro_items[item]),
         x = "θ (niedriger ← Neurotizismus → höher)",
         y = "Wahrscheinlichkeit der Antwort",
         subtitle = sprintf("Geschätzt aus unseren Daten (Partial-Credit-Modell), n = %d", nrow(d)),
         caption = "Striche unten: geschätztes θ der Teilnehmenden") +
    theme_classic(base_size = 20)
}

# IRT: theta im Hörsaal (Wright-Map) -------------------------------------------
draw_theta <- function(d) {
  fit <- fit_pcm(d)
  if (is.null(fit)) return(print(empty_plot(nrow(d), MIN_N_MODEL)))
  thr <- pcm_thresholds(fit)
  lim <- range(c(-3, 3, fit$theta, thr), na.rm = TRUE) + c(-0.3, 0.3)

  p_pers <- ggplot(data.frame(theta = fit$theta), aes(theta)) +
    geom_histogram(binwidth = 0.25, boundary = 0, fill = "grey60", colour = "white",
                   na.rm = TRUE) +
    geom_vline(xintercept = mean(fit$theta), linewidth = 1) +
    scale_x_continuous(limits = lim) +
    labs(title = sprintf("Personen: geschätztes θ (n = %d · M = %.2f · SD = %.2f)",
                         nrow(d), mean(fit$theta), sd(fit$theta)),
         x = NULL, y = "Anzahl") +
    theme_minimal(base_size = 16)

  ord <- order(rowMeans(thr, na.rm = TRUE))
  items <- data.frame(
    item = factor(rep(neuro_short, 3), levels = neuro_short[ord]),
    schwelle = rep(c("1|2", "2|3", "3|4"), each = length(neuro_short)),
    theta = as.vector(thr)
  )
  p_item <- ggplot(items, aes(theta, item)) +
    geom_line(aes(group = item), colour = "grey75", linewidth = 1, na.rm = TRUE) +
    geom_label(aes(label = schwelle), size = 3.6, label.padding = unit(0.12, "lines"),
               na.rm = TRUE) +
    scale_x_continuous(limits = lim) +
    labs(title = "Items: Schwellen zwischen den Antwortkategorien",
         x = "θ (niedriger ← Neurotizismus → höher)", y = NULL,
         caption = "Schwelle k|k+1: ab hier ist eine Antwort ≥ k+1 wahrscheinlicher als ≤ k") +
    theme_minimal(base_size = 16)

  # beide Plots mit identischer x-Achse übereinander (gemeinsame Spaltenbreiten)
  g <- rbind(ggplotGrob(p_pers), ggplotGrob(p_item), size = "max")
  panels <- grep("^panel", g$layout$name)
  g$heights[unique(g$layout$t[panels])] <- unit(c(1, 2.2), "null")
  grid.newpage()
  grid.draw(g)
}

plot_summe_theta <- function(d) {
  fit <- fit_pcm(d)
  if (is.null(fit)) return(empty_plot(nrow(d), MIN_N_MODEL))
  df <- data.frame(summe = rowSums(d[neuro_vars]), theta = fit$theta)
  ggplot(df, aes(summe, theta)) +
    geom_point(size = 3.5, alpha = 0.6, position = position_jitter(width = 0.15, height = 0)) +
    scale_x_continuous(limits = c(10, 40), breaks = seq(10, 40, by = 5)) +
    labs(title = "Summenscore und geschätztes θ",
         x = "Summenscore (Likert, 10–40)", y = "θ (Partial-Credit-Modell)",
         subtitle = sprintf("n = %d · r = %.2f", nrow(df), cor(df$summe, df$theta)),
         caption = "Im Partial-Credit-/Rasch-Modell ist der Summenscore suffizient: gleiche Summe, gleiches θ")
}

# Rasch: dichotomisierte Items ---------------------------------------------------
plot_rasch <- function(d) {
  fit <- fit_rasch(d)
  if (is.null(fit)) return(empty_plot(nrow(d), MIN_N_MODEL))
  beta <- fit$d[, 1]
  lab <- sprintf("%s (β = %.1f)", neuro_short, beta)
  th <- seq(-4, 4, length.out = 200)
  long <- do.call(rbind, lapply(seq_along(beta), \(i) {
    data.frame(theta = th, p = plogis(fit$a * (th - beta[i])), item = lab[i])
  }))
  long$item <- factor(long$item, levels = lab[order(beta)])
  ggplot(long, aes(theta, p, colour = item)) +
    geom_hline(yintercept = 0.5, linetype = "dotted") +
    geom_line(linewidth = 1) +
    geom_rug(data = data.frame(theta = fit$theta), aes(x = theta), inherit.aes = FALSE,
             alpha = 0.5, length = unit(0.04, "npc")) +
    scale_colour_viridis_d(end = 0.92) +
    labs(title = "Rasch-Modell: „trifft eher/genau zu“ = 1",
         x = "θ (niedriger ← Neurotizismus → höher)",
         y = "P(Zustimmung)", colour = "Item (sortiert nach β)",
         subtitle = sprintf("n = %d · gemeinsame Steigung a = %.2f", nrow(d), fit$a),
         caption = "Striche unten: geschätztes θ der Teilnehmenden") +
    theme(legend.text = element_text(size = 13), legend.title = element_text(size = 15))
}

# Guttman: Skalogramm --------------------------------------------------------------
plot_guttman <- function(d) {
  x <- as.matrix(d[gutt_vars])
  k <- ncol(x)
  pop <- colMeans(x)
  io <- order(pop, decreasing = TRUE)
  x <- x[, io, drop = FALSE]
  score <- rowSums(x)
  po <- order(score, rowSums(sweep(x, 2, seq_len(k), `*`)))
  x <- x[po, , drop = FALSE]
  score <- score[po]
  ideal <- t(vapply(score, \(s) as.numeric(seq_len(k) <= s), numeric(k)))
  ideal <- matrix(ideal, ncol = k)
  fehler <- x != ideal
  cr <- 1 - sum(fehler) / length(x)
  n_perfekt <- sum(rowSums(fehler) == 0)

  item_lab <- sprintf("%s\n(%.0f %% ja)",
                      vapply(gutt_short[io], \(s) paste(strwrap(s, 12), collapse = "\n"), ""),
                      100 * pop[io])
  long <- data.frame(
    person = rep(seq_len(nrow(x)), k),
    item = factor(rep(item_lab, each = nrow(x)), levels = item_lab),
    antwort = factor(as.vector(x), 0:1, c("nein", "ja")),
    fehler = as.vector(fehler)
  )
  ggplot(long, aes(item, person, fill = antwort)) +
    geom_tile(colour = "white", linewidth = 0.3) +
    geom_point(data = long[long$fehler, ], shape = 4, size = 3, stroke = 1.2,
               colour = "#b02a37", show.legend = FALSE) +
    scale_fill_manual(values = c(nein = "grey90", ja = "grey35")) +
    scale_y_continuous(expand = c(0, 0)) +
    labs(title = "Guttman-Skalogramm",
         subtitle = sprintf("n = %d · Reproduzierbarkeit CR = %.2f · perfekte Muster: %d (%.0f %%)",
                            nrow(x), cr, n_perfekt, 100 * n_perfekt / nrow(x)),
         x = NULL, y = "Personen (sortiert nach Anzahl „ja“)", fill = NULL,
         caption = "×: Abweichung vom idealen Guttman-Muster · Faustregel: CR ≥ 0,90") +
    theme(axis.text.y = element_blank(), panel.grid = element_blank(),
          axis.text.x = element_text(size = 13))
}

ui <- fluidPage(
  tags$style(HTML("body { background: transparent; } .container-fluid { padding: 0; }")),
  plotOutput("plot", height = "560px")
)

server <- function(input, output, session) {
  raw <- reactiveFileReader(2000, session, DATA_FILE, \(f) read_data())

  params <- reactive(parseQueryString(session$clientData$url_search))

  dat <- reactive({
    d <- raw()
    w <- params()$w %||% default_welle()
    if (is.null(d)) return(NULL)
    if (w != "alle") d <- d[d$welle == w, , drop = FALSE]
    d[stats::complete.cases(d[all_vars]), , drop = FALSE]
  })

  output$plot <- renderPlot({
    d <- dat()
    n <- if (is.null(d)) 0 else nrow(d)
    if (n < MIN_N) return(empty_plot(n))
    p <- params()
    plot <- p$plot %||% "theta"
    model_plots <- c("kurven", "theta", "summe_theta", "rasch")
    if (plot %in% model_plots && n < MIN_N_MODEL) return(empty_plot(n, MIN_N_MODEL))
    fit_cache$current <- paste(p$w %||% default_welle(), paste(d$id, collapse = ""))

    adjust <- suppressWarnings(as.numeric(p$adjust %||% 1))
    if (is.na(adjust) || adjust <= 0) adjust <- 1
    item <- suppressWarnings(as.integer(p$item %||% 4))
    if (is.na(item) || item < 1 || item > length(neuro_vars)) item <- 4

    switch(plot,
      items       = plot_items(d),
      summe       = plot_summe(d, adjust, identical(p$hist, "1")),
      kurven      = plot_kurven(d, item),
      summe_theta = plot_summe_theta(d),
      rasch       = plot_rasch(d),
      guttman     = plot_guttman(d),
      draw_theta(d)
    )
  }, res = 96)
}

shinyApp(ui, server)
