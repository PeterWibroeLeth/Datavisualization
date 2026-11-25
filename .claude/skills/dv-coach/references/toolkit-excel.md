# Excel workflow for data handling (now allowed instead of R)

The full export (`resources/data.xlsx`, 158 MB, 357,341 rows × 102 columns) is too big to edit comfortably as a worksheet. **Use Power Query** (Data → Get Data → From File → From Workbook). It records every step, and that recording is the documentation section 3 of the report needs. The steps are reproducible, so anyone in the group can refresh them.

## Recommended pipeline (Power Query editor)
1. **Source:** load `Sheet1`. Check "Use first row as headers" (`Promote Headers`).
2. **Filter rows:** `STATE` in {TX, CA, NY, IL} and `INCIDENT_YEAR` ≤ 2025. Expect **84,789 rows** and check the count in the status bar. 2026 only runs to 2 Oct and would make the trend dip falsely.
3. **Remove columns:** right-click → *Remove Other Columns* and keep only the list in `dataset-codebook.md` ("Keep"). Removing the rest is the cleanest answer to the proposal feedback.
4. **Change Type:** set every column explicitly. Do not trust auto-detect. Power Query's *Changed Type* step guesses from the first 200 rows, and that is how mixed columns break. Mapping:
   | Course type (L3) | Power Query type | Columns |
   |---|---|---|
   | numerical continuous | Decimal / Whole Number | HEIGHT, SPEED, DISTANCE, LATITUDE, LONGITUDE, COST_* |
   | numerical discrete | Whole Number | INCIDENT_YEAR (as a count axis), NUM_ENGS, NR_INJURIES, NR_FATALITIES |
   | date | Date | INCIDENT_DATE (stored as **text** "YYYY-MM-DD" in the export) |
   | time | Time | TIME (text "HH:MM", ~33k cells are only spaces → null) |
   | categorical nominal | **Text** | AIRPORT_ID, AIRPORT, STATE, OPERATOR, AIRCRAFT, PHASE_OF_FLIGHT, SPECIES, RUNWAY, FLT, AC_CLASS, TYPE_ENG, all 0/1 flags (→ "Yes"/"No" or TRUE/FALSE) |
   | categorical ordinal | **Text**, plus a numeric sort-key column | DAMAGE_LEVEL, SIZE, TIME_OF_DAY, NUM_STRUCK, NUM_SEEN, AC_MASS, INCIDENT_MONTH (when used as a category) |
   Codes stored as numbers (RUNWAY, FLT, AMA/AMO/EMA/EMO, ENG_x_POS, AC_MASS) become **Text**, because arithmetic on them is meaningless (like the area-code example in L3).
5. **Replace unknowns with null:** `AIRPORT_ID = "ZZZZ"`, `AIRPORT = "UNKNOWN"`, `OPERATOR = "UNKNOWN"`, `AIRCRAFT = "UNKNOWN"`, `TIME` = blank/spaces, `WARNED = "Unknown"`. Keep the unknown-species rows, but add `SPECIES_KNOWN = not Text.StartsWith([SPECIES], "Unknown")`.
6. **Ordinal recodes** (Add Column → Conditional Column), each with a sort key:
   - `DAMAGE_LEVEL`: N=0 None, M=1 Minor, M?=2 Uncertain (minor/substantial unknown), S=3 Substantial, D=4 Destroyed. Decide and document where to put **M?**: separate level, or merged with M.
   - `SIZE`: Small=1, Medium=2, Large=3.
   - `TIME_OF_DAY`: Dawn=1, Day=2, Dusk=3, Night=4.
   - `NUM_STRUCK` / `NUM_SEEN`: "1" (stored as a number!), "2-10", "11-100", "More than 100". Convert the column to Text **first**, then order 1–4.
7. **Multi-valued fields:** `EFFECT` and `PRECIPITATION` hold comma-separated lists ("Other, Precautionary Landing"). For counting, use *Split Column → By Delimiter → Rows* in a **separate query** (one row per effect). Never make a pie chart of the raw field. L8a: no pies when multiple answers are allowed.
8. **Derived columns:** `MONTH_NAME` (ordered), `HOUR` from TIME, `FLYWAY` (TX→Central, CA→Pacific, NY→Atlantic, IL→Mississippi), `DAMAGING` = INDICATED_DAMAGE as Yes/No.
9. **Wide → long for aircraft parts** (feeds the D3 aircraft and graph 12): select the `STR_*` and `DAM_*` columns → *Unpivot Columns*, giving `PART`, `KIND` (struck/damaged), `VALUE`. Keep this in its own query.
10. **Close & Load To…** → *Only Create Connection* for the big queries, then load or export the result. **Export as CSV (UTF-8)** for Shiny: File → Save As → CSV UTF-8. Excel's PivotTables and PivotCharts on the loaded table are fine for exploration.

## Pitfalls
- **Excel writes dates in the CSV using the PC's locale** (Danish dd-mm-yyyy). Before export, set INCIDENT_DATE to the format `yyyy-mm-dd` (Format Cells → Custom). Otherwise R's `read_csv` sees text.
- **The Danish locale writes decimal commas and uses `;` as the separator** in "CSV". Either use `read_csv2()` in R or change Excel's separators. Check one LATITUDE value after reading.
- Do not "Save" the 158 MB source after editing it. Keep `resources/data.xlsx` untouched as the raw source.
- Excel's row limit is 1,048,576, so the full export fits, but it is slow. Filtering in Power Query before loading avoids that.
- Write each applied step in the report (the *Applied Steps* pane lists them). A screenshot of that pane is good evidence for "data processing".

## Equivalent R (if part of the group prefers R)
See `toolkit-r.md` §2. Both routes must produce the same clean CSV with the same column names, so the Shiny app does not care which tool made it.
