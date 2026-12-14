# -----------------------------------------------------------------------------
# Wildlife strikes by species: which species are hit most often,
# and which ones damage the aircraft
#
# Data: FAA Wildlife Strike Database extract (4 US states, 1990-2025)
# Expected columns: INDEX_NR, INCIDENT_YEAR, FLYWAY, SPECIES_ID, SPECIES,
#                   SIZE, INDICATED_DAMAGE (TRUE/FALSE), DAMAGE_LEVEL
#
# Output: one figure with two aligned panels sharing the species axis
#   left  = number of strikes per species
#   right = share of those strikes that damaged the aircraft,
#           split into minor vs substantial/destroyed damage
# -----------------------------------------------------------------------------

library(dplyr)
library(tidyr)
library(readr)
library(forcats)
library(stringr)
library(ggplot2)
library(scales)

# ---- Settings ---------------------------------------------------------------
data_file      <- "wildlife_strikes.csv"        # path to your data (use readxl::read_excel for .xlsx)
output_file    <- "species_strikes_damage.png"
top_by_strikes <- 15    # species shown because they are hit most often
top_by_damage  <- 10    # species shown because they caused the most damaging strikes
min_strikes    <- 25    # minimum strikes for a species to rank on damage (avoids 1-of-1 = 100%)
drop_unknown   <- TRUE  # drop "Unknown bird - small/medium/large" etc.

# Colours (validated: blue for counts, a two-step orange ramp for damage severity)
col_strikes <- "#257de0"
col_minor   <- "#f59a66"
col_severe  <- "#c2410c"
ink         <- "#191919"
ink_muted   <- "#666666"
baseline    <- "#c2c2c2"

# ---- Load & clean -----------------------------------------------------------
strikes <- read_csv(data_file, show_col_types = FALSE)

strikes <- strikes |>
  mutate(
    SPECIES      = str_squish(as.character(SPECIES)),
    level        = toupper(str_squish(as.character(DAMAGE_LEVEL))),
    # FAA damage codes: N = none, M = minor, M? = undetermined, S = substantial, D = destroyed
    severe       = level %in% c("S", "D", "SUBSTANTIAL", "DESTROYED"),
    damage_flag  = toupper(as.character(INDICATED_DAMAGE)) %in% c("TRUE", "T", "1", "YES", "Y"),
    damaged      = damage_flag | severe
  )

is_unknown    <- is.na(strikes$SPECIES) |
  str_detect(strikes$SPECIES, regex("^unknown", ignore_case = TRUE))
share_unknown <- mean(is_unknown)
if (drop_unknown) strikes <- strikes[!is_unknown, ]

year_range <- range(strikes$INCIDENT_YEAR, na.rm = TRUE)

# ---- Summarise per species --------------------------------------------------
by_species <- strikes |>
  group_by(SPECIES) |>
  summarise(
    strikes  = n(),
    damaging = sum(damaged),
    severe   = sum(severe),
    .groups  = "drop"
  ) |>
  mutate(
    minor       = damaging - severe,
    damage_rate = damaging / strikes
  )

most_hit <- by_species |>
  slice_max(strikes, n = top_by_strikes, with_ties = FALSE) |>
  pull(SPECIES)

most_damage <- by_species |>
  filter(strikes >= min_strikes) |>
  slice_max(damaging, n = top_by_damage, with_ties = FALSE) |>
  pull(SPECIES)

plot_species <- by_species |>
  filter(SPECIES %in% union(most_hit, most_damage)) |>
  mutate(SPECIES = fct_reorder(SPECIES, strikes))   # most-hit species at the top

# Print the numbers behind the chart (handy for the report text)
plot_species |>
  arrange(desc(strikes)) |>
  mutate(damage_rate = percent(damage_rate, accuracy = 0.1)) |>
  select(SPECIES, strikes, damaging, severe, damage_rate) |>
  print(n = Inf)

# ---- Long format: one row per bar segment -----------------------------------
panel_left  <- "Number of strikes"
panel_right <- "Share of strikes that damaged the aircraft"

lbl_severe <- "Substantial damage or destroyed"
lbl_minor  <- "Minor or undetermined damage"

bars <- bind_rows(
  plot_species |>
    transmute(SPECIES, panel = panel_left, part = "All strikes", value = strikes),
  plot_species |>
    select(SPECIES, strikes, minor, severe) |>
    pivot_longer(c(severe, minor), names_to = "part", values_to = "n") |>
    transmute(
      SPECIES,
      panel = panel_right,
      part  = if_else(part == "severe", lbl_severe, lbl_minor),
      value = n / strikes
    )
) |>
  mutate(
    panel = factor(panel, levels = c(panel_left, panel_right)),
    # first level sits at the far end of the stack, so severe damage is anchored at the baseline
    part  = factor(part, levels = c(lbl_minor, lbl_severe, "All strikes"))
  )

fmt_rate <- function(x) if_else(x > 0 & x < 0.01, "<1%", percent(x, accuracy = 1))

end_labels <- bind_rows(
  plot_species |> transmute(SPECIES, panel = panel_left,  value = strikes,     label = comma(strikes)),
  plot_species |> transmute(SPECIES, panel = panel_right, value = damage_rate, label = fmt_rate(damage_rate))
) |>
  mutate(panel = factor(panel, levels = c(panel_left, panel_right)))

# Invisible points that give each panel room for its end labels
headroom <- end_labels |>
  group_by(panel) |>
  summarise(value = max(value) * 1.18, .groups = "drop") |>
  mutate(SPECIES = levels(plot_species$SPECIES)[1])

# ---- Plot -------------------------------------------------------------------
subtitle <- str_glue(
  "{comma(nrow(strikes))} strikes with an identified species, {year_range[1]}-{year_range[2]}. ",
  "Shown: the {top_by_strikes} species hit most often, plus the {top_by_damage} with the most damaging strikes."
)

caption <- str_glue(
  "Damage = INDICATED_DAMAGE is TRUE, or DAMAGE_LEVEL is substantial (S) or destroyed (D). ",
  "{if (drop_unknown) paste0(percent(share_unknown, accuracy = 1), ' of strikes had no identified species and are excluded. ') else ''}",
  "\nSource: FAA Wildlife Strike Database."
)

p <- ggplot(bars, aes(x = value, y = SPECIES)) +
  geom_col(aes(fill = part), width = 0.62, colour = "white", linewidth = 0.5) +
  geom_vline(xintercept = 0, colour = baseline, linewidth = 0.4) +
  geom_text(
    data = end_labels,
    aes(label = paste0("  ", label)),
    hjust = 0, size = 3.4, colour = ink
  ) +
  geom_blank(data = headroom) +
  facet_wrap(~panel, ncol = 2, scales = "free_x") +
  scale_x_continuous(expand = expansion(mult = c(0, 0))) +
  scale_fill_manual(
    values = c("All strikes" = col_strikes, setNames(col_minor, lbl_minor), setNames(col_severe, lbl_severe)),
    breaks = c(lbl_severe, lbl_minor),   # legend only explains the damage split
    name   = NULL
  ) +
  labs(
    title    = "Which species are hit most often, and which ones damage the aircraft",
    subtitle = subtitle,
    caption  = caption
  ) +
  theme_minimal(base_size = 12) +
  theme(
    panel.grid         = element_blank(),
    axis.title         = element_blank(),
    axis.text.x        = element_blank(),            # every bar carries its own value
    axis.text.y        = element_text(colour = ink, size = 10.5),
    strip.text         = element_text(colour = ink, face = "bold", size = 11.5, hjust = 0),
    panel.spacing.x    = unit(1.6, "lines"),
    plot.title         = element_text(colour = ink, face = "bold", size = 16),
    plot.subtitle      = element_text(colour = ink_muted, size = 10.5, margin = margin(b = 8)),
    plot.caption       = element_text(colour = ink_muted, size = 8.5, hjust = 0, lineheight = 1.2),
    plot.title.position   = "plot",
    plot.caption.position = "plot",
    legend.position    = "top",
    legend.justification = "right",
    legend.text        = element_text(colour = ink_muted, size = 10),
    legend.key.size    = unit(0.9, "lines"),
    plot.background    = element_rect(fill = "white", colour = NA),
    plot.margin        = margin(16, 20, 12, 16)
  )

print(p)

ggsave(
  output_file, p,
  width  = 11,
  height = 2.4 + 0.3 * nlevels(plot_species$SPECIES),
  dpi    = 300,
  bg     = "white"
)
