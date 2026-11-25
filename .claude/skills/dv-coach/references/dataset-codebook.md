# Dataset codebook: FAA Wildlife Strike Database (Group 9)

**Raw file:** `resources/data.xlsx`. One sheet (`Sheet1`), **357,341 rows × 102 columns**, 1 Jan 1990 – 2 Oct 2026. 158 MB, over GitHub's 100 MB limit, so it is git-ignored and must never be committed.
**Project subset:** `STATE ∈ {TX, CA, NY, IL}` and `INCIDENT_YEAR ≤ 2025` → **84,789 rows** (TX 30,743 · CA 24,115 · NY 16,112 · IL 13,819). This matches the proposal.
**Official field definitions:** the FAA field list linked in the proposal. Code tables for AMA/AMO/EMA/EMO, TYPE_ENG, AC_MASS and others are there.

All numbers below come from profiling the actual file (`scripts/profile_xlsx.py`, 25 Nov 2026). "Missing %" is for the 84,789-row subset. Re-run the script if the filter changes. Never quote counts from memory.

## The proposal feedback, and what was wrong
> *"Seems interesting. Some of the variables types are not correct, but that is not the point here at this stage (needs to be corrected for the final report). Dataset supports the goals of the course and you are good to go."*

Problems in the proposal's variable table (section 3):
1. **Types outside the course vocabulary.** "Binary flags", "spatial" and "Nominal / spatial" are not lecture 3 types. Lecture 3 defines exactly four: **numerical continuous, numerical discrete, categorical nominal, categorical ordinal**. A 0/1 flag is **categorical nominal** (two unordered levels). LATITUDE/LONGITUDE are **numerical continuous**, and "spatial" describes their *use* as position (L10), not their type.
2. **Several variables lumped under one slash type.** "INCIDENT_YEAR, INCIDENT_MONTH, TIME_OF_DAY → Discrete / ordinal" mixes types. Give one row per variable and one type each.
3. **Codes that look like numbers were treated as numbers.** AIRPORT_ID, RUNWAY, FLT, INDEX_NR, AMA/AMO/EMA/EMO and ENG_x_POS are identifiers or codes. Lecture 3's telephone-area-code example says these are **categorical nominal**.
4. **Storage types in the file are wrong or mixed** (the "type" a tool sees). The final dataset must fix them:
   - `INCIDENT_DATE` is stored as **text** "YYYY-MM-DD" and must become a date.
   - `TIME` is text "HH:MM", and ~33k cells in the full file are blank strings of spaces. Convert to a time or derive HOUR, with blanks as missing.
   - `NUM_STRUCK` / `NUM_SEEN` mix a **number** (`1`) and **text** bins (`2-10`, `11-100`, `More than 100`). They are **categorical ordinal** and must be stored as ordered text.
   - `RUNWAY` (21k numbers + 53k text like `17R`), `FLT`, `AMA`, `REG`: mixed number/text → text (nominal).
   - `AC_MASS` (1–5) is stored as a number, but it is a mass *class*, so it is **categorical ordinal**.
   - All `STR_*`, `DAM_*`, `ING_*`, `INDICATED_DAMAGE`, `INGESTED_OTHER`, `REMAINS_*` are stored as numbers 0/1 → logical/Yes-No (categorical nominal). Sums and means of them are still fine *as derived counts and rates*.
   - `IMAGE` is stored as text "TRUE"/"FALSE" → logical.
   - `DAMAGE_LEVEL` codes N/M/M?/S/D are unordered text → an ordered factor. **`M?` means "minor or substantial, uncertain"** and needs a decision: keep it as its own level or merge it, and document that.
5. **Unknowns hidden as values:** `OPERATOR`/`AIRCRAFT` "UNKNOWN" (~33% of the subset), `WARNED` "Unknown" (59%), species "Unknown bird…" (≥ 37%). In the full file `AIRPORT_ID` "ZZZZ" (none in the 4-state subset, since unknown airports have no state). Recode the unknowns to missing for analysis, but *report* their share.
6. **Year as a type.** INCIDENT_YEAR is **numerical discrete** when used as a time axis (an interval scale: differences mean something, but there is no true zero). Say "numerical discrete (used as the time axis)". Do not call it ordinal.

## Keep / drop list
**Keep (core, used in a planned graph or filter):**
| Variable | Meaning | Course type (L3) | Values / unit | Missing % | Used in |
|---|---|---|---|---|---|
| INDEX_NR | Record ID | categorical nominal (identifier) | unique | 0 | join key only |
| INCIDENT_DATE | Date of strike | numerical continuous (date; stored as text, must be converted) | 1990-01-01 – 2025-12-31 | 0 | G5, derived |
| INCIDENT_YEAR | Year | numerical discrete | 1990–2025 | 0 | G1, G2, filter |
| INCIDENT_MONTH | Month | categorical ordinal (cyclic) | 1–12 | 0 | G3, G4, G5, G11 |
| TIME → HOUR | Local time / derived hour | numerical continuous (time of day) → HOUR numerical discrete 0–23 | "HH:MM" | 40.6 | G3 |
| TIME_OF_DAY | Light condition | categorical ordinal (cyclic) | Dawn < Day < Dusk < Night | 38.6 | G3 alt |
| AIRPORT_ID, AIRPORT | Airport code / name | categorical nominal | 466 airports | 0 | G5, G6 |
| LATITUDE, LONGITUDE | Airport position | numerical continuous | degrees | 0 | G5, G6 (position channel) |
| STATE (+ derived FLYWAY) | State → flyway | categorical nominal | TX/CA/NY/IL → Central/Pacific/Atlantic/Mississippi | 0 | G2, G4, filter |
| OPERATOR | Airline | categorical nominal | 398 values, "UNKNOWN" 32.9% | 0 (→ 32.9 after recode) | optional |
| AIRCRAFT, AC_CLASS, AC_MASS, NUM_ENGS | Aircraft type, class, mass class, # engines | nominal; nominal; **ordinal**; numerical discrete | AC_MASS 1–5 | ~33 | filter "commercial" for G11 |
| PHASE_OF_FLIGHT | Phase | categorical nominal (can be shown in flight-sequence order, but it is not a measured order) | Approach, Landing Roll, Take-off Run, Climb, … | 32.9 | G7, G8 |
| HEIGHT | Feet above ground level | numerical continuous | 0–… ft; **41.9% of known values are 0** (ground) | 45.5 | G8 |
| SPEED | Indicated airspeed | numerical continuous | knots | 66.1 | optional |
| DISTANCE | Miles from airport | numerical continuous | 0 dominates (86% of known) | 24.6 | optional |
| SPECIES, SPECIES_ID | Animal | categorical nominal | 573 species; the 3 "Unknown bird…" codes alone = 31,574 (37.2%) | 0 (≥ 37 unknown) | G9 |
| SIZE | Animal size | categorical ordinal | Small < Medium < Large | 11.1 | G10 |
| NUM_STRUCK | Animals struck | categorical ordinal (binned count) | 1 < 2-10 < 11-100 < More than 100 | 0.2 | optional |
| INDICATED_DAMAGE | Any damage | categorical nominal (binary) | 0/1 → No/Yes; 5.7% yes | 0 | G1, G7, G9, filter |
| DAMAGE_LEVEL | Damage severity | categorical ordinal | None < Minor < Uncertain(M?) < Substantial < Destroyed | 40.2 | G10 |
| STR_* / DAM_* (RAD, WINDSHLD, NOSE, ENG1–4, PROP, WING_ROT, FUSE, LG, TAIL, LGHTS, OTHER) | Part struck / damaged | categorical nominal (binary), each one | 0/1 | 0 | G11, G12 (unpivot to long) |
| ING_ENG1–4 | Ingested into engine | categorical nominal (binary) | 0/1 | 0 | G11 tooltip |
| EFFECT | Effect on flight | categorical nominal, **multi-valued** (comma list) | None, Precautionary Landing, Aborted Take-off, Engine Shutdown, Other | 49.3 | G12 |
| SKY, PRECIPITATION | Weather | nominal; nominal multi-valued | | 49.0 / 51.6 | optional |
| WARNED | Pilot warned | categorical nominal | Yes/No/Unknown (59% Unknown) | 0 (→ 59) | optional |
| COST_REPAIRS_INFL_ADJ | Repair cost, inflation adjusted | numerical continuous | USD | **98.8** | side note only |

**Drop (with a reason for the report):**
| Variable(s) | Reason |
|---|---|
| REPORTED_NAME, REPORTED_TITLE | Constant "REDACTED" |
| TRANSFER | Constant 0 |
| ENROUTE_STATE, NR_INJURIES, NR_FATALITIES | ~100% missing in the subset (31 injury rows, 1 fatality row) |
| LOCATION, BIRD_BAND_NUMBER, EFFECT_OTHER, AOS, ENG_3_POS, ENG_4_POS | > 95% missing |
| COST_REPAIRS, COST_OTHER, COST_OTHER_INFL_ADJ | ≥ 98.6% missing; keep at most the inflation-adjusted repair cost |
| REMARKS, COMMENTS, OTHER_SPECIFY | Free text (could feed an L10 text viz, but not planned) |
| REG, FLT, RUNWAY, OPID (duplicate of OPERATOR), FAAREGION (duplicate of STATE in the subset) | Identifiers/duplicates not used by any question |
| AMA, AMO, EMA, EMO, TYPE_ENG, ENG_1_POS, ENG_2_POS | Manufacturer/model codes; not used |
| SOURCE, PERSON, LUPDATE, IMAGE, REMAINS_COLLECTED, REMAINS_SENT, OUT_OF_RANGE_SPECIES, INGESTED_OTHER, NUM_SEEN | Reporting metadata; not tied to Q1–Q5 (keep SOURCE only if you discuss reporting growth) |

That gives roughly 50 kept columns (the proposal said "55 relevant"). Put a final count in the report.

## Data-quality notes for the report
- **Reporting is voluntary**, and the counts rise steeply (all-US: 2,120 in 1990 → 24,459 in 2025). The **2020 dip** (11,627 vs 17,345 in 2019) lines up with the COVID traffic drop. Without movement counts, rising strikes cannot be separated from rising reporting (Q1). Show damaging strikes and the *share* damaging alongside.
- 2026 is partial (to 2 Oct) and excluded.
- Phase, height, time and damage level are missing for 33–45% of records, mostly older records. Show "n = …" in captions and note that each graph uses only the records with a known value.
- HEIGHT is heavily zero-inflated (ground events) and right-skewed. Use a box plot on a pseudo-log scale, or split ground vs airborne.
- EFFECT and PRECIPITATION are multi-valued. Split them before counting.
- Normalization (L7): raw counts per airport mostly reflect traffic. Say so, or normalize if movement data is added.
