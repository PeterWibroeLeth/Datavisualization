# G9: AI generation log

The evidence for must-have 3 and the source for the report's G9 subsection and the
dashboard's About page. Prompts and answers are copied **word for word**, not tidied.

## Setup
- Done by: Christian Bendt Bendix
- Platform: Claude (claude.ai)
- Model: Claude Opus 5.5, Extra effort setting
- Date: 14 December 2026
- Where the prompts came from: Prompt 1 adapted from the lecture 9 lab template, with help from Claude Code; Prompt 2 by us
- Question the graph answers: Q4, "Which animal species are hit most often, and are those the same species that cause damage?"
- Each prompt was sent in its own new chat.

## Run A: Prompt 2 (minimal)
- Time to answer: about 4 minutes
- Prompt sent:

```
I have a dataset of wildlife strikes on planes (FAA data, 4 US states, 1990-2025, about 85k rows). Columns:
INDEX_NR, INCIDENT_YEAR, FLYWAY, SPECIES_ID, SPECIES, SIZE, INDICATED_DAMAGE (TRUE/FALSE), DAMAGE_LEVEL

make a graph in R that shows which species are hit most often and which ones cause the most damage
```

- Full answer (text):

```
I'll write an R (ggplot2) script for your columns and test it on mock data with the same structure before sending it.

I've written the R script species_strikes_damage.R and tested it end to end on 85k rows of mock data with your columns. The species and numbers in preview_mock_data.png are made up, so use it only to see the layout.

How the chart works: it has two panels side by side with one species list down the left.

Number of strikes: which species get hit most often.
Share of strikes that damaged the aircraft: the percentage of each species' strikes that caused damage. Each bar is split into substantial/destroyed (dark orange) and minor/undetermined (light orange).

Why this design: in this kind of data, the species hit most often (doves, gulls, swallows) are rarely the ones that do damage. Geese and deer are hit less often but cause damage much more often. If you sorted one bar chart by count, the dangerous species would mostly drop off the bottom. To avoid that, the chart shows the 15 most-hit species plus the 10 with the most damaging strikes.

To run it:

Set data_file at the top of the script to the path of your CSV.
Run the script. It saves a 300-dpi PNG and prints the table behind the chart in the console, which is handy for writing the report text.

Choices you might want to change (all are settings at the top of the script):

Unknown species are dropped. Rows like "Unknown bird - small" are usually 30–45% of FAA data and would otherwise top the chart. The caption says what share was removed.
Only species with at least 25 strikes can rank on damage. This stops a species with 1 strike and 1 damaging strike from showing as 100%.
What counts as damage: INDICATED_DAMAGE is TRUE, or DAMAGE_LEVEL is S (substantial) or D (destroyed). If your file spells the damage levels out instead of using FAA codes, check the severe line near the top.

It needs the dplyr, tidyr, readr, forcats, stringr, ggplot2 and scales packages. If your data is an .xlsx file, swap read_csv for readxl::read_excel.
```

- Full answer (code): `prompt2_answer_code.R` (attached by the AI as species_strikes_damage.R)
- The AI's own preview (made-up mock data): `screenshots/prompt2-ai-preview-mock-data.png`
- Did the code run as given? Not run: it is a standalone ggplot2 script (white background, reads a CSV), not code for the Shiny dashboard.

## Run B: Prompt 1 (structured)
- Time to answer: about 13 minutes
- Prompt sent (one change from `prompts.md`: "a single graph" instead of "ONE graph"):

```
You are an expert R Shiny developer and data visualization designer. I need a single graph for a Shiny dashboard we already have, for the dataset below. Please prioritize good data visualization practice over fancy features.

## Context
- Dataset: FAA National Wildlife Strike Database, filtered to 4 US states (California, Texas, Illinois, New York), 1990–2025. One row = one reported wildlife strike, 84,789 rows in total.
- The columns that matter here, with their types:
  - INDEX_NR: record ID (categorical nominal, character)
  - INCIDENT_YEAR: year of the strike (numerical discrete, integer, 1990–2025)
  - FLYWAY: the state's bird migration flyway (categorical nominal, factor: Pacific, Central, Mississippi, Atlantic)
  - SPECIES_ID: FAA species code (categorical nominal, character)
  - SPECIES: species name (categorical nominal, character). 573 different values. Around 38% of the rows aren't a real species but one of these: "Unknown bird", "Unknown bird - small", "Unknown bird - medium", "Unknown bird - large", "Unknown bird or bat", "Unknown terrestrial mammal".
  - SIZE: size of the animal (categorical ordinal, ordered factor: Small < Medium < Large, about 11% missing)
  - INDICATED_DAMAGE: was the aircraft damaged (categorical nominal, logical TRUE/FALSE, about 5.7% TRUE overall)
  - DAMAGE_LEVEL: how bad (categorical ordinal, ordered factor: None < Minor < Uncertain < Substantial < Destroyed, about 40% missing)
- 5 sample rows (CSV):
  INDEX_NR,INCIDENT_YEAR,FLYWAY,SPECIES_ID,SPECIES,SIZE,INDICATED_DAMAGE,DAMAGE_LEVEL
  1374309,2011,Pacific,O2111,Rock pigeon,Small,FALSE,
  1704623,2025,Central,ZT000,Meadowlarks,Small,FALSE,
  1050430,2012,Pacific,NE141,White-headed gull complex,Medium,FALSE,
  610101,1991,Central,K1002,Turkey vulture,Large,TRUE,Substantial
  694225,2007,Pacific,UNKBS,Unknown bird - small,Small,FALSE,None
- Heads up: the number of strikes per species is really uneven. A few species have thousands of strikes, most only have a handful.
- Audience: students, teachers and people interested in aviation. Not data experts.
- The question the graph should answer: "Which animal species are hit most often, and are those the same species that cause damage?"

## Process
1. First, briefly say what you assume about the data and the audience, and list the 2–3 key insights the graph should show.
2. Then write the complete code for the graph.
3. After the code, give a short "design rationale" that ties each main design choice to one of the principles below.

## Technical requirements
- The graph goes into an existing Shiny app. The app already has a reactive data frame `filtered()` with the columns above, already filtered by the user's flyway, year-range and "damaging strikes only" controls. Use `filtered()` as the data, so the graph follows those controls.
- Give me the server code as `output$g9_species <- renderEcharts4r({ ... })` and the matching UI line `echarts4rOutput("g9_species", height = "100%")`.
- Use dplyr and echarts4r (the rest of the dashboard uses echarts4r). Comment each step, also any cleaning or filtering you do.
- The code has to run without errors.
- The dashboard is dark: card background #171a1d, main text #e6e8ea, muted text and axis labels #8a9096, grid lines rgba(255,255,255,0.06), accent colour #4ade80. Font is Inter.

## Design requirements (best practices)
- Chart choice: match the chart type to the question (line for trends, bar for comparisons, scatter for relationships, histogram/box for distributions). No pie/donut with more than 3 slices, no 3D, no dual axes.
- Color: one neutral base color plus a single accent for what matters. Colorblind-safe palette for categories. No rainbow palettes.
- Clutter: remove unnecessary gridlines, borders and chart junk. Keep fonts and sizes consistent.
- Labelling: a descriptive, insight-oriented title, clear axis labels with units, readable numbers (commas, %).
- Interactivity with purpose: tooltips for details on demand. Sensible defaults so it's useful as soon as it loads.
- Accessibility: enough contrast, text at least 12px, don't rely on color alone.
- Honesty: don't let small or unreliable groups mislead the reader, and say clearly what's left out and why.

## Output format
1. Assumptions and key insights (bullets)
2. Full code in one code block
3. Design rationale (one line per principle)
4. Three suggested improvements for the next iteration
```

- Full answer (text; the code block is in `prompt1_answer_code.R`):

```
I'll treat this as a fresh brief: design the chart, write the Shiny code, then test-run it in R against mock data shaped like yours before I write up the answer.

The package installer can't reach CRAN from here, so I won't install echarts4r. Instead I'll test the dplyr part in real R and render the exact ECharts option the code produces in a headless browser.

I treated this as a fresh brief and didn't use anything from the earlier chat.

1. Assumptions and key insights

Assumptions

filtered() has the columns and types you listed, with one row per strike. A missing INDICATED_DAMAGE counts as "no damage reported".
"Causes damage" means INDICATED_DAMAGE == TRUE. I didn't use DAMAGE_LEVEL because 40% of it is missing.
Every SPECIES value starting with "Unknown" is not a species. Those rows are left out of the ranking, but the footnote says how many there are, so nothing disappears silently.
"Hit most often" is measured by number of strikes. "Cause damage" is measured by number of damaging strikes. Both are shown as a share (%), so the two panels can use the same scale. The damage rate (how often one strike causes damage) is only in the tooltip, and is hidden for species with fewer than 30 strikes.
Names like "Gulls" or "Meadowlarks" are groups of species. I kept them as they are and the footnote mentions it.
The audience aren't data experts, so the chart uses plain words, no log scales and no statistics terms. The card should be about 560px tall and at least about 600px wide.

Key insights the graph should show. These are expectations, because I haven't seen your data. The title works out the real overlap from whatever is filtered.

A few small, common birds (doves, larks, swallows, kestrels, pigeons) make up a large share of all strikes.
The damage list is mostly different, larger animals (geese, vultures, hawks, gulls, deer). A species with 2% of all strikes can have 15% of the damaging ones.
More than a third of strikes can't be traced to a species, so the ranking only covers identified strikes.

2. Code
[see prompt1_answer_code.R]

How it was tested: I ran this in R with dplyr on simulated data shaped like yours, then drew the chart in ECharts 5.6 and 6.1. Both rendered without errors. I tried six filter cases: everything, damaging strikes only, a very small selection, one species, only unknown species, and no rows. The test found one real bug: jsonlite also has a validate() function, and if it's loaded after shiny it quietly replaces shiny's version. The empty-data check then did nothing, so the code now calls shiny::validate() directly.

I couldn't install echarts4r itself here, so the e_charts() |> e_list() lines were checked against the package source rather than run. Everything else ran as shown.

3. Design rationale
Chart choice: The question compares categories, so I used bars. They're horizontal so species names stay readable. The two measures go in two aligned panels instead of on a dual axis.
Colour: All strikes are neutral grey and damaging strikes are the green accent, because damage is what matters. With only two series and labelled panels, no categorical palette or legend is needed.
Clutter: There are no axis lines, ticks, borders or legend. Gridlines are faint and vertical only. Fonts are Inter at 16/13/12px.
Labelling: The title is an insight worked out from the data (e.g. "Only 4 of the 10 most-hit species are also among the 10 most damaging"). Panel headers say what each bar means, and numbers use % and commas.
Interactivity: The chart is useful without hovering, because every bar has its value. Hovering a row highlights that species in both panels and shows counts, ranks, damage rate and usual size.
Accessibility: Against the #171a1d card, main text is 14:1, muted text 5.4:1, grey bars 3.5:1 and green 10:1. All text is at least 12px. Every value is also written as text, so nothing depends on colour alone. ECharts' aria setting adds a screen-reader description.
Honesty: Both panels use the same scale, and unknown species are counted in the footnote rather than dropped silently. Ranking uses counts, not rates, so tiny groups can't top the list. The damage rate is hidden below 30 strikes, and the subtitle warns when there are fewer than 30 damaging strikes or when the "damaging only" filter makes the comparison meaningless.

4. Three improvements for the next iteration
A table view of the same numbers (e.g. ECharts' dataView or a small DT toggle), so exact values are reachable without hovering.
Show animal size on the chart itself, for example a muted "small / large" tag after each name. Size is the main reason the two lists differ, and right now it's only in the tooltip.
An "any damage vs. serious damage" switch that uses DAMAGE_LEVEL (Substantial/Destroyed), with a clear note about its 40% missing values. Serious damage is closer to what aviation readers care about.

I've attached the code as g9_species_graph.R and a preview, g9_preview_simulated_data.png. The preview is labelled as simulated data, so its species and numbers are not real FAA figures.
```

- Full answer (code): `prompt1_answer_code.R` (attached by the AI as g9_species_graph.R)
- The AI's own preview (simulated data): `screenshots/prompt1-ai-preview-simulated-data.png`
- Did the code run as given? [after deploy: yes / no, and what failed]

## Follow-up prompts
None.

## Manual changes before the graph went into the dashboard
The AI's server code (`prompt1_answer_code.R`) was pasted into `dashboard/app.R` **unchanged**.
Changes to the surrounding page only:
- The G9 card was made full width and 600 px tall, because the AI asked for "about 560px
  tall and at least about 600px wide" and the old half-width card was narrower than that.
- The card header now names it as the AI-generated graph and points to the About page;
  the chart's own title (computed by the AI's code) does the explaining.
- The About page got a box documenting the platform, model, date, question and prompts.

## Comparison and critique (fill in together)
- Unknown species: handled? (38% of rows)
- Skewed counts: log scale or not?
- Small-n species: minimum count or noisy 100% rates?
- Labels: which species are named, readable?
- Colour, clutter, titles vs the lecture 9 best practices
- What Prompt 1 got right that Prompt 2 didn't, and the other way round
- Conclusion: what this says about prompting for visualizations
