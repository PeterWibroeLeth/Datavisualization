# Group 9: Wildlife Strikes on US Civil Aircraft

Source: `resources/project-proposal-dv.pdf`. Members: Christian Bendt Bendix, Peter Wibroe Leth, Kasper Mandal Stehning. Course DV_E26.

## Status log (update this section when something changes)
- **Proposal approved.** Teacher feedback, verbatim:
  > "Seems interesting. Some of the variables types are not correct, but that is not the point here at this stage (needs to be corrected for the final report). Dataset supports the goals of the course and you are good to go."
  → What was wrong and the corrected types: `dataset-codebook.md`. **Every variable table, codebook or data section the agent helps write must use the corrected types.**
- **Tool change:** data handling may be done in **Excel** instead of R (`toolkit-excel.md`). The dashboard is still R Shiny.
- 25 Nov 2026: the repo holds lectures 1–10, the lab exercises, the proposal and the raw data. No dashboard code is in the repo yet. Ask the group where they are before assuming.
- **1 Dec 2026 (Peter + Claude):** cleaned data made. `data-prep/clean_data.py` (Python stdlib; R was not installed on Peter's machine) → `dashboard/data/clean.csv` (84,789 rows × 67 cols, 33 MB, committable) + `data-prep/clean_summary.txt` (missing % per column for the report). Applies every codebook fix: ISO date, HOUR from TIME, 0/1 → TRUE/FALSE, DAMAGE_LEVEL codes → labels with **"M?" kept as its own level "Uncertain"** (default; the group can still decide to merge it), UNKNOWN → missing for OPERATOR/AIRCRAFT/WARNED, SPECIES_KNOWN flag, FLYWAY derived. First dashboard `dashboard/app.R` (untested, R not installed yet): global filters (flyway, years, damaging only) + graphs 1, 2, 3, 4, 6, 7. Plan: demo-ready by 4 Dec, the remaining graphs after. Note for the report: the course says R or Excel for data handling, so describe the Python steps or port them to R if the teacher wants that.
- **11 Dec 2026 (Peter + Claude): map bug found and dashboard v2.**
  - The slide 11 airport map (presentation 4 Dec) was wrong. The data was fine, but `plot_geo` got the sizes via `marker = list(size = ~size)` while `color = ~FLYWAY` split the points into 4 traces, so bubbles took other airports' sizes (JFK, #3 with 6,665 strikes, showed as a speck). Fixed by moving the map to Leaflet. Mention it in the report's evaluation section as a lesson learned.
  - Two airports had wrong coordinates in the FAA export: Del Rio TX (KDRT, 15 strikes, placed in Iowa) and Naper Aero Club IL (LL10, 1 strike, placed in Oregon). `clean_data.py` now fixes them (AirNav/FAA reference points) and checks every airport against a state bounding box. Only 32 cells (16 rows) of `clean.csv` changed. Document this in the report's data clean-up section.
  - **Decision: stay on R Shiny** (no React/JS site) to keep to the proposal and the course tools, but restyle it: `bslib` (page_navbar, sidebar filters, value boxes, cards), `echarts4r` charts, `leaflet` map; `r2d3` is planned for G11. Built: G1 (now 3 panels incl. % damaging), G2 (direct end labels), G3, G4, G6 (flyway / % damaging switch, ≥ 30 strikes), G7 split into two sorted bars. Deep links `?tab=Where`. Tested with `shiny::testServer` and screenshots via `chromote` on Peter's Windows R 4.6.2.
  - **Same day, v3: dark "glass" redesign** (Peter picked the dark Dribbble-style look). `page_sidebar` with a left nav rail + hidden navset, filter pills in one row above the charts, CSS in `dashboard/www/styles.css`. New flyway colours for the dark surface, checked with the dataviz palette validator (adjacent pairs pass): Pacific `#338ced`, Central `#d28e05`, Mississippi `#e24d8b`, Atlantic `#9887ef`; mint `#4ade80` = "all strikes" + UI accent; sequential = mint ramp. New: KPI cards (flyway shares, hero count with ×-growth and sparkline, % damaging per decade) and **G0, strikes per month with a zoom slider** (counts as an extra graph). The old light Okabe-Ito colours from the presentation are replaced, so update report screenshots.
  - Hosting: `deploy/` has a Dockerfile (rocker/shiny + Shiny Server), docker-compose with Caddy (auto HTTPS) and a README for a VPS. Not test-built yet (Docker isn't enabled in WSL). Posit Connect Cloud remains the simple option for the hand-in link.
  - Still to build: G5 animated map, G8, G9 (AI), G10, G11 (D3/r2d3), G12, a table view, manual PDF at `dashboard/www/manual.pdf`, publish on Posit Connect Cloud.
- **13 Dec 2026 (Peter + Claude): HTTPS + dashboard v4.**
  - Hosting: the VPS dashboard is live at **https://vps-7881.onecom-cloud.one** (Caddy + Let's Encrypt, `DOMAIN` in `deploy/.env` on the VPS; `http://<ip>` redirects). Deploys run from `main` via GitHub Actions.
  - New pages **Wildlife** and **Consequences**. Built: **G5** animated Leaflet bubble map (frames = calendar months summed over the selected years, play button on a Shiny slider, one radius scale over all frames); **G8** box plot of height by phase (airborne only, log10 axis, box stats on log10, whiskers 1.5×IQR, no outliers, phases with ≥ 30 strikes); **G10** 100% stacked bars size × damage level ("Uncertain" = M? kept as own level, None = grey); **G11** custom D3 aircraft (`dashboard/www/aircraft.js`, r2d3, D3 v5): commercial twin-engine jets = AC_CLASS A, AC_MASS 4–5, NUM_ENGS 2 (n = 40,954); fill = % of strikes that struck/damaged each part, Struck/Damaged toggle, month play + month buttons, fixed colour scale over months, hover details; **G12** effect bars (EFFECT split on commas, None left out and reported in the subtitle).
  - Findings checked in the data: approach and climb strikes have median height 500 ft; all descent strikes are above 3,000 ft (median ≈ 10,000 ft). Large animals: 44.8% of strikes cause some damage level vs 3.5% for small.
  - Still to do: **G9 (AI-generated graph)**, manual PDF at `dashboard/www/manual.pdf`, optional table view, updated report screenshots.
- Work plan in the proposal (Claude-estimated): static graphs by 1 Nov, Shiny + filters by 8 Nov, animation + AI graph by 15 Nov, D3 aircraft by 22 Nov, publish by 29 Nov, **presentation 4 Dec**, report 30 Nov–20 Dec, video and zip 21–27 Dec. Workstream owners were still "[to assign]". Encourage the group to fill in owners, because that feeds the contribution statements.

## Overarching question
When, where and how does wildlife strike civil aircraft in the US, and has the problem really grown, or have we just become better at reporting it?

## Questions → graphs (proposal plan)
| # | Q | Graph | Type | Notes / design guidance |
|---|---|---|---|---|
| 1 | Q1 Trend | Strikes per year, all vs damaging | Line | Damaging ≈ 5.7%, so on a shared axis it is a flat line at the bottom. Use small multiples, or index both to 1990 = 100, or plot the % damaging. **No dual axis** (L9). |
| 2 | Q1 | Strikes per year by flyway | Line | Use fixed flyway colors, the same on every tab. Label lines directly (L8a). |
| 3 | Q2 When | Month × hour of day | Heatmap | Ordinal × ordinal. Sequential single-hue color. 40% of records have no TIME, so note n. |
| 4 | Q2 | Strikes per month, one panel per flyway | Faceted bar | Small multiples (L8a/L9). Shared y-axis, or normalized share per month if the states differ a lot in size. |
| 5 | Q2 | Airports month by month | **Animated** bubble map | Must-have #2. Fixed scale, month label, area ∝ n. Pair it with small multiples to answer "eyes beat memory". |
| 6 | Q3 Where | Strikes per airport | Interactive bubble map | Leaflet/plotly. Area ∝ n (sqrt radius). Tooltip with airport and n. |
| 7 | Q3 | Strikes and damage share by flight phase | Bar | Sort by value. Damage share as a second sorted bar or a dot, not a dual axis. |
| 8 | Q3 | Height by flight phase | Box plot | Zero-inflated and skewed: pseudo-log scale or airborne only. Show n per phase. |
| 9 | Q4 Wildlife | Species frequency vs damage rate | Scatter (**AI-generated**) | Must-have #3. Log the prompts verbatim. Exclude unknowns, set a minimum n, label the top species. Critique the AI output in the report. |
| 10 | Q4 | Bird size vs damage level | 100% stacked bar | SIZE and DAMAGE_LEVEL ordinal. Sequential palette in damage order. Decide what to do with "M?". |
| 11 | Q5 On the aircraft | Where birds hit a commercial aircraft | **Custom animated D3 heatmap** | Must-have #7. Filter to commercial (AC_CLASS A, larger AC_MASS). Fill = struck/damaged rate per part. Animate by month. |
| 12 | Q5 | Effect on flight | Bar | EFFECT is multi-valued: split first. Sorted horizontal bars. Exclude "None", or show it separately. |

Graph types: line, heatmap, bar, faceted bar, map, box plot, scatter, stacked bar, custom → well above the "≥ 3 types" requirement.

## Dashboard plan
Tabs: Overview · When · Where · Wildlife · Consequences · About (manual download, data source, AI-graph documentation). Global filters: flyway, year range, "damaging strikes only". They should update all graphs through one shared reactive (linked views, L9). Plotly tooltips give details on demand (Shneiderman, L8b). Publish on Posit Connect Cloud.

## AI-use policy the group committed to (proposal §6)
AI helps with debugging, as a knowledge bank and as a sparring partner. The analysis, design choices and conclusions are the group's own. The only exception is graph 9, which is generated by AI and documented. The agent must respect this: explain, review and debug freely, but for report prose default to outlines and feedback. Keep a clear line between graph 9 and everything else.
