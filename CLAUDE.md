# Data Visualization (DV_E26), Group 9: Wildlife Strikes on US Civil Aircraft

This repo holds the course material and project work for SDU Data Visualization, Fall 2026 (teacher Parisa Niloofar). Group: Christian Bendt Bendix, Peter Wibroe Leth, Kasper Mandal Stehning.

## Course expert
- **Skill `dv-coach`** (`.claude/skills/dv-coach/`) loads automatically for anything about the course or project. Invoke it explicitly with `/dv-coach`.
- **Subagent `dv-expert`** (`.claude/agents/dv-expert.md`) handles self-contained jobs, e.g. "use the dv-expert agent to review section 4 of the report against the requirements".
- Project facts, decisions and teacher feedback are in `.claude/skills/dv-coach/references/group9-project.md`. **Append new decisions there** so every member's Claude knows them.

## Key facts
- Proposal approved. Teacher feedback: *"Some of the variables types are not correct … needs to be corrected for the final report."* The corrected types are in `.claude/skills/dv-coach/references/dataset-codebook.md`. Use them in all data work and in the report.
- Data handling may be done in **Excel** (Power Query) or R. The dashboard is R Shiny, published on Posit Connect Cloud.
- Presentation 4 Dec 2026. Final zip `DV_E26_group09.zip` (report 12–15 pages + code + ~2 min video) due around the end of December.

## Repo layout
- `lectures/`: slides L1–L10 (PDF)
- `exercises/Week N/`: lab sheets and data
- `project-delivery/guidelines/`: the official Project Delivery Guidelines (PDF): report skeleton, must-haves, hand-in, grading
- `project-delivery/report/`: the final report
- `project-delivery/g9-ai-graph/`: the AI-generated graph (G9): the prompts to send and the generation log
- `resources/project-proposal-dv.pdf`: the approved proposal
- `resources/data.xlsx`: raw FAA export, 158 MB. **Git-ignored. Never commit it** (GitHub rejects files over 100 MB). Share it via OneDrive/Teams. Commit only cleaned, filtered data.
