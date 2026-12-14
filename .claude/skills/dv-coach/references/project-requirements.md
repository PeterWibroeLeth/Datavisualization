# Project requirements and grading

Sources: the official guidelines in `project-delivery/guidelines/ProjectDeliveryInstructions.pdf` (open it when exact wording matters), the course description (odin.sdu.dk, T520040101, E26), lecture 1 (course info and plan), and the "Project Delivery Guidelines" on itslearning, as summarized when the group started. If a group member has a newer itslearning announcement, it wins. Ask them to paste it in.

## Course facts (course description)
- **Data Visualization**, 5 ECTS, master level, taught in English, autumn. Teacher: **Parisa Niloofar**. Lab TAs: Nikolaj Kjærås Birkholm and Vivek Misra.
- Grade on the 7-point scale, internal assessment, no second examiner. It is "an overall assessment of" a **group report with individual assessment** and a **written exam on premises**.
- Groups of 2–4 students. **The report must include an "author contribution statement" for each report section.** Assessment is always individual.
- Lecturer office: Ø22-612d-2 (New Mærsk building). Textbook: Tamara Munzner, *Visualization Analysis and Design* (CRC Press, 2014). The slides are based on Alex Lex's *Visualization for Data Science*.
- Learning objectives that the report should show (use them as a checklist):
  - Knowledge: how visual representations help analyse complex data. How to design visualizations that are *expressive* of the data, *effective* for the task and *appropriate* for the technical context.
  - Skills: name, define, use and relate visualization models and techniques, with their possibilities and limitations. **Derive a visualization problem in terms of data, task and technical context.** Design, implement and **evaluate** visualization techniques.
  - Competence: **critique** visualizations. Identify benefits and downfalls, suggest improvements, and justify both.

## Weighting (lecture 1)
- Project 65%: report, dashboard and a short video. Written exam 35%: about six open-ended questions.
- Final grade = 0.65 × individual project grade + 0.35 × exam grade, on the Danish 7-point scale, rounded to a valid grade (e.g. 8.95 → 10, 6.1 → 7).
- Earlier guideline formula: individual project grade = PoC × G / 100 (PoC = percent of contribution, G = group grade), so **the contribution numbers matter for each person's grade**. Example: group grade 10, PoC 60 → 6 → converted to 7; PoC 20 → 2. Equal contributions = **everyone at 100** (not 33 each).
- Written exam: in person at SDU, early January, 90 minutes, about 6–10 open questions, written answers only (no multiple choice), each weighted by difficulty. The course description adds a per-section author contribution statement. **Include both:** a percent-of-contribution table on the front matter and an "Author contribution" line under every section.

## Tools: what changed
- Lecture 1 lists **R and RStudio**. **Update from the teacher: data handling may now be done in Excel instead of R.** The proposal said "Processing (in R)". The final report can say that data cleaning and type conversion were done in Excel (Power Query) or R, whichever the group actually used. It must describe the steps either way.
- The dashboard itself is still the R Shiny dashboard described in the proposal. Excel only replaces the data-wrangling step, and the cleaned table is exported as CSV for Shiny.

## Timeline (lecture 1 plan + proposal)
| When | What |
|---|---|
| 30 Sep | Group formation ✔ |
| 10 Oct | Dataset finalized ✔ (proposal approved; see `group9-project.md`) |
| 27 Nov (w48) | Lecture 11: storytelling, tasks and design evaluation |
| **4 Dec (w49)** | **Project presentation and feedback**. The dashboard should be demo-ready. |
| ~end of Dec | Final hand-in via Digital Exam (exact date announced on itslearning) |
| Jan | Written exam on premises |

## Required deliverables
One zip named `DV_E26_group09.zip` containing:
1. **Report.** It doubles as the user manual and must be downloadable from the dashboard.
2. **Code.** Everything used: the Shiny app, data-prep (R script or a description of the Excel/Power Query steps plus the exported clean CSV), JS for the custom D3 visualization.
3. **Video.** About 2 minutes, demonstrating the most important dashboard features.

## Report skeleton (required headings, in this order)
- Project title, team members with e-mails, **percent-of-contribution table**
- **Abstract:** the data and the main achievements of the visualizations
1. **Background and Motivation**
2. **Project Objectives:** the questions and sub-questions the visualizations answer
3. **Data:** source with link; description of all relevant variables (**with correct variable types**), number of records, special features; data processing and clean-up
4. **Visualization/Dashboard**
   - *Design:* how the data is displayed, **with the visual encodings justified**
   - *Must-have features* (below), with clear, referenced images of the key design and interaction elements
5. **Story/Results:** answer the section 2 questions, compare expectations with findings, say how well the visualization works and how to improve it
6. **Conclusion/Discussion:** what was achieved and how, the challenges, and how the course could be improved

Also from the guidelines: plan the work with weekly deadlines and delegated modules to avoid a December rush (who owns what also feeds the contribution statements).

**Length: minimum 12, maximum 15 A4 pages, including the front page.**

## Must-have features (missing any one = the project is "considered a failure")
| # | Requirement | Group 9 plan |
|---|---|---|
| 1 | ≥ 3 graph types | 8 types planned |
| 2 | ≥ 1 animated graph | Graph 5: airports month-by-month (gganimate / plotly frames) |
| 3 | 1 **AI-generated graph** in the dashboard, documented: platform, prompts, which question it answers | Graph 9: species frequency vs damage rate |
| 4 | ≥ 9 graphs in total, with clear, well-referenced images of key design and interaction elements in the report | 12 planned |
| 5 | **Link to the dashboard** in the report | Posit Connect Cloud (taught in the w41 lab) or shinyapps.io |
| 6 | Option to **download the report as a manual** from the dashboard | `downloadHandler` in the About tab |
| 7 | A **unique, customized visualization** that no existing R/Python function or graph type can produce (hand-drawn, or D3.js and similar) | Graph 11: the animated aircraft strike heatmap in D3 |

## Grading criteria (project)
- **Report:** is the dashboard well documented?
- **Visualization:** does it answer the intended questions effectively? Are all must-haves present? Do the graphs and the animation follow the design guidelines (lectures 2, 4, 7, 8)? Is there a good level of interactivity (lecture 8b, 9)?

## Final submission checklist
- [ ] Zip named `DV_E26_group09.zip`
- [ ] Report 12–15 pages including the front page, all headings in order
- [ ] Names, e-mails, percent-of-contribution table, and an author contribution statement per section
- [ ] ≥ 9 graphs, ≥ 3 types, ≥ 1 animated, 1 AI-generated (documented), 1 custom D3
- [ ] Every graph traceable to a question (Q1–Q5)
- [ ] Variable table uses the lecture 3 types correctly (the proposal feedback asked for this)
- [ ] Encodings justified with course concepts and the lecture named
- [ ] Numbered, captioned screenshots, referenced in the text
- [ ] Public dashboard link, tested in a private browser window
- [ ] Download-manual button works on the deployed app, with the *final* PDF
- [ ] All code included, plus the clean data or instructions for rebuilding it
- [ ] About 2-minute demo video
