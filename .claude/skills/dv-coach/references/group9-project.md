# Group 9: Wildlife Strikes on US Civil Aircraft

Source: `resources/project-proposal-dv.pdf`. Members: Christian Bendt Bendix, Peter Wibroe Leth, Kasper Mandal Stehning. Course DV_E26.

## Status log (update this section when something changes)
- **Proposal approved.** Teacher feedback, verbatim:
  > "Seems interesting. Some of the variables types are not correct, but that is not the point here at this stage (needs to be corrected for the final report). Dataset supports the goals of the course and you are good to go."
  → What was wrong and the corrected types: `dataset-codebook.md`. **Every variable table, codebook or data section the agent helps write must use the corrected types.**
- **Tool change:** data handling may be done in **Excel** instead of R (`toolkit-excel.md`). The dashboard is still R Shiny.
- 25 Nov 2026: the repo holds lectures 1–10, the lab exercises, the proposal and the raw data. No dashboard code is in the repo yet. Ask the group where they are before assuming.
- **1 Dec 2026 (Peter + Claude):** cleaned data made. `data-prep/clean_data.py` (Python stdlib; R was not installed on Peter's machine) → `dashboard/data/clean.csv` (84,789 rows × 67 cols, 33 MB, committable) + `data-prep/clean_summary.txt` (missing % per column for the report). Applies every codebook fix: ISO date, HOUR from TIME, 0/1 → TRUE/FALSE, DAMAGE_LEVEL codes → labels with **"M?" kept as its own level "Uncertain"** (default; the group can still decide to merge it), UNKNOWN → missing for OPERATOR/AIRCRAFT/WARNED, SPECIES_KNOWN flag, FLYWAY derived. First dashboard `dashboard/app.R` (untested, R not installed yet): global filters (flyway, years, damaging only) + graphs 1, 2, 3, 4, 6, 7. Plan: demo-ready by 4 Dec, the remaining graphs after. Note for the report: the course says R or Excel for data handling, so describe the Python steps or port them to R if the teacher wants that.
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
