# =============================================================================
# DV_E26 Group 9 - Wildlife Strikes on US Civil Aircraft
# -----------------------------------------------------------------------------
# Version 4 (Dec 2026): dark "glass" dashboard. bslib layout + www/styles.css,
# echarts4r charts, Leaflet maps, r2d3 for the custom aircraft (www/aircraft.js).
# Built: G0-G8, G10, G11, G12. Still to add: G9 (the AI-generated graph).
#
# Data: data/clean.csv, made by ../data-prep/clean_data.py from the raw FAA export
# (TX/CA/NY/IL, 1990-2025, corrected variable types, fixed airport coordinates).
#
# Install once in RStudio:
#   install.packages(c("shiny", "bslib", "bsicons", "dplyr", "tidyr", "readr",
#                      "echarts4r", "leaflet", "r2d3"))
# Run: open this file in RStudio and click "Run App". Host: see ../deploy/README.md
# =============================================================================

library(shiny)
library(bslib)
library(bsicons)
library(dplyr)
library(tidyr)
library(readr)
library(echarts4r)
library(leaflet)
library(htmltools)
library(r2d3)
# r2d3 paints a white background by default; let the dark card show through
options(r2d3.theme = list(background = "transparent", foreground = "#e6e8ea"))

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

year_range <- range(dat$INCIDENT_YEAR)

# ---- Design tokens (mirror www/styles.css) -----------------------------------
# One fixed colour per flyway on every tab. Validated for the dark card surface
# (#171a1d) with the dataviz palette checker: lightness band, chroma, adjacent CVD
# and normal-vision separation all pass. Flyways are also always named (chips,
# legends, line-end labels), so identity never rests on colour alone.
# Colour follows the flyway, never its rank: deselecting one never repaints the rest.
flyway_cols  <- c(Pacific = "#338ced", Central = "#d28e05",
                  Mississippi = "#e24d8b", Atlantic = "#9887ef")
flyway_state <- c(Pacific = "California", Central = "Texas",
                  Mississippi = "Illinois", Atlantic = "New York")
flyway_abbr  <- c(Pacific = "CA", Central = "TX", Mississippi = "IL", Atlantic = "NY")
accent    <- "#4ade80"   # "all strikes" series + UI accent (no flyway uses green)
text_col  <- "#e6e8ea"
muted_col <- "#8a9096"
faint_col <- "#5b6168"
grid_col  <- "rgba(255,255,255,0.06)"
card_bg   <- "#171a1d"
# Sequential single hue (mint), dark -> bright: low values recede into the dark surface
seq_ramp  <- c("#1c2b25", "#1d4a35", "#217046", "#2b9a5a", "#4ade80", "#b9f6cf")

fmt_n  <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)
js_num <- function(expr) sprintf("Number(%s).toLocaleString('en-US')", expr)

area_fill <- function(rgb) list(
  color = list(type = "linear", x = 0, y = 0, x2 = 0, y2 = 1,
               colorStops = list(list(offset = 0, color = sprintf("rgba(%s,0.42)", rgb)),
                                 list(offset = 1, color = sprintf("rgba(%s,0.02)", rgb)))))

# Dark hover tooltip used by every chart
dark_tip <- function(e, trigger = "axis", formatter = NULL) {
  args <- list(e, trigger = trigger, confine = TRUE,
               backgroundColor = "rgba(30,34,38,0.96)", borderColor = "rgba(255,255,255,0.08)",
               borderWidth = 1, padding = c(8, 12),
               textStyle = list(color = text_col, fontSize = 12),
               extraCssText = "border-radius:10px;box-shadow:0 8px 24px rgba(0,0,0,.45);",
               axisPointer = list(type = "line", lineStyle = list(color = "rgba(255,255,255,0.25)")))
  if (!is.null(formatter)) args$formatter <- htmlwidgets::JS(formatter)
  do.call(e_tooltip, args)
}

# Shared echarts styling: recessive axes/grid, thin marks, and a
# "save as image" button (handy for report screenshots). Legend hidden unless
# `legend` gives e_legend() arguments (lines are labelled directly instead).
ec_style <- function(e, trigger = "axis", formatter = NULL, legend = NULL) {
  e <- if (is.null(legend)) e_legend(e, show = FALSE) else do.call(e_legend, c(list(e), legend))
  e %>%
    e_text_style(fontFamily = "Inter, system-ui, sans-serif", color = muted_col) %>%
    e_animation(duration = 500) %>%
    e_toolbox(right = 6, top = 0, iconStyle = list(borderColor = faint_col)) %>%
    e_toolbox_feature(feature = "saveAsImage", title = "Save as PNG", backgroundColor = card_bg) %>%
    dark_tip(trigger, formatter)
}
ec_axes <- function(e) {
  e %>%
    e_x_axis(axisLine = list(lineStyle = list(color = "rgba(255,255,255,0.12)")),
             axisTick = list(show = FALSE), axisLabel = list(color = muted_col),
             splitLine = list(show = FALSE)) %>%
    e_y_axis(axisLine = list(show = FALSE), axisLabel = list(color = muted_col),
             nameTextStyle = list(color = muted_col),
             splitLine = list(lineStyle = list(color = grid_col)))
}

theme <- bs_theme(
  version = 5,
  bg = "#0b0d0f", fg = text_col,
  primary = accent, secondary = "#2a2f35",
  base_font = font_google("Inter", local = FALSE),
  "border-radius" = "0.75rem"
)

dot <- function(col) tags$span(class = "dot", style = sprintf("background:%s", col))

# Dark basemap shared by the two maps (G5, G6), zoomed to the four states
base_map <- function() {
  leaflet(options = leafletOptions(zoomSnap = 0.25, minZoom = 3)) %>%
    addTiles(urlTemplate = "https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}",
             attribution = "Tiles &copy; Esri &mdash; Esri, DeLorme, NAVTEQ",
             options = tileOptions(maxZoom = 16)) %>%
    fitBounds(-124.5, 25.5, -71.8, 45.1)
}

flyway_choice_names <- lapply(names(flyway_cols), function(f)
  tags$span(dot(flyway_cols[[f]]), sprintf("%s · %s", f, flyway_abbr[[f]])))

chart_card <- function(title, note, ..., height = NULL) {
  card(
    full_screen = TRUE, height = height,
    card_header(tags$div(tags$div(class = "card-title", title),
                         tags$div(class = "card-note", note))),
    card_body(..., padding = c(0, 12, 8, 12))
  )
}

pages <- c(Overview = "grid-1x2", When = "clock", Where = "geo-alt",
           Wildlife = "bug", Consequences = "airplane", About = "info-circle")
page_meta <- list(
  Overview = c("Has the problem grown, or just the reporting?",
               "Reported strikes rose about 7×, damaging strikes only about 2×."),
  When     = c("When do strikes happen?",
               "Months and hours of the day, and whether peaks follow bird migration."),
  Where    = c("Where do strikes happen?",
               "Airports and flight phases. Busy airports get more strikes because they have more flights."),
  Wildlife = c("Which animals cause the damage?",
               "Bigger animals are far more likely to damage the aircraft."),
  Consequences = c("What happens to the aircraft?",
                   "Which parts get hit on a commercial jet, and what the strike does to the flight."),
  About    = c("About this dashboard", "Data source, clean-up and the user manual.")
)

# ---- UI --------------------------------------------------------------------
ui <- page_sidebar(
  theme = theme,
  fillable = FALSE,
  window_title = "Wildlife strikes on US civil aircraft · Group 9",
  sidebar = sidebar(
    width = 230, open = "desktop", bg = "#0f1214",
    tags$div(class = "brand", tags$span(class = "brand-mark", bs_icon("feather")), "Wildlife Strikes"),
    tags$nav(class = "nav-rail",
      lapply(names(pages), function(p)
        tags$a(href = "#", `data-page` = p, class = if (p == "Overview") "active",
               bs_icon(pages[[p]]), p))
    ),
    tags$div(class = "rail-foot",
             downloadButton("dl_manual", "Download manual", class = "btn-pill w-100 mb-3",
                            icon = icon("file-arrow-down")),
             "FAA National Wildlife Strike Database, 1990–2025.", tags$br(),
             "DV_E26 · Group 9")
  ),
  tags$head(
    tags$link(rel = "stylesheet", href = "styles.css"),
    tags$script(HTML("
      $(document).on('click', '.nav-rail a[data-page]', function(e) {
        e.preventDefault();
        Shiny.setInputValue('nav', $(this).data('page'), {priority: 'event'});
      });
      $(document).on('shiny:connected', function() {
        Shiny.addCustomMessageHandler('set-active', function(p) {
          $('.nav-rail a').removeClass('active');
          $('.nav-rail a[data-page=\"' + p + '\"]').addClass('active');
        });
      });
    "))
  ),

  # Filters: one row above the charts; they update every graph on every page
  tags$div(class = "topbar",
    tags$div(class = "chips",
             checkboxGroupInput("flyway", NULL, inline = TRUE,
                                choiceNames = flyway_choice_names,
                                choiceValues = names(flyway_cols),
                                selected = names(flyway_cols))),
    tags$div(class = "year-filter",
             sliderInput("years", "Years", min = year_range[1], max = year_range[2],
                         value = year_range, step = 1, sep = "", ticks = FALSE)),
    tags$div(class = "switch-filter", input_switch("damaging", "Damaging only", FALSE))
  ),
  tags$h1(class = "page-title", textOutput("page_title", inline = TRUE)),
  tags$div(class = "page-sub", textOutput("page_sub", inline = TRUE)),

  navset_hidden(
    id = "pages",

    # ---------------- Overview ----------------
    nav_panel_hidden(
      "Overview",
      layout_columns(
        col_widths = c(4, 4, 4), fill = FALSE,
        card(card_header(tags$div(class = "card-title", "Strikes by flyway")),
             card_body(uiOutput("kpi_shares"), padding = c(2, 18, 6, 18), gap = 0), height = "230px"),
        card(card_header(tags$div(class = "card-title", "Reported strikes")),
             card_body(padding = c(0, 18, 8, 18),
                       tags$div(class = "kpi-big", textOutput("kpi_strikes", inline = TRUE)),
                       tags$div(class = "kpi-sub", uiOutput("kpi_strikes_sub", inline = TRUE)),
                       echarts4rOutput("kpi_spark", height = "72px")),
             height = "230px"),
        card(card_header(tags$div(class = "card-title", "Share of strikes that caused damage")),
             card_body(padding = c(0, 18, 8, 18),
                       tags$div(class = "kpi-big", textOutput("kpi_pct", inline = TRUE)),
                       tags$div(class = "kpi-sub", textOutput("kpi_pct_sub", inline = TRUE)),
                       echarts4rOutput("kpi_decades", height = "80px")),
             height = "230px")
      ),
      card(
        full_screen = TRUE, height = "470px",
        card_header(class = "d-flex justify-content-between align-items-start",
          tags$div(tags$div(class = "card-title", "G0 · Reported strikes per month"),
                   tags$div(class = "card-note", "Drag the slider under the chart, or scroll on it, to zoom")),
          tags$div(class = "range-btns",
                   radioButtons("range", NULL, inline = TRUE, selected = "All",
                                choices = c("5Y", "10Y", "20Y", "All")))
        ),
        card_body(echarts4rOutput("g0_monthly", height = "100%"), padding = c(0, 12, 6, 12))
      ),
      layout_columns(
        col_widths = c(5, 7), fill = FALSE,
        chart_card("G1 · Reports grew far faster than damage",
                   "Three panels, each with its own y-axis (no dual axis, L9)",
                   echarts4rOutput("g1_trend", height = "100%"), height = "460px"),
        chart_card("G2 · Strikes per year by flyway",
                   "Central (Texas) drives the growth since 2007",
                   echarts4rOutput("g2_flyway", height = "100%"), height = "460px")
      )
    ),

    # ---------------- When ----------------
    nav_panel_hidden(
      "When",
      layout_columns(
        col_widths = c(6, 6), fill = FALSE,
        chart_card("G3 · Strikes peak on summer and autumn mornings",
                   textOutput("g3_sub", inline = TRUE),
                   echarts4rOutput("g3_heatmap", height = "100%"), height = "720px"),
        chart_card("G4 · Strikes per month, one panel per flyway",
                   "Shared y-axis, so the panels compare directly (small multiples, L8a)",
                   uiOutput("g4_ui"), height = "720px")
      ),
      card(
        full_screen = TRUE, height = "640px",
        card_header(class = "map-toggle",
          tags$div(tags$div(class = "card-title", "G5 · Airports month by month"),
                   tags$div(class = "card-note",
                            "Animated: press ▶ under the slider. Strikes per airport in each calendar month,",
                            "summed over the selected years. Same bubble scale in every month.")),
          tags$div(class = "month-slider",
                   sliderInput("g5_month", NULL, min = 1, max = 12, value = 1, step = 1,
                               ticks = FALSE, width = "260px",
                               animate = animationOptions(interval = 1200, loop = TRUE)))
        ),
        card_body(leafletOutput("g5_map", height = "100%"), padding = 0)
      )
    ),

    # ---------------- Where ----------------
    nav_panel_hidden(
      "Where",
      layout_columns(
        col_widths = c(7, 5), fill = FALSE,
        card(
          full_screen = TRUE, height = "740px",
          card_header(class = "map-toggle",
            tags$div(tags$div(class = "card-title", "G6 · Strikes per airport"),
                     tags$div(class = "card-note", "Bubble area ∝ strikes · hover for details")),
            tags$div(class = "range-btns",
                     radioButtons("map_metric", NULL, inline = TRUE, selected = "flyway",
                                  choiceNames = c("By flyway", "% damaging"),
                                  choiceValues = c("flyway", "pct")))
          ),
          card_body(leafletOutput("g6_map", height = "100%"), padding = 0)
        ),
        tags$div(
          chart_card("G7a · Most strikes happen on approach",
                     textOutput("g7_sub", inline = TRUE),
                     echarts4rOutput("g7_phase_n", height = "100%"), height = "362px"),
          chart_card("G7b · Climb and descent cause damage most often",
                     "% of strikes in each phase that caused damage (sorted separately)",
                     echarts4rOutput("g7_phase_pct", height = "100%"), height = "362px")
        )
      ),
      chart_card("G8 · Half of all climb and approach strikes happen below 500 ft",
                 textOutput("g8_sub", inline = TRUE),
                 echarts4rOutput("g8_height", height = "100%"), height = "460px")
    ),

    # ---------------- Wildlife ----------------
    nav_panel_hidden(
      "Wildlife",
      layout_columns(
        col_widths = c(6, 6), fill = FALSE,
        card(
          height = "520px",
          card_header(tags$div(tags$div(class = "card-title", "G9 · Species: how common vs how damaging"),
                               tags$div(class = "card-note", "The AI-generated graph (must-have 3)"))),
          card_body(class = "g9-wait",
                    tags$p("Not added yet. This graph is generated by an AI tool and documented",
                           "(prompts, platform, model and date) in the report and on the About page."))
        ),
        chart_card("G10 · Large animals cause damage far more often",
                   textOutput("g10_sub", inline = TRUE),
                   echarts4rOutput("g10_size", height = "100%"), height = "520px")
      )
    ),

    # ---------------- Consequences ----------------
    nav_panel_hidden(
      "Consequences",
      layout_columns(
        col_widths = c(7, 5), fill = FALSE,
        card(
          full_screen = TRUE, height = "620px",
          card_header(class = "map-toggle",
            tags$div(tags$div(class = "card-title", "G11 · Where birds hit a commercial jet"),
                     tags$div(class = "card-note", textOutput("g11_sub", inline = TRUE))),
            tags$div(class = "range-btns",
                     radioButtons("g11_metric", NULL, inline = TRUE, selected = "str",
                                  choiceNames = c("Struck", "Damaged"),
                                  choiceValues = c("str", "dam")))
          ),
          card_body(d3Output("g11_aircraft", height = "100%"), padding = c(0, 12, 8, 12))
        ),
        chart_card("G12 · Most strikes do not change the flight",
                   textOutput("g12_sub", inline = TRUE),
                   echarts4rOutput("g12_effect", height = "100%"), height = "620px")
      )
    ),

    # ---------------- About ----------------
    nav_panel_hidden(
      "About",
      layout_columns(
        col_widths = c(7, 5), fill = FALSE,
        card(
          card_header(tags$div(class = "card-title", "The data")),
          card_body(
            tags$p("FAA National Wildlife Strike Database, filtered to one state per migration",
                   "flyway: California (Pacific), Texas (Central), Illinois (Mississippi) and",
                   "New York (Atlantic), 1990–2025. 84,789 strikes, 67 variables."),
            tags$p("Reporting is voluntary, so rising counts partly reflect better reporting,",
                   "not only more strikes. Busy airports get more strikes because they have",
                   "more flights; without movement counts, raw counts cannot measure risk."),
            tags$p("Data fixes: two airports had wrong coordinates in the FAA export",
                   "(Del Rio, TX was placed in Iowa; Naper Aero Club, IL in Oregon).",
                   "They were corrected to the FAA airport reference points.")
          )
        ),
        card(
          card_header(tags$div(class = "card-title", "User manual")),
          card_body(
            tags$p("The project report doubles as the user manual. Use the",
                   tags$b("Download manual"), "button at the bottom of the menu on the left."),
            tags$p(class = "kpi-sub", "Tip: every chart has a download icon to save it as a PNG,",
                   "and the expand icon opens it full screen.")
          )
        )
      )
    )
  )
)

# ---- Server ----------------------------------------------------------------
server <- function(input, output, session) {

  # ---- Navigation (rail + deep links like ?tab=Where) ----
  current <- reactiveVal("Overview")
  go <- function(p) {
    if (!p %in% names(pages)) return()
    current(p); nav_select("pages", p); session$sendCustomMessage("set-active", p)
  }
  observeEvent(input$nav, go(input$nav))
  observe({
    tab <- parseQueryString(session$clientData$url_search)$tab
    if (!is.null(tab)) go(tab)
  }) %>% bindEvent(session$clientData$url_search, once = TRUE)
  output$page_title <- renderText(page_meta[[current()]][1])
  output$page_sub   <- renderText(page_meta[[current()]][2])

  # ---- One shared filtered dataset feeds every graph (linked views, L9) ----
  filtered <- reactive({
    validate(need(length(input$flyway) > 0, "Select at least one flyway."))
    d <- dat %>%
      filter(FLYWAY %in% input$flyway,
             between(INCIDENT_YEAR, input$years[1], input$years[2]))
    if (isTRUE(input$damaging)) d <- d %>% filter(INDICATED_DAMAGE)
    validate(need(nrow(d) > 0, "No strikes match these filters."))
    d
  })
  sel_cols <- reactive(flyway_cols[names(flyway_cols) %in% input$flyway])
  yearly <- reactive({
    filtered() %>%
      group_by(INCIDENT_YEAR) %>%
      summarise(all = n(), dam = sum(INDICATED_DAMAGE, na.rm = TRUE), .groups = "drop") %>%
      complete(INCIDENT_YEAR = input$years[1]:input$years[2], fill = list(all = 0L, dam = 0L))
  })

  # ---- KPI cards ----
  output$kpi_shares <- renderUI({
    d <- filtered() %>% count(FLYWAY) %>% mutate(p = 100 * n / sum(n)) %>% arrange(desc(n))
    tagList(lapply(seq_len(nrow(d)), function(i) {
      f <- as.character(d$FLYWAY[i])
      tags$div(class = "share-row",
        tags$div(class = "top",
                 tags$span(sprintf("%s · %s", f, flyway_state[[f]])),
                 tags$b(sprintf("%.1f%%", d$p[i]))),
        tags$div(class = "share-track",
                 tags$div(class = "share-fill",
                          style = sprintf("width:%.1f%%;background:%s", d$p[i], flyway_cols[[f]]))))
    }))
  })
  output$kpi_strikes <- renderText(fmt_n(nrow(filtered())))
  output$kpi_strikes_sub <- renderUI({
    y <- yearly() %>% filter(all > 0)
    if (nrow(y) < 2) return(NULL)
    ratio <- tail(y$all, 1) / head(y$all, 1)
    tagList(tags$span(class = "kpi-pill", sprintf("×%.1f", ratio)),
            sprintf(" strikes per year, %d → %d", head(y$INCIDENT_YEAR, 1), tail(y$INCIDENT_YEAR, 1)))
  })
  output$kpi_spark <- renderEcharts4r({
    yearly() %>%
      mutate(INCIDENT_YEAR = as.character(INCIDENT_YEAR)) %>%
      e_charts(INCIDENT_YEAR) %>%
      e_line(all, name = "Strikes", symbol = "none", smooth = TRUE,
             lineStyle = list(width = 2), areaStyle = area_fill("74,222,128")) %>%
      e_color(accent) %>%
      e_x_axis(show = FALSE) %>% e_y_axis(show = FALSE, min = 0) %>%
      e_grid(left = 0, right = 0, top = 6, bottom = 0) %>%
      e_legend(show = FALSE) %>%
      dark_tip("axis")
  })
  output$kpi_pct <- renderText(sprintf("%.1f%%", 100 * mean(filtered()$INDICATED_DAMAGE, na.rm = TRUE)))
  output$kpi_pct_sub <- renderText(sprintf("%s damaging strikes · share per decade",
                                           fmt_n(sum(filtered()$INDICATED_DAMAGE, na.rm = TRUE))))
  output$kpi_decades <- renderEcharts4r({
    filtered() %>%
      mutate(decade = paste0(INCIDENT_YEAR %/% 10 * 10, "s")) %>%
      group_by(decade) %>%
      summarise(pct = round(100 * mean(INDICATED_DAMAGE, na.rm = TRUE), 1), .groups = "drop") %>%
      e_charts(decade) %>%
      e_bar(pct, name = "% damaging", barWidth = "45%",
            itemStyle = list(borderRadius = c(4, 4, 0, 0)),
            label = list(show = TRUE, position = "top", color = text_col, fontSize = 11,
                         formatter = htmlwidgets::JS("function(p){return p.value[1] + '%';}"))) %>%
      e_color(accent) %>%
      e_x_axis(axisLine = list(show = FALSE), axisTick = list(show = FALSE),
               axisLabel = list(color = muted_col, fontSize = 11)) %>%
      e_y_axis(show = FALSE, min = 0) %>%
      e_grid(left = 0, right = 0, top = 18, bottom = 18) %>%
      e_legend(show = FALSE) %>%
      dark_tip("item", "function(p){return p.value[0] + '<br><b>' + p.value[1] + '%</b> damaging';}")
  })

  # ---- G0: strikes per month, gradient area + zoom slider ----
  monthly <- reactive({
    all_months <- format(seq(as.Date(sprintf("%d-01-01", input$years[1])),
                             as.Date(sprintf("%d-12-01", input$years[2])), by = "month"), "%Y-%m")
    filtered() %>%
      mutate(ym = format(INCIDENT_DATE, "%Y-%m")) %>%
      count(ym) %>%
      right_join(tibble(ym = all_months), by = "ym") %>%
      mutate(n = coalesce(n, 0L)) %>%
      arrange(ym)
  })
  zoom_start <- reactive({
    span <- input$years[2] - input$years[1] + 1
    yrs <- c("5Y" = 5, "10Y" = 10, "20Y" = 20, "All" = span)[[input$range]]
    max(0, 100 * (1 - min(yrs, span) / span))
  })
  output$g0_monthly <- renderEcharts4r({
    monthly() %>%
      e_charts(ym) %>%
      e_line(n, name = "Strikes", symbol = "circle", showSymbol = FALSE, symbolSize = 9,
             smooth = 0.3, lineStyle = list(width = 2), areaStyle = area_fill("74,222,128"),
             emphasis = list(itemStyle = list(borderColor = card_bg, borderWidth = 2))) %>%
      e_color(accent) %>%
      ec_axes() %>%
      e_y_axis(min = 0, splitNumber = 4) %>%
      e_x_axis(axisLabel = list(color = muted_col, hideOverlap = TRUE,
                                interval = htmlwidgets::JS("function(i, v){return v.slice(5) === '01';}"),
                                formatter = htmlwidgets::JS("function(v){return v.slice(0,4);}"))) %>%
      e_datazoom(x_index = 0, type = "slider", toolbox = FALSE, start = zoom_start(), end = 100,
                 height = 34, bottom = 6, borderColor = "transparent",
                 backgroundColor = "rgba(255,255,255,0.025)",
                 fillerColor = "rgba(74,222,128,0.16)",
                 dataBackground = list(lineStyle = list(color = "rgba(255,255,255,0.18)"),
                                       areaStyle = list(color = "rgba(255,255,255,0.05)")),
                 selectedDataBackground = list(lineStyle = list(color = accent),
                                               areaStyle = list(color = "rgba(74,222,128,0.25)")),
                 handleStyle = list(color = "#2a2f35", borderColor = muted_col),
                 moveHandleStyle = list(color = "rgba(74,222,128,0.4)"),
                 textStyle = list(color = muted_col)) %>%
      e_datazoom(x_index = 0, type = "inside", toolbox = FALSE, start = zoom_start(), end = 100) %>%
      e_grid(left = 52, right = 18, top = 22, bottom = 64) %>%
      ec_style("axis", sprintf(
        "function(p){var d=p[0]; return '<span style=\"color:%s\">'+d.name+'</span><br>' +
         '<b style=\"font-size:15px\">' + %s + '</b> strikes';}",
        muted_col, js_num("d.value[1]")))
  })

  # ---- G1 (Q1): all vs damaging vs % damaging, three stacked panels ----
  output$g1_trend <- renderEcharts4r({
    d <- yearly() %>%
      mutate(pct = ifelse(all > 0, round(100 * dam / all, 1), NA),
             INCIDENT_YEAR = as.character(INCIDENT_YEAR))
    ax_y <- function(e, i, nm) e_y_axis(e, gridIndex = i, index = i, splitNumber = 2, min = 0, name = nm,
                                        nameTextStyle = list(align = "left", color = muted_col),
                                        axisLabel = list(color = muted_col),
                                        splitLine = list(lineStyle = list(color = grid_col)))
    ax_x <- function(e, i, labels) e_x_axis(e, gridIndex = i, index = i, axisTick = list(show = FALSE),
                                            axisLabel = list(show = labels, color = muted_col),
                                            axisLine = list(lineStyle = list(color = "rgba(255,255,255,0.12)")))
    d %>%
      e_charts(INCIDENT_YEAR) %>%
      e_line(all, name = "All strikes", x_index = 0, y_index = 0, symbol = "none",
             lineStyle = list(width = 2), areaStyle = area_fill("74,222,128")) %>%
      e_line(dam, name = "Damaging strikes", x_index = 1, y_index = 1, symbol = "none",
             lineStyle = list(width = 2), areaStyle = area_fill("74,222,128")) %>%
      e_line(pct, name = "% damaging", x_index = 2, y_index = 2, symbol = "none",
             lineStyle = list(width = 2), areaStyle = area_fill("74,222,128")) %>%
      e_grid(top = "9%",  height = "21%", left = 52, right = 16) %>%
      e_grid(top = "40%", height = "21%", left = 52, right = 16) %>%
      e_grid(top = "71%", height = "21%", left = 52, right = 16) %>%
      ax_x(1, FALSE) %>% ax_x(2, TRUE) %>% ax_x(0, FALSE) %>%
      ax_y(1, "Damaging") %>% ax_y(2, "% damaging") %>% ax_y(0, "All strikes") %>%
      e_color(rep(accent, 3)) %>%
      e_axis_pointer(link = list(list(xAxisIndex = "all"))) %>%
      ec_style()
  })

  # ---- G2 (Q1): strikes per year by flyway, direct end labels ----
  output$g2_flyway <- renderEcharts4r({
    d <- filtered() %>%
      count(INCIDENT_YEAR, FLYWAY) %>%
      complete(INCIDENT_YEAR = input$years[1]:input$years[2],
               FLYWAY = factor(input$flyway, levels = levels(dat$FLYWAY)),
               fill = list(n = 0L)) %>%
      filter(FLYWAY %in% input$flyway) %>%
      mutate(FLYWAY = droplevels(FLYWAY), INCIDENT_YEAR = as.character(INCIDENT_YEAR)) %>%
      arrange(FLYWAY, INCIDENT_YEAR)
    d %>%
      group_by(FLYWAY) %>%
      e_charts(INCIDENT_YEAR) %>%
      e_line(n, symbol = "none", lineStyle = list(width = 2),
             emphasis = list(focus = "series"),
             endLabel = list(show = TRUE, formatter = "{a}", color = text_col),
             labelLayout = list(moveOverlap = "shiftY")) %>%
      e_color(unname(sel_cols())) %>%
      e_grid(left = 52, right = 100, top = 30, bottom = 30) %>%
      ec_axes() %>%
      e_y_axis(name = "Strikes per year", min = 0) %>%
      ec_style()
  })

  # ---- G3 (Q2): month x hour heatmap, sequential single hue ----
  heat_data <- reactive({
    filtered() %>%
      filter(!is.na(HOUR)) %>%
      mutate(HOUR = factor(sprintf("%02d:00", HOUR), levels = sprintf("%02d:00", 0:23))) %>%
      count(MONTH, HOUR, .drop = FALSE) %>%
      mutate(MONTH = as.character(MONTH), HOUR = as.character(HOUR))
  })
  output$g3_sub <- renderText(sprintf(
    "Month × local hour · n = %s strikes with a known time (~40%% have none)",
    fmt_n(sum(heat_data()$n))))
  output$g3_heatmap <- renderEcharts4r({
    heat_data() %>%
      e_charts(MONTH) %>%
      e_heatmap(HOUR, n, name = "Strikes",
                itemStyle = list(borderColor = card_bg, borderWidth = 2, borderRadius = 3),
                emphasis = list(itemStyle = list(borderColor = text_col, borderWidth = 1))) %>%
      e_visual_map(n, inRange = list(color = seq_ramp), orient = "horizontal",
                   left = "center", bottom = 0, itemWidth = 12, itemHeight = 180,
                   calculable = FALSE, text = c("more", "fewer"),
                   textStyle = list(color = muted_col)) %>%
      e_grid(left = 52, right = 12, top = 24, bottom = 70) %>%
      e_y_axis(inverse = TRUE, axisLabel = list(interval = 2, color = muted_col),
               axisLine = list(show = FALSE), axisTick = list(show = FALSE)) %>%
      e_x_axis(axisLine = list(show = FALSE), axisTick = list(show = FALSE),
               axisLabel = list(color = muted_col)) %>%
      ec_style("item", sprintf(
        "function(p){return p.value[0] + ' · ' + p.value[1] + '<br><b>' + %s + '</b> strikes';}",
        js_num("p.value[2]")))
  })

  # ---- G4 (Q2): small multiples, one bar chart per selected flyway ----
  month_data <- reactive(filtered() %>% count(FLYWAY, MONTH, .drop = FALSE))
  output$g4_ui <- renderUI({
    req(input$flyway)
    layout_column_wrap(
      width = 1 / 2, fill = FALSE, gap = "10px",
      !!!lapply(input$flyway, function(f) {
        tags$div(
          tags$div(class = "small", style = "color:var(--text);margin-top:.4rem;",
                   dot(flyway_cols[[f]]), sprintf("%s · %s", f, flyway_state[[f]])),
          echarts4rOutput(paste0("g4_", f), height = "300px")
        )
      })
    )
  })
  lapply(names(flyway_cols), function(f) {
    output[[paste0("g4_", f)]] <- renderEcharts4r({
      md <- month_data()
      ticks <- pretty(c(0, md$n[md$FLYWAY %in% input$flyway]), n = 4)  # one rounded scale for all panels
      md %>%
        filter(FLYWAY == f) %>%
        arrange(MONTH) %>%
        mutate(MONTH = as.character(MONTH)) %>%   # full name in tooltip, first letter on axis
        e_charts(MONTH) %>%
        e_bar(n, name = f, barCategoryGap = "18%",
              itemStyle = list(borderRadius = c(4, 4, 0, 0))) %>%
        e_color(flyway_cols[[f]]) %>%
        ec_axes() %>%
        e_x_axis(axisLabel = list(interval = 0, color = muted_col,
                                  formatter = htmlwidgets::JS("function(v){return v.charAt(0);}"))) %>%
        e_y_axis(max = max(ticks, 1), interval = if (length(ticks) > 1) diff(ticks)[1] else NULL) %>%
        e_grid(left = 44, right = 8, top = 24, bottom = 24) %>%
        ec_style()
    })
  })

  # ---- G6 (Q3): Leaflet bubble map ----
  airport_data <- reactive({
    filtered() %>%
      filter(!is.na(LATITUDE), !is.na(LONGITUDE)) %>%
      group_by(AIRPORT_ID, AIRPORT, FLYWAY, STATE) %>%
      summarise(n = n(), dam = sum(INDICATED_DAMAGE, na.rm = TRUE),
                LATITUDE = first(LATITUDE), LONGITUDE = first(LONGITUDE),
                .groups = "drop") %>%
      mutate(pct = 100 * dam / n,
             # Area proportional to n: radius ~ sqrt(n). One scale for all airports.
             r = pmax(2.5, 32 * sqrt(n / max(n)))) %>%
      arrange(desc(n))   # big bubbles drawn first, so small ones stay hoverable on top
  })

  # Rendered in one piece (not via leafletProxy) so it also draws correctly
  # when the Where page is opened after the filters changed.
  output$g6_map <- renderLeaflet({
    d <- airport_data()
    min_n <- 30   # % damaging is unreliable for tiny airports
    d$lbl <- lapply(sprintf(
      "<b>%s</b><br><span style='color:%s'>%s · %s</span><br>%s strikes · %s damaging (%.1f%%)",
      htmlEscape(d$AIRPORT), muted_col, d$AIRPORT_ID, d$STATE, fmt_n(d$n), fmt_n(d$dam), d$pct), HTML)
    map <- base_map()

    if (input$map_metric == "flyway") {
      map %>%
        addCircleMarkers(data = d, lng = ~LONGITUDE, lat = ~LATITUDE, radius = ~r,
                         fillColor = unname(flyway_cols[as.character(d$FLYWAY)]),
                         fillOpacity = 0.7, color = card_bg, weight = 1.5, label = ~lbl) %>%
        addLegend("bottomright", colors = unname(sel_cols()),
                  labels = paste0(names(sel_cols()), " · ", flyway_state[names(sel_cols())]),
                  title = "Flyway", opacity = 0.9)
    } else {
      big <- d %>% filter(n >= min_n)
      validate(need(nrow(big) > 0, "No airport has enough strikes for a % damaging view."))
      pal <- colorBin(seq_ramp[-1], domain = big$pct, bins = 5, pretty = TRUE)
      map %>%
        addCircleMarkers(data = big, lng = ~LONGITUDE, lat = ~LATITUDE, radius = ~r,
                         fillColor = ~pal(pct), fillOpacity = 0.9,
                         color = card_bg, weight = 1.5, label = ~lbl) %>%
        addLegend("bottomright", pal = pal, values = big$pct, opacity = 0.9,
                  title = sprintf("%% damaging<br><span style='font-weight:normal;color:%s'>airports with ≥ %d strikes</span>",
                                  muted_col, min_n),
                  labFormat = labelFormat(suffix = "%"))
    }
  })

  # ---- G7 (Q3): flight phase, two sorted bar charts (no dual axis) ----
  phase_data <- reactive({
    filtered() %>%
      filter(!is.na(PHASE_OF_FLIGHT), PHASE_OF_FLIGHT != "Unknown") %>%
      group_by(PHASE_OF_FLIGHT) %>%
      summarise(n = n(), dam = sum(INDICATED_DAMAGE, na.rm = TRUE), .groups = "drop") %>%
      mutate(pct = round(100 * dam / n, 1))
  })
  output$g7_sub <- renderText(sprintf("Strikes per flight phase · n = %s with a known phase",
                                      fmt_n(sum(phase_data()$n))))
  # Sorted horizontal bar chart; `cat` is the category column (G7, G12)
  hbar <- function(d, value, label_js, tip_js, cat = "PHASE_OF_FLIGHT", left = 100) {
    d %>%
      e_charts_(cat) %>%
      e_bar_(value, name = "value", barCategoryGap = "32%", barMaxWidth = 34,
             itemStyle = list(borderRadius = c(0, 4, 4, 0)),
             label = list(show = TRUE, position = "right", color = text_col,
                          formatter = htmlwidgets::JS(label_js))) %>%
      e_flip_coords() %>%
      e_color(accent) %>%
      ec_axes() %>%
      e_x_axis(show = FALSE) %>%
      e_y_axis(axisLabel = list(color = muted_col), splitLine = list(show = FALSE)) %>%
      e_grid(left = left, right = 64, top = 26, bottom = 4) %>%
      ec_style("item", tip_js)
  }
  output$g7_phase_n <- renderEcharts4r({
    phase_data() %>% arrange(n) %>%
      hbar("n",
           sprintf("function(p){return %s;}", js_num("p.value[0]")),
           sprintf("function(p){return p.value[1] + '<br><b>' + %s + '</b> strikes';}",
                   js_num("p.value[0]")))
  })
  output$g7_phase_pct <- renderEcharts4r({
    phase_data() %>% arrange(pct) %>%
      hbar("pct", "function(p){return p.value[0] + '%';}",
           "function(p){return p.value[1] + '<br><b>' + p.value[0] + '%</b> of strikes caused damage';}")
  })

  # ---- G5 (Q2): animated bubble map, one frame per calendar month ----
  # Frames are months of the year (Jan-Dec) summed over the selected years, so the
  # animation shows the seasonal pattern per airport. Radius is scaled to the
  # largest airport-month over ALL frames: a bubble only grows when strikes grow.
  g5_data <- reactive({
    filtered() %>%
      filter(!is.na(LATITUDE), !is.na(LONGITUDE)) %>%
      group_by(AIRPORT_ID, AIRPORT, FLYWAY, STATE, INCIDENT_MONTH) %>%
      summarise(n = n(), LATITUDE = first(LATITUDE), LONGITUDE = first(LONGITUDE),
                .groups = "drop") %>%
      mutate(r = pmax(2, 30 * sqrt(n / max(n)))) %>%
      arrange(desc(n))
  })
  draw_g5 <- function(map, m) {
    d <- g5_data() %>% filter(INCIDENT_MONTH == m)
    d$lbl <- lapply(sprintf("<b>%s</b><br><span style='color:%s'>%s · %s</span><br>%s strikes in %s",
                            htmlEscape(d$AIRPORT), muted_col, d$AIRPORT_ID, d$STATE,
                            fmt_n(d$n), month.name[m]), HTML)
    map <- map %>% clearGroup("g5") %>% removeControl("g5_label")
    if (nrow(d) > 0)   # a month can have no strikes under narrow filters
      map <- map %>%
        addCircleMarkers(data = d, lng = ~LONGITUDE, lat = ~LATITUDE, radius = ~r, group = "g5",
                         fillColor = unname(flyway_cols[as.character(d$FLYWAY)]),
                         fillOpacity = 0.7, color = card_bg, weight = 1.5, label = ~lbl)
    map %>%
      addControl(HTML(sprintf("<div class='map-month'>%s<span>%s strikes</span></div>",
                              month.name[m], fmt_n(sum(d$n)))),
                 position = "topleft", layerId = "g5_label", className = "map-month-box")
  }
  # Full redraw when the filters change; the month slider only swaps the markers.
  output$g5_map <- renderLeaflet({
    base_map() %>%
      addLegend("bottomright", colors = unname(sel_cols()),
                labels = paste0(names(sel_cols()), " · ", flyway_state[names(sel_cols())]),
                title = "Flyway", opacity = 0.9) %>%
      draw_g5(isolate(input$g5_month))
  })
  observeEvent(input$g5_month, draw_g5(leafletProxy("g5_map"), input$g5_month), ignoreInit = TRUE)

  # ---- G8 (Q3): height by flight phase, box plot on a log scale ----
  # HEIGHT is zero-inflated (ground events) and right-skewed, so: airborne strikes
  # only (> 0 ft), log10 axis, box statistics computed on log10(height).
  phase_order <- c("Take-off Run", "Climb", "Departure", "Local", "Arrival",
                   "Descent", "Approach", "Landing Roll")
  g8_data <- reactive({
    h <- filtered() %>% filter(!is.na(HEIGHT), PHASE_OF_FLIGHT %in% phase_order)
    list(
      zero = mean(h$HEIGHT == 0),
      box = h %>%
        filter(HEIGHT > 0) %>%
        group_by(PHASE_OF_FLIGHT) %>%
        filter(n() >= 30) %>%                     # too few points for a stable box
        summarise(n = n(), med = median(HEIGHT),
                  q = list(quantile(log10(HEIGHT), c(.25, .5, .75))),
                  lo = min(log10(HEIGHT)[log10(HEIGHT) >= q[[1]][1] - 1.5 * diff(q[[1]][c(1, 3)])]),
                  hi = max(log10(HEIGHT)[log10(HEIGHT) <= q[[1]][3] + 1.5 * diff(q[[1]][c(1, 3)])]),
                  .groups = "drop") %>%
        mutate(PHASE_OF_FLIGHT = factor(PHASE_OF_FLIGHT, levels = phase_order)) %>%
        arrange(PHASE_OF_FLIGHT)
    )
  })
  output$g8_sub <- renderText(sprintf(
    "Feet above ground, log scale · airborne strikes only: %.0f%% of known heights are 0 ft (on the ground) and left out · whiskers 1.5 × IQR, outliers not drawn · phases in flight order",
    100 * g8_data()$zero))
  output$g8_height <- renderEcharts4r({
    b <- g8_data()$box
    validate(need(nrow(b) > 0, "Too few strikes with a known height for these filters."))
    boxes <- lapply(seq_len(nrow(b)), function(i)
      round(10^unname(c(b$lo[i], b$q[[i]], b$hi[i]))))   # unname: plain array in JSON
    cats <- sprintf("%s\nn = %s", b$PHASE_OF_FLIGHT, fmt_n(b$n))
    e_charts() %>%
      e_list(list(
        xAxis = list(list(type = "category", data = cats,
                          axisLine = list(lineStyle = list(color = "rgba(255,255,255,0.12)")),
                          axisTick = list(show = FALSE),
                          axisLabel = list(color = muted_col, interval = 0, lineHeight = 16))),
        yAxis = list(list(type = "log", logBase = 10, min = 1, name = "Feet above ground",
                          nameTextStyle = list(color = muted_col, align = "left"),
                          axisLabel = list(color = muted_col,
                                           formatter = htmlwidgets::JS(sprintf("function(v){return %s;}", js_num("v")))),
                          splitLine = list(lineStyle = list(color = grid_col)))),
        series = list(list(type = "boxplot", name = "Height", data = boxes, boxWidth = c(14, 42),
                           itemStyle = list(color = "rgba(74,222,128,0.18)", borderColor = accent,
                                            borderWidth = 1.5)))
      )) %>%
      e_grid(left = 64, right = 18, top = 36, bottom = 52) %>%
      ec_style("item", sprintf(
        "function(p){var v=p.value; return p.name.replace('\\n',' · ') +
           '<br>median <b>' + %s + ' ft</b><br>middle half ' + %s + '–' + %s + ' ft';}",
        js_num("v[3]"), js_num("v[2]"), js_num("v[4]")))
  })

  # ---- G10 (Q4): animal size vs damage level, 100% stacked bars ----
  # Both variables are categorical ordinal: sizes in order on the axis, damage
  # levels in order along each bar with a sequential palette (None = neutral grey).
  dmg_cols <- c(None = "#3a4047", Minor = "#1d6b44", Uncertain = "#2b9a5a",
                Substantial = "#4ade80", Destroyed = "#b9f6cf")
  g10_data <- reactive({
    filtered() %>%
      filter(!is.na(SIZE), !is.na(DAMAGE_LEVEL)) %>%
      count(SIZE, DAMAGE_LEVEL, .drop = FALSE) %>%
      group_by(SIZE) %>%
      mutate(tot = sum(n), pct = if_else(tot > 0, round(100 * n / tot, 1), 0)) %>%
      ungroup()
  })
  output$g10_sub <- renderText({
    d <- g10_data()
    sprintf("Share of strikes at each damage level · n = %s with known size and damage level · 'Uncertain' = FAA code M? (minor or substantial)",
            fmt_n(sum(d$n)))
  })
  output$g10_size <- renderEcharts4r({
    d <- g10_data()
    validate(need(sum(d$n) > 0, "No strikes with a known size and damage level."))
    p <- d %>%
      mutate(SIZE = sprintf("%s\nn = %s", SIZE, fmt_n(tot))) %>%
      group_by(DAMAGE_LEVEL) %>%
      e_charts(SIZE) %>%
      e_bar(pct, stack = "share", barCategoryGap = "38%",
            label = list(show = TRUE, color = "#0b0d0f", fontSize = 11,
                         formatter = htmlwidgets::JS("function(p){return Number(p.value[0]) >= 8 ? p.value[0] + '%' : '';}"))) %>%
      e_flip_coords() %>%
      e_color(unname(dmg_cols)) %>%
      ec_axes() %>%
      e_x_axis(max = 100, axisLabel = list(color = muted_col, formatter = "{value}%")) %>%
      e_y_axis(inverse = TRUE, splitLine = list(show = FALSE),
               axisLabel = list(color = text_col, lineHeight = 16)) %>%
      e_grid(left = 90, right = 24, top = 54, bottom = 30) %>%
      ec_style("item", "function(p){return p.value[1].split('\\n')[0] + ' animals<br>' + p.seriesName + ': <b>' + p.value[0] + '%</b>';}",
               legend = list(top = 4, left = 0, itemWidth = 12, itemHeight = 12,
                             textStyle = list(color = muted_col)))
    # Dark label text suits the green segments; the grey "None" segment needs light text
    p$x$opts$series <- lapply(p$x$opts$series, function(s) {
      if (identical(s$name, "None")) s$label$color <- text_col
      s
    })
    p
  })

  # ---- G11 (Q5): custom D3 heatmap on an aircraft silhouette ----
  # Commercial twin-engine jets: AC class A (airplane), mass class 4-5 (> 27,000 kg),
  # 2 engines, so ENG1 / ENG2 match the drawing and every rate shares one denominator.
  g11_parts <- c("RAD", "WINDSHLD", "NOSE", "FUSE", "WING_ROT", "ENG1", "ENG2",
                 "LG", "TAIL", "LGHTS", "OTHER")
  g11_base <- reactive({
    filtered() %>% filter(AC_CLASS == "A", AC_MASS %in% c("4", "5"), NUM_ENGS == 2)
  })
  output$g11_sub <- renderText(sprintf(
    "Commercial twin-engine jets (class A, mass class 4–5) · n = %s strikes · colour = %% of strikes that %s the part",
    fmt_n(nrow(g11_base())), if (input$g11_metric == "str") "hit" else "damaged"))
  output$g11_aircraft <- renderD3({
    b <- g11_base()
    validate(need(nrow(b) >= 30, "Too few commercial-jet strikes for these filters."))
    rates <- function(d, m) {
      tibble(month = m, part = g11_parts, n = nrow(d),
             str = vapply(g11_parts, function(p) round(100 * mean(d[[paste0("STR_", p)]], na.rm = TRUE), 2), 0,
                          USE.NAMES = FALSE),
             dam = vapply(g11_parts, function(p) round(100 * mean(d[[paste0("DAM_", p)]], na.rm = TRUE), 2), 0,
                          USE.NAMES = FALSE))
    }
    rows <- bind_rows(rates(b, 0L),
                      lapply(1:12, function(m) rates(b[b$INCIDENT_MONTH == m, ], m)))
    rows <- rows %>% mutate(across(c(str, dam), ~ coalesce(.x, 0)))   # empty month -> 0, not NaN
    r2d3(data = rows, script = "www/aircraft.js", d3_version = "5",
         options = list(metric = input$g11_metric, ramp = seq_ramp, text = text_col,
                        muted = muted_col, faint = faint_col, card = card_bg))
  })

  # ---- G12 (Q5): effect on the flight, sorted bars ----
  # EFFECT is multi-valued ("Engine Shutdown, Precautionary Landing"): split it
  # first, so one strike can count under several effects. "None" is kept out of
  # the bars and reported in the subtitle instead.
  g12_data <- reactive({
    known <- filtered() %>% filter(!is.na(EFFECT))
    list(
      n = nrow(known),
      none = mean(known$EFFECT == "None"),
      eff = known %>%
        separate_rows(EFFECT, sep = ",\\s*") %>%
        filter(EFFECT != "None") %>%
        count(EFFECT) %>%
        mutate(pct = round(100 * n / nrow(known), 2)) %>%
        arrange(n)
    )
  })
  output$g12_sub <- renderText({
    g <- g12_data()
    sprintf("%% of strikes with a known effect · n = %s · %.1f%% had no effect (not shown) · one strike can have several effects",
            fmt_n(g$n), 100 * g$none)
  })
  output$g12_effect <- renderEcharts4r({
    e <- g12_data()$eff
    validate(need(nrow(e) > 0, "No strikes with an effect on the flight for these filters."))
    e %>%
      hbar("pct",
           "function(p){return Number(p.value[0]).toFixed(1) + '%';}",
           "function(p){return p.value[1] + '<br><b>' + Number(p.value[0]).toFixed(1) + '%</b> of strikes';}",
           cat = "EFFECT", left = 150)
  })

  # ---- Manual download ----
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
