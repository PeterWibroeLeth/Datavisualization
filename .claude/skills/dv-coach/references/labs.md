# Lab exercise index (`exercises/`)

Point group members at a lab they can redo when they need practice with a technique. Note: the folder numbers do not match the lecture numbers.

| Folder | File(s) | What it practices | Data |
|---|---|---|---|
| Week 1 | `DV_Lab1_Basics.pdf`, `Solutions - Week 38.pdf`, `TorfsBrauer-Short-R-Intro-1.pdf` | Installing R/RStudio, vectors, `data.frame`, `mean`, base `plot` | generated |
| Week 2 | `Exercises - Week 39.pdf`, `dplyr-cheatsheet.pdf` | Vectors, lists, matrices, data frames, base plot styling; **dplyr** select/filter/mutate/summarize/group_by, pipes | `starwars` |
| Week 3 | `Exercises - Week 40.pdf` (= `Lecture 3 - Exercises - DV.docx`), `import-cheatsheet.pdf`, `import.csv`, `asia.xlsx`, `Solutions - Week 39.pdf` | **Import** (`read_csv`, `read_excel`), **ggplot2 intro**: aes, geoms, colors, scales, facets, themes; top-N bar, stacked bar, histogram, box plot, pie, colored scatter | mtcars, starwars, asia (gapminder) |
| Week 4 | `Exercises 4.1.pdf` | dplyr in depth (`%in%`, `str_detect`, arrange, distinct, count) | billboard, mpg, mtcars, starwars |
| Week 4 | `Exercise 4.2.pdf` | **gganimate** (`transition_states`, `enter_fade`, `ease_aes`, `anim_save`, `transition_time`, `shadow_mark`) and **ggplotly** | mtcars, gapminder |
| Week 5 | `Exercise 5.pdf` (lecture 6 lab) | **Shiny**: tabs, `selectInput`, reactive filter, `geom_hline` mean line, **heatmap with `geom_tile` + `scale_fill_viridis_c`** (leave missing combinations blank, not 0), time series with `dateRangeInput` + `validate(need())`, **`transition_reveal`** with fixed axes, **D3 time series** (scales, axes, `d3.line`, tooltips), **publishing to Posit Connect Cloud** (`rsconnect::writeManifest()`, GitHub, republish) | mpg, economics |
| Week 5 | `mpg.csv` | data for the above | |
| Week 6 | `Exercise 5 & 6.pdf`, `d3-bubbles.html` | Same Shiny/D3 sequence plus **D3 bubble chart** (`d3.scaleSqrt` for area, `scaleOrdinal`, `forceSimulation`, `forceCollide`, tooltip, drag, legend filter, size slider, zoom) | fruit vitamin C |
| Week 7 | `Exercise 7.pdf` | D3 force bubble chart + combine tabs + publish (same as above) | |
| Week 7 | `Exercise 8.pdf` | **Using AI (ChatGPT recommended) to generate R graphs**: bar, line, histogram, scatter, pie, colors, calendar heatmap, Shiny, map, interaction; asking AI to explain or critique a graph image | `commits.csv` (itslearning) |
| Week 8 | `Lecture 8 - Exercises - DV.pdf` | Same AI exercise sheet | |
| Week 9 | `Lecture 9 Exercises - DV.pdf` | **Two structured prompts for AI-generated Shiny dashboards** with explicit design rules (KPI boxes, ≤ 5 visuals, no pie > 3 slices, no 3D, no dual axes, bars from zero and sorted, Okabe-Ito/viridis, insight titles, a reset button, ≥ 12 px text, consistent colors). Compare the outputs. | own dataset |

## How the labs map onto the project
- Cleaning → Week 2–4 (dplyr), or `toolkit-excel.md` for the Excel route.
- Static graphs → Week 3. Heatmap → Week 5 assignment 3.
- Animation → Week 4 (4.2) and Week 5 (4b `transition_reveal`).
- Shiny + filters + `validate` → Week 5. Publishing → Week 5/6/7 "Publish with Posit Connect Cloud".
- Custom D3 → Week 5 assignment 5 + Week 6/7 bubble chart.
- **AI-generated graph** → Week 7/8 (ChatGPT exercises) and Week 9 (prompt templates). The Week 9 design-rule list doubles as a checklist for critiquing the AI graph.
