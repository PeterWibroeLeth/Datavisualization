# R / Shiny / D3 toolkit (course stack)

Stay with the course stack, the same tools the labs use: **tidyverse** (readr, dplyr, tidyr, ggplot2, forcats, stringr, lubridate), **readxl**, **gganimate** (+ gifski), **plotly**, **shiny**, **rsconnect**. Natural additions: **leaflet** or **sf** for maps, **r2d3** for D3 inside Shiny, **forecast** (L6), **bslib** and **DT** (used in the lab-9 prompt). Say so when you introduce a package the labs did not use.

## 1 Setup
```r
install.packages(c("tidyverse", "readxl", "gganimate", "gifski", "plotly", "shiny",
                   "rsconnect", "leaflet", "r2d3", "bslib", "DT", "forecast"))
```

## 2 Import and clean (R route; equivalent to `toolkit-excel.md`)
Reading the full 158 MB xlsx with `readxl::read_excel` takes a while and lots of memory. Do it once in `data_prep.R` and write a CSV/RDS that the app reads.
```r
library(tidyverse)
raw <- readxl::read_excel("resources/data.xlsx", guess_max = 400000)   # high guess_max: mixed columns!

ord <- function(x, lv) factor(x, levels = lv, ordered = TRUE)

strikes <- raw |>
  filter(STATE %in% c("TX", "CA", "NY", "IL"), INCIDENT_YEAR <= 2025) |>
  select(any_of(keep_cols)) |>                          # keep list from dataset-codebook.md
  mutate(
    INCIDENT_DATE = as.Date(INCIDENT_DATE),
    HOUR          = suppressWarnings(as.integer(substr(str_trim(TIME), 1, 2))),
    FLYWAY        = recode(STATE, TX = "Central", CA = "Pacific", NY = "Atlantic", IL = "Mississippi"),
    across(c(AIRPORT_ID, AIRPORT, OPERATOR, AIRCRAFT), ~ na_if(na_if(.x, "UNKNOWN"), "ZZZZ")),
    MONTH         = ord(month.abb[INCIDENT_MONTH], month.abb),
    TIME_OF_DAY   = ord(TIME_OF_DAY, c("Dawn", "Day", "Dusk", "Night")),
    SIZE          = ord(SIZE, c("Small", "Medium", "Large")),
    DAMAGE_LEVEL  = ord(recode(DAMAGE_LEVEL, N = "None", M = "Minor", `M?` = "Uncertain",
                               S = "Substantial", D = "Destroyed"),
                        c("None", "Minor", "Uncertain", "Substantial", "Destroyed")),
    NUM_STRUCK    = ord(as.character(NUM_STRUCK), c("1", "2-10", "11-100", "More than 100")),
    NUM_SEEN      = ord(as.character(NUM_SEEN),   c("1", "2-10", "11-100", "More than 100")),
    PHASE_OF_FLIGHT = factor(PHASE_OF_FLIGHT),      # nominal; order by flight sequence only for display
    SPECIES_KNOWN = !str_starts(SPECIES, "Unknown"),
    across(starts_with(c("STR_", "DAM_", "ING_")), ~ .x == 1),   # 0/1 → logical (nominal)
    DAMAGING      = INDICATED_DAMAGE == 1,
    across(c(RUNWAY, FLT, AC_MASS), as.character)
  )
write_rds(strikes, "app/data/strikes.rds")       # keeps factor levels; CSV would lose them
```
If the clean data comes from Excel instead: `read_csv("app/data/strikes.csv")` (or `read_csv2` for Danish-locale CSV), then run only the `ord()`/`factor()` lines. CSV does not store factor order.

Multi-valued EFFECT:
```r
effects <- strikes |> select(INDEX_NR, EFFECT) |>
  separate_longer_delim(EFFECT, delim = ", ") |> filter(!is.na(EFFECT))
```
Aircraft parts (long format for graph 12 and the D3 aircraft):
```r
parts <- strikes |>
  select(INDEX_NR, MONTH, FLYWAY, starts_with("STR_"), starts_with("DAM_")) |>
  pivot_longer(-c(INDEX_NR, MONTH, FLYWAY), names_to = c("kind", "part"),
               names_pattern = "(STR|DAM)_(.*)", values_to = "hit") |>
  group_by(MONTH, FLYWAY, part, kind) |> summarise(n = sum(hit), .groups = "drop")
```

## 3 ggplot2 patterns for the planned graphs
```r
# G1 trend, all vs damaging (line; color/group prevents whipsawing, L5)
strikes |> count(INCIDENT_YEAR, DAMAGING) |>
  ggplot(aes(INCIDENT_YEAR, n, color = DAMAGING)) + geom_line(linewidth = 1) +
  scale_color_manual(values = c(`FALSE` = "grey60", `TRUE` = "#D55E00"),
                     labels = c("Not damaging", "Damaging")) +
  labs(x = NULL, y = "Reported strikes", color = NULL) + theme_minimal()
# Damaging strikes are ~5% of all strikes. Consider a second panel or a "% damaging" line,
# not a dual axis (L9).

# G3 month × hour heatmap (ordinal × ordinal; sequential lightness, L2a/L4)
strikes |> filter(!is.na(HOUR)) |> count(MONTH, HOUR) |>
  ggplot(aes(HOUR, MONTH, fill = n)) + geom_tile() +
  scale_fill_viridis_c(option = "rocket", direction = -1) + theme_minimal()

# G8 height by phase (cat × quant: box plot; HEIGHT is very skewed and 0 on the ground)
ggplot(filter(strikes, !is.na(HEIGHT), !is.na(PHASE_OF_FLIGHT)),
       aes(fct_reorder(PHASE_OF_FLIGHT, HEIGHT, median), HEIGHT)) +
  geom_boxplot(outlier.alpha = 0.1) + scale_y_continuous(trans = "pseudo_log") + coord_flip()
# A log-type scale must be labeled clearly (L7: an expert tool).

# G10 size vs damage (100% stacked bar, part of whole, L8a/L9)
ggplot(filter(strikes, !is.na(SIZE), !is.na(DAMAGE_LEVEL)), aes(SIZE, fill = DAMAGE_LEVEL)) +
  geom_bar(position = "fill") + scale_fill_brewer(palette = "OrRd") +
  scale_y_continuous(labels = scales::percent)
```
Palette rules: categorical → Okabe-Ito or viridis_d (at most ~6–8 classes). Quantitative → single-hue sequential. Diverging only around a meaningful midpoint. **Use the same color for the same category on every tab** (e.g. one fixed color per flyway).

## 4 Animation (must-have #2)
In-browser plotly frames are fast in Shiny:
```r
plot_ly(monthly_airports, x = ~LONGITUDE, y = ~LATITUDE, size = ~n, frame = ~MONTH,
        text = ~AIRPORT, type = "scatter", mode = "markers", sizes = c(5, 60))
```
Pre-rendered gganimate GIF (`make_animations.R` → `app/www/strikes_month.gif`):
```r
p <- ggplot(df, aes(LONGITUDE, LATITUDE, size = n)) + borders("state") + geom_point(alpha = .6) +
  scale_size_area(max_size = 15) +                 # area ∝ value (L4 Stevens)
  labs(title = "Month: {closest_state}") + transition_states(MONTH) + ease_aes("sine-in-out")
anim_save("app/www/strikes_month.gif", animate(p, nframes = 120, fps = 10, renderer = gifski_renderer()))
```
Keep the axes and the size scale fixed across frames (L2b change blindness). Use `transition_reveal(date)` for a growing time series (w41 lab, 4b).

## 5 Maps
```r
leaflet(airports) |> addProviderTiles("CartoDB.Positron") |>
  addCircleMarkers(~LONGITUDE, ~LATITUDE, radius = ~sqrt(n) / 3, label = ~AIRPORT,
                   stroke = FALSE, fillOpacity = 0.6)
```
Radius ∝ sqrt(count) makes **area** proportional to the count (L4, L10). Avoid a choropleth of raw state totals (L10 magnitude vs perceived effect).

## 6 Shiny structure
```
app/
├── app.R               # ui + server
├── data/strikes.rds    # clean data (or strikes.csv from Excel)
├── d3/aircraft.js      # custom viz
└── www/manual.pdf, strikes_month.gif, aircraft.svg
```
- Use one `reactive()` for the filtered data (flyway, year range, "damaging only"), reused by every output. This gives linked filtering across tabs (L9).
- Use `navbarPage`/`page_navbar` (bslib) tabs: Overview, When, Where, Wildlife, Consequences, About.
- `validate(need(nrow(d) > 0, "No strikes for this selection"))` (w41 lab 4a).
- Add a reset-filters button and sensible defaults (lab-9 prompt guidelines).

Download-manual (must-have #6):
```r
downloadButton("dl_manual", "Download the report / user manual (PDF)")
output$dl_manual <- downloadHandler(filename = function() "DV_E26_group09_manual.pdf",
                                    content  = function(file) file.copy("www/manual.pdf", file))
```

## 7 Custom D3 inside Shiny (must-have #7)
```r
library(r2d3)
# ui:     d3Output("aircraft", height = "520px")
# server: output$aircraft <- renderD3(r2d3(data = part_rates(), script = "d3/aircraft.js",
#                                        options = list(month = input$month)))
```
In `aircraft.js`, r2d3 provides `svg`, `data`, `width`, `height`, `options`. Draw the aircraft outline as SVG paths with one `<path id="part-ENG1">` and so on per part. Join the data by part, and fill with `d3.scaleSequential(d3.interpolateOrRd)` on the strike rate (per 1,000 strikes, so months stay comparable). Animate the months with `d3.interval` and transitions, and show a tooltip on hover. The w41 lab (D3 time series) and the w43 lab (force bubble chart: `scaleSqrt`, `scaleOrdinal`, tooltips, drag) show the D3 patterns the course taught. `exercises/Week 6/d3-bubbles.html` is the lab solution style.

## 8 Publishing (must-have #5): Posit Connect Cloud, as in the w41 lab
1. Run the app locally from `app/`.
2. Run `rsconnect::writeManifest("app")` and commit `app.R`, `manifest.json`, data and `www/`.
3. On connect.posit.cloud: Publish → Shiny → repository/branch → `app/app.R`.
4. Test the URL in a private window. Republish after every push (the republish icon). Regenerate the manifest when packages change.
5. **The raw 158 MB xlsx must not go to GitHub** (100 MB file limit). Commit only the clean, filtered data.

## 9 Time-series extras (L6, optional extra graph)
```r
ts_m <- strikes |> count(yr = INCIDENT_YEAR, m = INCIDENT_MONTH) |> arrange(yr, m) |>
  pull(n) |> ts(start = c(1990, 1), frequency = 12)
plot(stl(ts_m, s.window = "periodic"))                 # trend + seasonal + remainder
forecast::auto.arima(ts_m) |> forecast::forecast(h = 24) |> autoplot()
```
A decomposition is a strong answer to Q1/Q2: the trend is reporting growth, and the seasonal component is migration. Say that the 2020 dip lines up with the drop in traffic (association).
