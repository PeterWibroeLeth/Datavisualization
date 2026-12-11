# =============================================================================
# DV project - starter Shiny dashboard
# -----------------------------------------------------------------------------
# Runs out of the box with the gapminder data so you can see the structure,
# then swap in your own data in load_data().
#
# Layout (one tab per group of questions keeps the report easy to write):
#   Overview  - what the dashboard is, key numbers
#   Explore   - filters driving several linked graphs
#   Trends    - time series + animated graph
#   Custom    - the bespoke (D3 / hand-drawn) visualization
#   AI graph  - the AI-generated graph, with its documentation
#   About     - data source + download-manual button
#
# Folder layout:
#   app.R, data/clean.csv, www/animation.gif, www/manual.pdf, custom.js
# Install once:
#   install.packages(c("shiny", "tidyverse", "plotly", "gapminder"))
# =============================================================================

library(shiny)
library(tidyverse)
library(plotly)

# ---- Data ------------------------------------------------------------------
load_data <- function() {
  if (file.exists("data/clean.csv")) {
    read_csv("data/clean.csv", show_col_types = FALSE)
  } else {
    # Placeholder so the template runs; replace with your dataset.
    gapminder::gapminder %>%
      rename(group = continent, entity = country, time = year,
             x = gdpPercap, y = lifeExp, size = pop)
  }
}
dat <- load_data()

groups <- sort(unique(as.character(dat$group)))
time_range <- range(dat$time)

# ---- UI --------------------------------------------------------------------
ui <- navbarPage(
  title = "DV E26 - Group 09",

  tabPanel("Overview",
    fluidRow(column(8,
      h3("What this dashboard shows"),
      p("One paragraph: the data, the questions, how to navigate."),
      tableOutput("key_numbers")
    ))
  ),

  tabPanel("Explore",
    sidebarLayout(
      sidebarPanel(
        checkboxGroupInput("groups", "Groups", choices = groups, selected = groups),
        sliderInput("time", "Time", min = time_range[1], max = time_range[2],
                    value = time_range[2], step = 1, sep = "")
      ),
      mainPanel(
        plotlyOutput("scatter", height = "380px"),   # quant x quant
        fluidRow(
          column(6, plotOutput("box", height = "300px")),   # cat x quant
          column(6, plotOutput("hist", height = "300px"))   # univariate quant
        ),
        plotOutput("bar", height = "300px")          # univariate cat / ranking
      )
    )
  ),

  tabPanel("Trends",
    fluidRow(column(12,
      plotlyOutput("trend", height = "380px"),
      h4("Animated view"),
      # Pre-render with gganimate (see make_animations.R) for speed:
      # tags$img(src = "animation.gif", width = "100%"),
      plotlyOutput("animated", height = "450px")   # plotly frame-based animation
    ))
  ),

  tabPanel("Custom",
    h4("Our custom visualization"),
    p("Bespoke design - see report section 4."),
    # library(r2d3); d3Output("custom", height = "500px")
    p(em("Placeholder: add the D3 (r2d3) or hand-drawn visualization here."))
  ),

  tabPanel("AI graph",
    h4("AI-generated graph"),
    p("Platform, prompts (verbatim) and the question it answers - also in the report."),
    plotOutput("ai_graph", height = "380px")
  ),

  tabPanel("About",
    h4("Data"),
    p("Source, link, licence, retrieval date."),
    downloadButton("dl_manual", "Download the user manual (PDF)")
  )
)

# ---- Server ----------------------------------------------------------------
server <- function(input, output, session) {

  # Filter once, reuse in every output.
  filtered <- reactive({
    dat %>% filter(group %in% input$groups)
  })
  snapshot <- reactive({
    filtered() %>% filter(time == input$time)
  })

  output$key_numbers <- renderTable({
    tibble(
      Records  = nrow(dat),
      Entities = n_distinct(dat$entity),
      Groups   = n_distinct(dat$group),
      Period   = paste(time_range, collapse = "-")
    )
  })

  output$scatter <- renderPlotly({
    p <- ggplot(snapshot(), aes(x, y, color = group, size = size, text = entity)) +
      geom_point(alpha = 0.6) +
      scale_x_log10() +
      scale_color_viridis_d() +
      labs(x = "x (log scale)", y = "y", color = NULL, size = NULL) +
      theme_minimal()
    ggplotly(p, tooltip = c("text", "x", "y"))
  })

  output$box <- renderPlot({
    ggplot(snapshot(), aes(group, y)) +
      geom_boxplot(outlier.shape = NA) +
      geom_jitter(width = 0.2, alpha = 0.3) +
      labs(x = NULL, y = "y") +
      theme_minimal()
  })

  output$hist <- renderPlot({
    ggplot(snapshot(), aes(y)) +
      geom_histogram(bins = 25) +
      labs(x = "y", y = "Count") +
      theme_minimal()
  })

  output$bar <- renderPlot({
    snapshot() %>%
      slice_max(y, n = 10) %>%
      ggplot(aes(x = y, y = fct_reorder(entity, y), fill = group)) +
      geom_col() +
      scale_fill_viridis_d() +
      labs(x = "y", y = NULL, fill = NULL, title = "Top 10") +
      theme_minimal()
  })

  output$trend <- renderPlotly({
    d <- filtered() %>%
      group_by(group, time) %>%
      summarize(y = mean(y, na.rm = TRUE), .groups = "drop")
    p <- ggplot(d, aes(time, y, color = group)) +   # color = group avoids whipsawing
      geom_line(linewidth = 1) +
      scale_color_viridis_d() +
      labs(x = NULL, y = "Mean y", color = NULL) +
      theme_minimal()
    ggplotly(p)
  })

  output$animated <- renderPlotly({
    # Marker size is computed by hand: plotly's own `size =` mapping floods
    # the console with harmless "line.width" warnings on every frame.
    plot_ly(filtered(), x = ~x, y = ~y, color = ~group, colors = "viridis",
            frame = ~time, text = ~entity, hoverinfo = "text",
            type = "scatter", mode = "markers",
            marker = list(size = ~scales::rescale(sqrt(size), to = c(4, 40)),
                          opacity = 0.7)) %>%
      layout(xaxis = list(type = "log", title = "x (log scale)"),
             yaxis = list(title = "y"))
  })

  output$ai_graph <- renderPlot({
    # Paste the AI-generated plotting code here, unchanged or with documented edits.
    ggplot(snapshot(), aes(x, y)) + geom_point() + theme_minimal()
  })

  output$dl_manual <- downloadHandler(
    filename = function() "DV_E26_group09_manual.pdf",
    content  = function(file) {
      if (file.exists("www/manual.pdf")) {
        file.copy("www/manual.pdf", file)
      } else {
        writeLines("Manual not added yet - place the report PDF at www/manual.pdf.", file)
      }
    }
  )
}

shinyApp(ui, server)
