# Report guide (12–15 A4 pages including the front page)

The report is also the dashboard's user manual, because it is downloaded from the app. Write it so a reader can use the dashboard from it: annotated screenshots, plus "how to use" notes for each tab.

## Page budget (~14 pages)
| Section | Pages |
|---|---|
| Front page: title, members + e-mails, percent-of-contribution table, dashboard link | 1 |
| Abstract | 0.3 |
| 1 Background and Motivation | 0.7 |
| 2 Project Objectives | 0.7 |
| 3 Data (source, variable table, processing) | 2 |
| 4 Visualization/Dashboard (design, encodings, must-haves, screenshots) | 5 |
| 5 Story/Results | 3 |
| 6 Conclusion/Discussion | 1 |
| References | 0.3 |

Screenshots use up pages quickly. Crop them tightly and put two side by side. End every section with *"Author contribution: …"*.

## Section by section

**Abstract.** 4–6 sentences covering the data (FAA strikes in 4 flyway states, 1990–2025, 84,789 records), the questions, what the dashboard lets you do, and 2–3 headline findings. Write it last.

**1 Background and Motivation.** Reuse the proposal: Flight 1549, growth in reported strikes, the "more danger or more reporting?" puzzle. Keep it concrete.

**2 Project Objectives.** The overarching question plus Q1–Q5 (see `group9-project.md`). Add sub-questions where a graph answers something more specific. Good questions are *answerable with the data* (the variables exist and are not mostly missing), *visual* (trends, distributions, comparisons, relationships, geography, change over time) and *varied* across variable types, so they naturally need different graph types. Include a **question → graph table**, which doubles as the checklist that every graph earns its place.

**3 Data.** This section carries the proposal feedback ("some of the variable types are not correct").
- Source with link (FAA Wildlife Strike Database), terms of use, the export date (8 Oct 2026), and that the FAA field list is the codebook.
- Records: 357,341 × 102 in the full export, filtered to TX/CA/NY/IL and 1990–2025, giving **84,789**. Say why: flyways, the ~100k guideline, and 2026 is incomplete.
- **Variable table** with columns *Name | Meaning | Type (lecture 3) | Values/unit | Missing % | Used in graph(s)*. Use **only** the four lecture 3 types: *numerical continuous, numerical discrete, categorical nominal, categorical ordinal*. Never write "binary flag", "spatial", "discrete / ordinal" or a slash between two types. The corrected table is in `dataset-codebook.md`.
- Records **before and after** cleaning (not only after filtering: also say how many rows/columns were dropped in cleaning, if any), time span, geographic coverage, special features (hierarchy, missing-data patterns).
- **Processing.** List each step and why: filter, drop columns, fix storage types, recode unknowns to missing, order ordinal levels, split multi-valued fields, derive variables. State the tool honestly: Excel/Power Query or R.
- **Data quality:** voluntary reporting, unknown species, missing phase and height, sparse costs, HEIGHT = 0 for ground events, multi-valued EFFECT.

**4 Visualization/Dashboard.**
- Layout and navigation with an annotated screenshot (tabs: Overview, When, Where, Wildlife, Consequences, About; the global filters). Justify the structure with **Shneiderman's mantra** (L8b): overview first (Overview tab), zoom and filter (global filters), details on demand (plotly tooltips).
- **For each graph:** the question it answers, the graph type, the marks and channels (x, y, color, size, facet), and a justification in course terms. Pattern:
  > *Figure 3 shows strikes by month (rows) and hour (columns) as a heatmap. Month and hour are ordinal, so they keep their natural order on two position axes. The count is quantitative, so it is encoded with a single-hue sequential lightness scale rather than a rainbow scale (L2a, L4). Because the color legend is binned into 6 classes, values can be compared more accurately (Padilla et al., L2a).*
- **Interaction:** filters, tooltips, linked views (L9), why each one helps.
- **Must-haves table:** requirement → figure/tab, so the grader can tick them off.
- **Animated graph:** what changes, the transition settings, how change blindness is handled (fixed axes and scales, a visible month label, shadow trails; L2b). Say why animation is used here rather than small multiples (L8a "eyes beat memory"). Offer the small-multiple version as a toggle if possible.
- **Custom D3 visualization:** sketch → final; why no standard chart can do it; each encoding (part position = identity, color lightness = strike rate, time = animation step).
- **AI-generated graph:** use the template below.

**5 Story/Results.** Answer Q1–Q5 in order, citing figures. For each: what you expected → what the data shows → how confident you are, given the caveats. Use **association language** (L3). Example: "strikes rose with … ; the data cannot separate more strikes from more reporting". End with how well the dashboard works and concrete improvements.

**6 Conclusion/Discussion.** What was achieved, the technical and design challenges (data types, Excel vs R, D3 in Shiny), what you would do differently, and feedback on the course (explicitly requested).

## AI-generated graph: documentation template
> **Platform and model:** e.g. Claude (claude.ai), model name as shown, or ChatGPT
> **Date:**
> **Prompts (verbatim, in order):** 1. "…" 2. "…"
> **Output:** R code / image. **What we changed afterwards:** (nothing / list)
> **Question answered:** Q4. Which species are struck most often, and which are most dangerous?
> **Our critique (L8a template):** data, marks/channels, appropriateness, readability without labels, what we would change. Point out guideline violations, for example a rainbow scale, a truncated axis or overplotting.

The lab-9 prompt template (`exercises/Week 9/Lecture 9 Exercises - DV.pdf`) is a good, documented starting prompt. The AI graph must really be generated by the AI and logged verbatim. Keep it separate from graphs the group designed with AI help for debugging.

## Figures
- Number every figure, give it a caption, and refer to it in the text ("see Figure 4").
- Readable font sizes. Export at sufficient resolution.
- The brief asks for "clear and well-referenced images showing the key design and interaction elements".

## Writing help policy
The report is graded individually through the contribution statements. Default to outlines, bullet content, feedback and line edits on drafts the group wrote. Draft full prose only when explicitly asked, and base it only on what the group actually built and found. Never invent findings or numbers. Compute them from the data or ask.
