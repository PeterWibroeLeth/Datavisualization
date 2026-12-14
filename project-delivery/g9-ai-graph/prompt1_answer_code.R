# =============================================================================
# Graph 9: Which species are hit most often, and do they cause the damage?
# Needs: library(dplyr), library(echarts4r), library(shiny) (already loaded by the app)
#
# UI (inside the card for graph 9; give the card about 560px of height):
#   echarts4rOutput("g9_species", height = "100%")
# =============================================================================

output$g9_species <- renderEcharts4r({

  # ---- 0. Settings and dashboard colours -------------------------------------
  top_n        <- 10   # species taken from each ranking (most hit / most damaging)
  min_for_rate <- 30   # below this many strikes, a damage rate is too unreliable to show

  col_text   <- "#e6e8ea"                  # main text
  col_muted  <- "#8a9096"                  # muted text, axis labels
  col_grid   <- "rgba(255,255,255,0.06)"   # grid lines
  col_accent <- "#4ade80"                  # accent: the damage panel (what matters)
  col_base   <- "#6b7178"                  # neutral grey bars (3.5:1 contrast on #171a1d)
  font       <- "Inter, system-ui, sans-serif"

  # Number helpers: 12,345 and 14% / 2.4% (one decimal only below 10%)
  fmt_n   <- function(x) formatC(x, format = "d", big.mark = ",")
  fmt_pct <- function(x) ifelse(x >= 10 | x == 0, sprintf("%.0f%%", x), sprintf("%.1f%%", x))

  # ---- 1. Data from the dashboard controls (flyway, years, damaging only) -----
  d <- filtered()
  shiny::validate(shiny::need(nrow(d) > 0, "No strikes match the current filters."))

  # ---- 2. Cleaning -------------------------------------------------------------
  # - trim stray spaces in species names
  # - INDICATED_DAMAGE: NA is counted as "no damage reported"
  # - flag rows that are not a real species ("Unknown bird", "Unknown bird - small",
  #   "Unknown bird or bat", "Unknown terrestrial mammal", ...) or have no name.
  #   They are about 38% of all strikes, so they are left out of the ranking and
  #   reported in the footnote instead of being silently dropped.
  d <- d |>
    mutate(
      species = trimws(as.character(SPECIES)),
      damaged = INDICATED_DAMAGE %in% TRUE,
      unknown = is.na(species) | species == "" | grepl("^Unknown", species)
    )

  n_all       <- nrow(d)
  n_unknown   <- sum(d$unknown)
  known       <- filter(d, !unknown)          # identified species only
  n_known     <- nrow(known)
  n_known_dmg <- sum(known$damaged)
  damage_only <- all(d$damaged)               # TRUE when "damaging strikes only" is on

  shiny::validate(shiny::need(n_known > 0,
                "None of the strikes for these filters has an identified species."))

  # ---- 3. One row per species --------------------------------------------------
  # Most common size class of a species (SIZE is ~11% missing)
  usual_size <- function(x) {
    x <- as.character(x[!is.na(x)])
    if (length(x) == 0) return("not recorded")
    tab <- table(x)
    names(tab)[which.max(tab)]
  }

  by_species <- known |>
    group_by(species) |>
    summarise(
      strikes  = n(),
      damaging = sum(damaged),
      size     = usual_size(SIZE),
      .groups  = "drop"
    ) |>
    mutate(
      # Shares (%) of identified strikes / identified damaging strikes.
      # Both panels then use the same 0-100% scale, so bar lengths compare directly.
      share_strikes = 100 * strikes / n_known,
      share_damage  = if (n_known_dmg > 0) 100 * damaging / n_known_dmg else 0,
      # Damage rate: what % of this species' strikes damaged the aircraft
      damage_rate   = 100 * damaging / strikes,
      rank_strikes  = min_rank(desc(strikes)),
      rank_damage   = min_rank(desc(damaging))
    )

  # ---- 4. Which species to show -------------------------------------------------
  # The 10 most-hit species PLUS the 10 with the most damaging strikes.
  # Showing both lists is what lets the reader see whether they are the same.
  # Ranking on counts (not on damage rate) keeps rare species with 2-3 strikes
  # from jumping to the top by chance.
  top_hit <- by_species |>
    slice_max(strikes, n = top_n, with_ties = FALSE) |>
    pull(species)

  top_dmg <- by_species |>
    filter(damaging > 0) |>
    slice_max(damaging, n = top_n, with_ties = FALSE) |>
    pull(species)

  overlap <- length(intersect(top_hit, top_dmg))

  plot_df <- by_species |>
    filter(species %in% union(top_hit, top_dmg)) |>
    arrange(desc(strikes), desc(damaging))      # most-hit species at the top

  # ---- 5. Tooltip text (details on demand) ------------------------------------
  plot_df <- plot_df |>
    mutate(
      rate_txt = if_else(
        strikes >= min_for_rate,
        paste0(fmt_pct(damage_rate), " of its strikes damaged the aircraft"),
        paste0("too few strikes (under ", min_for_rate, ") for a reliable damage rate")
      ),
      rank_dmg_txt = if_else(damaging > 0, paste0(" (#", rank_damage, ")"), ""),
      tip = paste0(
        "<b>", htmltools::htmlEscape(species), "</b>",
        "<span style='color:", col_muted, "'> &middot; usually ", tolower(size), "</span><br/>",
        "Strikes: <b>", fmt_n(strikes), "</b> = ", fmt_pct(share_strikes),
        " of all (#", rank_strikes, ")<br/>",
        "Damaging strikes: <b>", fmt_n(damaging), "</b> = ", fmt_pct(share_damage),
        " of all", rank_dmg_txt, "<br/>",
        "<span style='color:", col_muted, "'>", rate_txt, "</span>"
      )
    )

  # ---- 6. Titles and notes that follow the filters ----------------------------
  title_txt <- if (damage_only) {
    "Which species are behind the most damaging strikes?"
  } else if (n_known_dmg == 0) {
    "None of these strikes damaged an aircraft"
  } else if (nrow(plot_df) == 1) {
    paste0("Only one identified species in this selection: ", plot_df$species)
  } else if (overlap <= length(top_hit) / 2) {
    sprintf("Only %d of the %d most-hit species are also among the %d most damaging",
            overlap, length(top_hit), length(top_dmg))
  } else {
    sprintf("%d of the %d most-hit species are also among the %d most damaging",
            overlap, length(top_hit), length(top_dmg))
  }

  # Lines are kept short (manual "\n") so they fit a card from about 600px wide
  subtitle_lines <- c(
    sprintf("Share of %s identified strikes (left) and of the %s that damaged the aircraft (right).",
            fmt_n(n_known), fmt_n(n_known_dmg)),
    "Hover a row for counts and damage rate."
  )
  if (damage_only) {
    subtitle_lines <- c(
      "\"Damaging strikes only\" is on, so both panels show the same strikes.",
      sprintf("Turn it off to compare. %s identified damaging strikes.", fmt_n(n_known)))
  } else if (n_known_dmg > 0 && n_known_dmg < 30) {
    subtitle_lines <- c(subtitle_lines, sprintf(
      "Only %d damaging %s match these filters: treat the right panel as rough.",
      n_known_dmg, if (n_known_dmg == 1) "strike" else "strikes"))
  }
  subtitle_txt <- paste(subtitle_lines, collapse = "\n")
  grid_top     <- 98 + 17 * length(subtitle_lines)   # push the plot down per subtitle line

  footnote_txt <- paste(
    sprintf("Not shown: %s strikes (%s) with no identified species (\"Unknown bird\" etc.).",
            fmt_n(n_unknown), fmt_pct(100 * n_unknown / n_all)),
    sprintf("Rows: the %d most-hit species + the %d with the most damaging strikes.",
            length(top_hit), length(top_dmg)),
    "Some names are groups of species (e.g. \"Gulls\").",
    sep = "\n"
  )

  # ---- 7. Shared scale for both panels ----------------------------------------
  # Same max on both x-axes so a bar of 10% is equally long in both panels.
  # +15% headroom for the end labels, then round up to a clean tick step
  # (at most 5 intervals) so the last tick is a round number. Capped at 100%.
  x_need <- max(c(plot_df$share_strikes, plot_df$share_damage), 1) * 1.15
  steps  <- c(1, 2, 5, 10, 20, 25)
  x_step <- steps[which(x_need / steps <= 5)[1]]
  x_max  <- min(ceiling(x_need / x_step) * x_step, 100)

  # ---- 8. Series data: value + label + tooltip per bar --------------------------
  # unname()/as.list() keep these JSON arrays even when only one species is left.
  bar_items <- function(values) {
    unname(Map(function(v, tip) list(value = round(v, 2), lab = fmt_pct(v), tip = tip),
               values, plot_df$tip))
  }
  species_axis <- as.list(plot_df$species)

  # Building blocks reused by both panels
  value_axis <- function(grid, header) {
    list(
      type = "value", gridIndex = grid, min = 0, max = x_max, interval = x_step,
      position = "top",                       # panel header sits above the bars
      name = header, nameLocation = "middle", nameGap = 28,
      nameTextStyle = list(color = col_text, fontSize = 13, fontWeight = 600),
      axisLabel = list(color = col_muted, fontSize = 12, formatter = "{value}%"),
      splitLine = list(lineStyle = list(color = col_grid, width = 1)),
      axisLine  = list(show = FALSE),
      axisTick  = list(show = FALSE)
    )
  }
  category_axis <- function(grid, show_names) {
    list(
      type = "category", gridIndex = grid, data = species_axis,
      inverse = TRUE,                         # first row (most-hit) at the top
      axisLabel = list(show = show_names, interval = 0, color = col_text,
                       fontSize = 12, width = 165, overflow = "truncate"),
      axisLine  = list(show = FALSE),
      axisTick  = list(show = FALSE)
    )
  }
  bar_series <- function(grid, name, values, colour) {
    list(
      type = "bar", name = name, xAxisIndex = grid, yAxisIndex = grid,
      data = bar_items(values),
      barWidth = "60%", barMaxWidth = 18,
      itemStyle = list(color = colour, borderRadius = c(0, 4, 4, 0)),
      label = list(
        show = TRUE, position = "right", color = col_text, fontSize = 12,
        formatter = htmlwidgets::JS("function (p) { return p.data.lab; }")
      ),
      emphasis = list(disabled = TRUE)        # hover is shown by the row shadow
    )
  }

  # ---- 9. The chart: two aligned panels with one shared species axis ---------
  # Built as one ECharts option via e_list(): two side-by-side grids that share
  # rows and scale are much clearer to state directly than through e_flip_coords().
  e_charts() |>
    e_list(list(
      backgroundColor = "transparent",
      textStyle = list(fontFamily = font, color = col_text),
      aria = list(enabled = TRUE),            # screen-reader description

      title = list(
        list(
          text = title_txt, left = 0, top = 4,
          textStyle = list(color = col_text, fontSize = 16, fontWeight = 600),
          subtext = subtitle_txt, itemGap = 8,
          subtextStyle = list(color = col_muted, fontSize = 12, lineHeight = 17)
        ),
        list(
          text = footnote_txt, left = 0, bottom = 4,
          textStyle = list(color = col_muted, fontSize = 12, fontWeight = "normal",
                           lineHeight = 17)
        )
      ),

      # Equal widths keep the shared scale honest; the left 31% holds species names
      grid = list(
        list(left = "31%", width = "29%", top = grid_top, bottom = 72),
        list(left = "67%", width = "29%", top = grid_top, bottom = 72)
      ),
      xAxis = list(value_axis(0, "Share of all strikes"),
                   value_axis(1, "Share of damaging strikes")),
      yAxis = list(category_axis(0, TRUE), category_axis(1, FALSE)),

      series = list(
        bar_series(0, "Share of all strikes",      plot_df$share_strikes, col_base),
        bar_series(1, "Share of damaging strikes", plot_df$share_damage,  col_accent)
      ),

      # Hovering a row highlights the same species in both panels
      axisPointer = list(link = list(list(yAxisIndex = "all"))),
      tooltip = list(
        trigger = "axis", confine = TRUE,
        axisPointer = list(type = "shadow",
                           shadowStyle = list(color = "rgba(255,255,255,0.05)")),
        backgroundColor = "#22262a", borderColor = "rgba(255,255,255,0.12)",
        textStyle = list(color = col_text, fontSize = 12, fontFamily = font),
        extraCssText = "line-height:1.6;",
        formatter = htmlwidgets::JS(
          "function (params) {
             var p = Array.isArray(params) ? params[0] : params;
             return p.data.tip;
           }")
      )
    ))
})
