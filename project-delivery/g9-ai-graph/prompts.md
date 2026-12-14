# G9: the AI-generated graph, step by step

**What we need:** one chart made by an AI, placed in the dashboard (Wildlife page), with
the AI tool, the prompts and the question it answers written down (must-have 3).
**How:** the same way as the lecture 9 lab: send one lazy prompt and one detailed prompt,
then compare what comes back.
**Time:** about 20 minutes for the person sending the prompts.

---

## Step by step

**1. Pick your AI.** ChatGPT is what the course labs used, so it's the easy choice. Any
other AI is fine. Use the same one for both prompts.

**2. Write down three things** in `log.md` before you start:
- the tool (e.g. ChatGPT)
- the model it says it's using (shown at the top of the chat, e.g. "GPT-5")
- today's date

**3. Lazy prompt (Prompt 2).** Open a **new chat**. Paste the whole Prompt 2 box below and
send it. When the answer has finished, copy **all** of it into `log.md` under "Run A".

**4. Detailed prompt (Prompt 1).** Open **another new chat**, so it can't see the first
one. Paste the whole Prompt 1 box and send it. Copy the full answer into `log.md` under
"Run B".

**5. Don't fix anything.** If the AI makes mistakes, leave them: the mistakes are what we
write about. If the code doesn't run and you send a follow-up message (e.g. "that gives an
error: …"), copy that message and its answer into `log.md` too.

**6. Hand it over.** Paste both answers here in Claude Code (or tell Claude they're in
`log.md`). Claude runs both, takes screenshots, puts the Prompt 1 chart into the dashboard,
adds the description to the About page and drafts the comparison for you to check.

**7. Read it through and approve it.** Check the chart on the website and the comparison
notes. Then write the report part (see the bottom of this file).

Be honest in the log: the Prompt 1 text was adapted from the lecture 9 lab's template with
help from Claude. Write that down. It's allowed by the group's AI policy, and it's better
to say it than to have someone ask.

---

## Prompt 2 (lazy)

Paste the whole box, column list included:

```
I have a dataset of wildlife strikes on planes (FAA data, 4 US states, 1990-2025, about 85k rows). Columns:
INDEX_NR, INCIDENT_YEAR, FLYWAY, SPECIES_ID, SPECIES, SIZE, INDICATED_DAMAGE (TRUE/FALSE), DAMAGE_LEVEL

make a graph in R that shows which species are hit most often and which ones cause the most damage
```

---

## Prompt 1 (detailed, built on the lecture 9 lab prompt)

```
You are an expert R Shiny developer and data visualization designer. I need ONE graph for a Shiny dashboard we already have, for the dataset below. Please prioritize good data visualization practice over fancy features.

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

Why Prompt 1 says what's wrong with the data but not how to fix it: we want to see if the
AI finds the fixes itself (log scale, minimum count, leaving out unknowns). That's what the
comparison is about.

---

## What to write in the report

This goes in section 4, "Must-have features", under "AI-generated graph (G9)". The headings
are already in `report.tex`. Write it in your own words, about half a page, and keep it
plain: say what you did, what came out, and what you think of it. Your own observations
from looking at the two charts are worth more than polished sentences.

1. **The question.** One sentence: which question G9 answers (Q4) and why a chart made by
   an AI was a good fit for it.
2. **How you made it.** Which tool and model, the date, who sent it. That you followed the
   lecture 9 lab: one lazy prompt, one detailed prompt. Quote the lazy prompt in full and
   describe the detailed one by its parts (context, process, technical, design, output),
   and say it was built on the lab's template. Point to `log.md` in the zip for the full
   text.
3. **What came out.** The two charts side by side as one figure. Two or three sentences on
   each: what chart type it chose, and whether it ran first time.
4. **Your critique.** The main part. Go through the same checks for both charts and say
   what you saw:
   - Did it leave out the "Unknown bird" rows (38% of the data)?
   - Log scale or not? Can you read anything, or is it all squashed in one corner?
   - Does a species with 2 strikes show up at 50% damaging?
   - Which species are labelled, and can you read them?
   - Colours, title, axis labels: do they follow the course guidelines?

   Name the lecture for each point, e.g. normalization L7, labels and clutter L8a, marks
   and channels L4. End with what you learned about prompting for charts.
5. **What went into the dashboard.** Which version, and every change you made by hand (or
   "no changes").

In section 5 (Results), add one or two sentences under Q4 with the actual finding.
