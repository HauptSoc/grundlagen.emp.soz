library(shiny)
library(ggplot2)
library(dplyr)


# ---- Latente Verteilungen ------------------------------------------------

skew_normal_density <- function(x, location = 0, scale = 1, shape = 0) {
  z <- (x - location) / scale
  2 / scale * dnorm(z) * pnorm(shape * z)
}

distribution_shape <- function(dist_name) {
  switch(
    dist_name,
    "Normalverteilung" = 0,
    "Rechtsschief" = 6,
    "Linksschief" = -6,
    0
  )
}

interval_probabilities <- function(cuts, location = 0, scale = 1, shape = 0) {
  bounds <- c(-Inf, sort(cuts), Inf)

  probs <- vapply(
    seq_len(length(bounds) - 1),
    function(i) {
      integrate(
        f = function(x) {
          skew_normal_density(
            x = x,
            location = location,
            scale = scale,
            shape = shape
          )
        },
        lower = bounds[i],
        upper = bounds[i + 1]
      )$value
    },
    numeric(1)
  )

  probs / sum(probs)
}

latent_plot_data <- function(cuts, location = 0, scale = 1, shape = 0,
                             x_min = -5, x_max = 5, step = 0.01) {
  x <- seq(x_min, x_max, by = step)
  y <- skew_normal_density(x, location = location, scale = scale, shape = shape)

  cuts_sorted <- sort(unique(cuts))
  bounds <- c(-Inf, cuts_sorted, Inf)

  groups <- cut(
    x,
    breaks = bounds,
    labels = seq_len(length(bounds) - 1),
    include.lowest = TRUE,
    right = TRUE
  )

  data.frame(
    x = x,
    y = y,
    response = factor(groups, levels = seq_len(length(bounds) - 1))
  )
}

# Beschriftungen; "b5t" bezieht die App auf die Neurotizismus-Skala des B5T (Vorlesung 5)
LABELS <- list(
  default = list(
    latent_title = "Latente Verteilung", latent_x = "Latente Werte",
    bar_title = "Beobachtete Verteilung", bar_x = "Likert Response", bar_y = "% Responses",
    categories = NULL
  ),
  b5t = list(
    latent_title = "Latenter Neurotizismus", latent_x = "Neurotizismus (latent)",
    bar_title = "Beobachtete Antworten", bar_x = "Antwort", bar_y = "% der Antworten",
    categories = c("trifft gar\nnicht zu", "trifft eher\nnicht zu", "trifft\neher zu", "trifft\ngenau zu")
  )
)

make_density_plot <- function(cuts, location = 0, scale = 1, shape = 0,
                              lab = LABELS$default) {
  df <- latent_plot_data(
    cuts = cuts,
    location = location,
    scale = scale,
    shape = shape
  )

  k <- length(sort(unique(cuts))) + 1
  cols <- c("#440154", "#3B528B", "#21918C", "#5DC863", "#FDE725")[seq_len(k)]

  ggplot(df, aes(x = x, y = y, fill = response, group = response)) +
    geom_area(alpha = 0.95) +
    geom_vline(
      xintercept = sort(unique(cuts)),
      linetype = "dashed",
      linewidth = 0.7,
      color = "grey20"
    ) +
    labs(
      title = lab$latent_title,
      x = lab$latent_x,
      y = "Dichte",
      fill = "Antwort"
    ) +
    scale_fill_manual(values = cols) +
    coord_cartesian(xlim = c(-5, 5)) +
    theme_minimal(base_size = 16) +
    theme(legend.position = "none")
}

make_bar_plot <- function(cuts, location = 0, scale = 1, shape = 0,
                          lab = LABELS$default) {
  probs <- interval_probabilities(
    cuts = cuts,
    location = location,
    scale = scale,
    shape = shape
  )

  resp_labels <- if (length(lab$categories) == length(probs)) lab$categories else seq_along(probs)
  df <- data.frame(
    response = factor(resp_labels, levels = resp_labels),
    prob = probs
  )

  cols <- c("#440154", "#3B528B", "#21918C", "#5DC863", "#FDE725")[seq_len(nrow(df))]

  ggplot(df, aes(x = response, y = 100 * prob, fill = response)) +
    geom_col(width = 0.9) +
    geom_text(
      aes(label = sprintf("%.1f%%", 100 * prob)),
      vjust = -0.3,
      size = 7
    ) +
    scale_fill_manual(values = cols) +
    labs(
      title = lab$bar_title,
      x = lab$bar_x,
      y = lab$bar_y
    ) +
    expand_limits(y = max(100 * df$prob) + 8) +
    theme_minimal(base_size = 16) +
    theme(legend.position = "none")
}

# ---- UI ------------------------------------------------------------------

ui <- fluidPage(
  titlePanel("Latente und beobachtete Werte"),

  sidebarLayout(
    sidebarPanel(
      selectInput(
        inputId = "dist",
        label = "Latente Verteilung",
        choices = c("Normalverteilung", "Rechtsschief", "Linksschief"),
        selected = "Normalverteilung"
      ),

      sliderInput(
        inputId = "location",
        label = "Lage (Mittelpunkt)",
        min = -2,
        max = 2,
        value = 0,
        step = 0.1
      ),

      sliderInput(
        inputId = "scale",
        label = "Skalierung",
        min = 0.5,
        max = 2.5,
        value = 1,
        step = 0.1
      ),

      tags$hr(),

      h4("Cutpoints"),

      checkboxInput(
        inputId = "equidist",
        label = "Äquidistante Cutpoints",
        value = FALSE
      ),

      # Äquidistante Steuerung (nur sichtbar wenn equidist = TRUE)
      conditionalPanel(
        condition = "input.equidist == true",
        sliderInput(
          inputId = "eq_start",
          label = "Erster Cutpoint",
          min = -4,
          max = 2,
          value = -2,
          step = 0.1
        ),
        sliderInput(
          inputId = "eq_spacing",
          label = "Abstand zwischen Cutpoints",
          min = 0.2,
          max = 3,
          value = 1,
          step = 0.1
        )
      ),

      # Individuelle Slider (nur sichtbar wenn equidist = FALSE)
      conditionalPanel(
        condition = "input.equidist == false",
        sliderInput("cut1", "Cutpoint 1", min = -4, max = 4, value = -2.5, step = 0.1),
        sliderInput("cut2", "Cutpoint 2", min = -4, max = 4, value = -0.5, step = 0.1),
        sliderInput("cut3", "Cutpoint 3", min = -4, max = 4, value =  0.8, step = 0.1),
        # Cutpoint 4 nur bei 5 Kategorien (URL-Parameter k, Default 5)
        conditionalPanel(
          condition = "output.n_cuts >= 4",
          sliderInput("cut4", "Cutpoint 4", min = -4, max = 4, value =  2.0, step = 0.1)
        )
      ),

      helpText(textOutput("cut_help", inline = TRUE))
    ),

    mainPanel(
      uiOutput("plots")
    )
  )
)

# Optionale URL-Parameter (ohne Parameter verhält sich die App wie bisher):
#   k      = Anzahl der Antwortkategorien, 4 oder 5 (Default 5)
#   labels = b5t  -> Beschriftung für die Neurotizismus-Skala des B5T
#   cuts   = Startwerte der Cutpoints, z. B. cuts=-1.5,-0.3,0.9
#   h      = Höhe beider Plots in Pixeln zusammen (Default 680)
#   compact = 1 -> kompakte Darstellung für iframes

# ---- Server --------------------------------------------------------------

server <- function(input, output, session) {

  query <- isolate(parseQueryString(session$clientData$url_search))
  k <- suppressWarnings(as.integer(query$k %||% 5))
  if (is.na(k) || !k %in% 4:5) k <- 5
  n_cuts <- k - 1
  lab <- LABELS[[if (identical(query$labels, "b5t")) "b5t" else "default"]]
  h <- suppressWarnings(as.numeric(query$h %||% 680))
  if (is.na(h) || h < 300) h <- 680

  # Kompakte Darstellung für iframes in Folien: Titel und Slider-Skalen ausblenden
  if (identical(query$compact, "1")) {
    insertUI("head", where = "beforeEnd", immediate = TRUE, ui = tags$style(HTML("
      h2 { display: none; }
      .well { padding: 10px 14px; margin-top: 6px; }
      .form-group { margin-bottom: 4px; }
      .irs-grid { display: none; }
      .irs--shiny { height: 34px; }
      h4 { margin: 6px 0; }
      hr { margin: 8px 0; }
    ")))
  }

  output$n_cuts <- renderText(n_cuts)
  outputOptions(output, "n_cuts", suspendWhenHidden = FALSE)
  output$cut_help <- renderText(
    sprintf("Die %s Cutpoints werden intern sortiert.", c("drei", "vier")[n_cuts - 2])
  )

  start_cuts <- suppressWarnings(as.numeric(strsplit(query$cuts %||% "", ",")[[1]]))
  if (length(start_cuts) == n_cuts && !anyNA(start_cuts)) {
    for (i in seq_len(n_cuts)) updateSliderInput(session, paste0("cut", i), value = start_cuts[i])
  }

  output$plots <- renderUI(tagList(
    plotOutput("density_plot", height = paste0(round(h * 0.53), "px")),
    plotOutput("bar_plot", height = paste0(round(h * 0.47), "px"))
  ))

  current_cuts <- reactive({
    if (isTRUE(input$equidist)) {
      # Äquidistante Cutpoints: Start + weitere im gleichen Abstand
      start   <- input$eq_start
      spacing <- input$eq_spacing
      start + (seq_len(n_cuts) - 1) * spacing
    } else {
      sort(c(input$cut1, input$cut2, input$cut3, input$cut4)[seq_len(n_cuts)])
    }
  })

  current_shape <- reactive({
    distribution_shape(input$dist)
  })

  output$density_plot <- renderPlot({
    make_density_plot(
      cuts = current_cuts(),
      location = input$location,
      scale = input$scale,
      shape = current_shape(),
      lab = lab
    )
  })

  output$bar_plot <- renderPlot({
    make_bar_plot(
      cuts = current_cuts(),
      location = input$location,
      scale = input$scale,
      shape = current_shape(),
      lab = lab
    )
  })
}

shinyApp(ui, server)