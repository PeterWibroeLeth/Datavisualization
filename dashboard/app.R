# =============================================================================
# DV_E26 Group 9 - Wildlife Strikes on US Civil Aircraft
# -----------------------------------------------------------------------------
# First version for the 4 Dec presentation: global filters + graphs 1, 2, 3, 4,
# 6 and 7 from the proposal plan. Remaining graphs (5 animated map, 8 box plot,
# 9 AI graph, 10 size x damage, 11 D3 aircraft, 12 effect) get added later.
#
# Data: data/clean.csv, made by ../data-prep/clean_data.py from the raw FAA export
# (TX/CA/NY/IL, 1990-2025, corrected variable types).
#
# Install once in RStudio:
#   install.packages(c("shiny", "tidyverse", "plotly"))
# Run: open this file in RStudio and click "Run App".
# =============================================================================

library(shiny)
library(tidyverse)
library(plotly)

# ---- Data ------------------------------------------------------------------
# guess_max = Inf: readr looks at every row before deciding a column type,
# so sparse TRUE/FALSE columns are read as logical, not character.
dat <- read_csv(
  "data/clean.csv",
  guess_max = Inf,
  show_col_types = FALSE,
  col_types = cols(
    INDEX_NR = col_character(),     # identifier -> categorical nominal
    AIRPORT_ID = col_character(),
    SPECIES_ID = col_character(),
    AC_MASS = col_character(),      # mass class 1-5 -> ordinal, not a number
    NUM_STRUCK = col_character(),   # binned count -> ordinal
    INCIDENT_DATE = col_date(),
    HOUR = col_integer(),
    .default = col_guess()
  )
) %>%
  mutate(
    # Ordered factors = categorical ordinal (lecture 3)
    FLYWAY = factor(FLYWAY, levels = c("Pacific", "Central", "Mississippi", "Atlantic")),
    MONTH = factor(month.abb[INCIDENT_MONTH], levels = month.abb, ordered = TRUE),
    TIME_OF_DAY = factor(TIME_OF_DAY, levels = c("Dawn", "Day", "Dusk", "Night"), ordered = TRUE),
    SIZE = factor(SIZE, levels = c("Small", "Medium", "Large"), ordered = TRUE),
    NUM_STRUCK = factor(NUM_STRUCK, levels = c("1", "2-10", "11-100", "More than 100"), ordered = TRUE),
    AC_MASS = factor(AC_MASS, levels = as.character(1:5), ordered = TRUE),
    DAMAGE_LEVEL = factor(DAMAGE_LEVEL,
                          levels = c("None", "Minor", "Uncertain", "Substantial", "Destroyed"),
                          ordered = TRUE)
  )

# One fixed colour per flyway, used on every tab (Okabe-Ito, colour-blind safe, L2a)
flyway_cols <- c(Pacific = "#0072B2", Central = "#E69F00",
                 Mississippi = "#009E73", Atlantic = "#CC79A7")

year_range <- range(dat$INCIDENT_YEAR)

# ---- UI --------------------------------------------------------------------
ui <- navbarPage(
  title = "Wildlife strikes on US civil aircraft",

  header = fluidRow(
    column(12,
      wellPanel(
        fluidRow(
          column(5, checkboxGroupInput("flyway", "Flyway (state)",
            choices = c("Pacific (CA)" = "Pacific", "Central (TX)" = "Central",
                        "Mississippi (IL)" = "Mississippi", "Atlantic (NY)" = "Atlantic"),
            selected = levels(dat$FLYWAY), inline = TRUE)),
          column(5, sliderInput("years", "Years", min = year_range[1], max = year_range[2],
                                value = year_range, step = 1, sep = "")),
          column(2, checkboxInput("damaging", "Damaging strikes only", FALSE))
        )
      )
    )
  ),

  tabPanel("Overview",
    fluidRow(column(12, tableOutput("key_numbers"))),
    fluidRow(
      column(6, plotlyOutput("g1_trend", height = "420px")),
      column(6, plotlyOutput("g2_flyway", height = "420px"))
    )
  ),

  tabPanel("When",
    fluidRow(
      column(6, plotlyOutput("g3_heatmap", height = "480px")),
      column(6, plotlyOutput("g4_month_flyway", height = "480px"))
    )
  ),

  tabPanel("Where",
    fluidRow(
      column(7, plotlyOutput("g6_map", height = "480px")),
      column(5, plotlyOutput("g7_phase", height = "480px"))
    )
  ),

  tabPanel("About",
    h4("Data"),
    p("FAA National Wildlife Strike Database, filtered to Texas, California, New York",
      "and Illinois, 1990-2025. Reporting is voluntary, so rising counts partly reflect",
      "better reporting, not only more strikes."),
    downloadButton("dl_manual", "Download the user manual (PDF)")
  )
)

# ---- Server ----------------------------------------------------------------
server <- function(input, output, session) {

  # One shared filtered dataset feeds every graph (linked views, L9)
  filtered <- reactive({
    d <- dat %>%
      filter(FLYWAY %in% input$flyway,
             between(INCIDENT_YEAR, input$years[1], input$years[2]))
    if (input$damaging) d <- d %>% filter(INDICATED_DAMAGE)
    d
  })

  output$key_numbers <- renderTable({
    d <- filtered()
    tibble(
      Strikes = format(nrow(d), big.mark = ","),
      `Damaging strikes` = format(sum(d$INDICATED_DAMAGE, na.rm = TRUE), big.mark = ","),
      `% damaging` = sprintf("%.1f%%", 100 * mean(d$INDICATED_DAMAGE, na.rm = TRUE)),
      Airports = n_distinct(d$AIRPORT_ID),
      Species = n_distinct(d$SPECIES[d$SPECIES_KNOWN])
    )
  })

  # G1 (Q1): all vs damaging strikes per year. Small multiples with their own
  # y-axis, because damaging strikes (~6%) vanish on a shared axis. No dual axis (L9).
  output$g1_trend <- renderPlotly({
    d <- filtered() %>%
      group_by(INCIDENT_YEAR) %>%
      summarise(`All strikes` = n(),
                `Damaging strikes` = sum(INDICATED_DAMAGE, na.rm = TRUE)) %>%
      pivot_longer(-INCIDENT_YEAR, names_to = "series", values_to = "n")
    p <- ggplot(d, aes(INCIDENT_YEAR, n)) +
      geom_line(linewidth = 0.9, colour = "grey30") +
      facet_wrap(~series, ncol = 1, scales = "free_y") +
      expand_limits(y = 0) +
      labs(title = "Reported strikes have risen sharply since 1990",
           x = NULL, y = "Strikes per year") +
      theme_minimal()
    ggplotly(p)
  })

  # G2 (Q1): strikes per year by flyway
  output$g2_flyway <- renderPlotly({
    d <- filtered() %>% count(INCIDENT_YEAR, FLYWAY)
    p <- ggplot(d, aes(INCIDENT_YEAR, n, colour = FLYWAY)) +
      geom_line(linewidth = 0.9) +
      scale_colour_manual(values = flyway_cols) +
      expand_limits(y = 0) +
      labs(title = "Strikes per year by flyway", x = NULL, y = "Strikes per year",
           colour = NULL) +
      theme_minimal()
    ggplotly(p)
  })

  # G3 (Q2): month x hour heatmap. Sequential single-hue colour (L2a).
  # TIME is missing for ~40% of records, so n is shown in the title.
  output$g3_heatmap <- renderPlotly({
    d <- filtered() %>% filter(!is.na(HOUR)) %>% count(MONTH, HOUR, .drop = FALSE)
    p <- ggplot(d, aes(MONTH, HOUR, fill = n)) +
      geom_tile() +
      scale_fill_distiller(palette = "Blues", direction = 1) +
      scale_y_continuous(breaks = seq(0, 23, 3)) +
      labs(title = paste0("When strikes happen (n = ", format(sum(d$n), big.mark = ","),
                          " with known time)"),
           x = NULL, y = "Hour of day (local)", fill = "Strikes") +
      theme_minimal()
    ggplotly(p)
  })

  # G4 (Q2): strikes per month, one panel per flyway (small multiples, L8a)
  output$g4_month_flyway <- renderPlotly({
    d <- filtered() %>% count(FLYWAY, MONTH)
    p <- ggplot(d, aes(MONTH, n, fill = FLYWAY)) +
      geom_col() +
      facet_wrap(~FLYWAY, ncol = 2) +
      scale_fill_manual(values = flyway_cols, guide = "none") +
      scale_x_discrete(labels = substr(month.abb, 1, 1)) +
      labs(title = "Strikes per month, by flyway", x = NULL, y = "Strikes") +
      theme_minimal()
    ggplotly(p)
  })

  # G6 (Q3): strikes per airport. Marker area proportional to n (diameter ~ sqrt(n)).
  output$g6_map <- renderPlotly({
    d <- filtered() %>%
      filter(!is.na(LATITUDE), !is.na(LONGITUDE)) %>%
      group_by(AIRPORT_ID, AIRPORT, FLYWAY) %>%
      summarise(n = n(), LATITUDE = first(LATITUDE), LONGITUDE = first(LONGITUDE),
                .groups = "drop") %>%
      mutate(size = 45 * sqrt(n) / sqrt(max(n)))
    plot_geo(d, lat = ~LATITUDE, lon = ~LONGITUDE) %>%
      add_markers(color = ~FLYWAY, colors = flyway_cols,
                  marker = list(size = ~size, sizemode = "diameter", opacity = 0.6,
                                line = list(width = 0.5, color = "white")),
                  text = ~paste0(AIRPORT, " (", AIRPORT_ID, ")<br>", n, " strikes"),
                  hoverinfo = "text") %>%
      layout(title = "Strikes per airport (raw counts reflect traffic)",
             geo = list(scope = "usa", showland = TRUE, landcolor = "#f2f2f2"))
  })

  # G7 (Q3): strikes by flight phase, sorted; damage share in the tooltip
  output$g7_phase <- renderPlotly({
    d <- filtered() %>%
      filter(!is.na(PHASE_OF_FLIGHT), PHASE_OF_FLIGHT != "Unknown") %>%
      group_by(PHASE_OF_FLIGHT) %>%
      summarise(n = n(), pct_dam = 100 * mean(INDICATED_DAMAGE, na.rm = TRUE)) %>%
      mutate(PHASE_OF_FLIGHT = fct_reorder(PHASE_OF_FLIGHT, n))
    p <- ggplot(d, aes(n, PHASE_OF_FLIGHT,
                       text = paste0(PHASE_OF_FLIGHT, ": ", n, " strikes, ",
                                     sprintf("%.1f", pct_dam), "% damaging"))) +
      geom_col(fill = "grey40") +
      labs(title = paste0("Approach is the most common phase (n = ",
                          format(sum(d$n), big.mark = ","), " with known phase)"),
           x = "Strikes", y = NULL) +
      theme_minimal()
    ggplotly(p, tooltip = "text")
  })

  output$dl_manual <- downloadHandler(
    filename = function() "DV_E26_group09_manual.pdf",
    content = function(file) {
      if (file.exists("www/manual.pdf")) {
        file.copy("www/manual.pdf", file)
      } else {
        writeLines("Manual not added yet - place the report PDF at www/manual.pdf.", file)
      }
    }
  )
}

shinyApp(ui, server)
