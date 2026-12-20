# Wildlife Strikes on US Civil Aircraft

Interactive R Shiny dashboard on bird and wildlife strikes reported to the FAA,
made for **Data Visualization (DV_E26), SDU, Fall 2026**, Group 9:
Christian Bendt Bendix, Peter Wibroe Leth and Kasper Mandal Stehning.

## Live dashboard

| | |
|---|---|
| **Website** | **https://vps-7881.onecom-cloud.one** |
| **Server IP** | `85.190.112.31` (opening `http://85.190.112.31` redirects to the HTTPS address) |

The dashboard runs on our own VPS with HTTPS (Let's Encrypt certificate). Every push to
`main` that changes the dashboard or the deploy files updates the site automatically.

## What the dashboard shows

84,789 strikes from 1990 to 2025 in four states, one per North American migratory flyway:
Texas (Central), California (Pacific), New York (Atlantic) and Illinois (Mississippi).
Global filters (flyway, year range, damaging strikes only) update every graph at once.

| Page | Graphs |
|---|---|
| Overview | G0 strikes per month, G1 reports vs damage over time, G2 strikes per year by flyway |
| When | G3 month × hour heatmap, G4 strikes per month, one panel per flyway |
| Where | G5 animated airport map (month by month), G6 strikes per airport |
| Wildlife | G7a/G7b phase of flight, G8 strike height, G9 species frequency vs damage, G10 animal size vs damage |
| Consequences | G11 where birds hit a commercial jet (custom D3 graphic), G12 effect on the flight |
| About | Data source, clean-up, documentation of the AI-generated graph (G9), user manual |

## How it was made

```
FAA raw export (data.xlsx, 357k rows)
   │  data-prep/clean_data.py   filter, fix variable types, derive columns
   ▼
dashboard/data/clean.csv (84,789 rows, 67 columns)
   │  dashboard/app.R           R Shiny + bslib, echarts4r, leaflet, r2d3 (D3)
   ▼
Docker image (rocker/shiny) ── Caddy (HTTPS) ── VPS ── https://vps-7881.onecom-cloud.one
   ▲
   └─ GitHub Actions deploys on every push to main
```

### 1. Data preparation (`data-prep/`)
The raw FAA Wildlife Strike Database export (357,341 rows × 102 columns) is cleaned by
`data-prep/clean_data.py` (Python standard library only):

- keeps TX, CA, NY and IL, years 1990–2025 (2026 is a partial year);
- keeps 67 relevant columns and drops constant, mostly-empty, free-text and ID columns;
- corrects the variable types (dates as ISO dates, 0/1 flags as TRUE/FALSE, aircraft mass
  and number struck as ordinal classes, damage codes as an ordered scale);
- turns hidden unknowns ("UNKNOWN", "Unknown") into missing values;
- derives `HOUR`, `FLYWAY` and `SPECIES_KNOWN`;
- fixes two airports with wrong coordinates and checks every airport against its state.

Row counts and missing values per column are in `data-prep/clean_summary.txt`.
The raw file (158 MB) is not in the repository; only the cleaned CSV is.

### 2. Dashboard (`dashboard/`)
- `app.R`: the whole Shiny app. One shared reactive dataset drives all graphs (linked views),
  tooltips give details on demand.
- Packages: `shiny`, `bslib`, `bsicons`, `dplyr`, `tidyr`, `readr`, `echarts4r`, `leaflet`,
  `htmltools`, `r2d3`.
- `www/aircraft.js`: the custom D3 aircraft graphic (G11); `www/styles.css`: the styling.
- `g9/`: the prompts used for the AI-generated graph. The full log is in
  `project-delivery/g9-ai-graph/`.

Run it locally in R:

```r
install.packages(c("shiny", "bslib", "bsicons", "dplyr", "tidyr", "readr",
                   "echarts4r", "leaflet", "htmltools", "r2d3"))
shiny::runApp("dashboard")
```

### 3. Hosting (`deploy/`)
- `Dockerfile`: builds the app on `rocker/shiny` with Shiny Server.
- `docker-compose.yml`: runs the dashboard container behind **Caddy**, which gets and renews
  the Let's Encrypt certificate, serves HTTPS and redirects HTTP (and the bare IP) to it.
- `deploy.sh`: pulls the latest `main`, rebuilds the containers and checks that
  `https://<domain>/` answers 200.
- `.github/workflows/deploy.yml`: on every push to `main`, GitHub Actions connects to the
  VPS over SSH with a deploy key that may only run `deploy.sh`, with a pinned host key.

Full setup steps for a new server are in [`deploy/README.md`](deploy/README.md).
Run the same container on your own PC with Docker:

```bash
docker build -f deploy/Dockerfile -t wildlife-dashboard . && docker run -p 3838:3838 wildlife-dashboard
```

Then open http://localhost:3838.

## Repository layout

| Folder | Contents |
|---|---|
| `dashboard/` | The Shiny app and the cleaned data |
| `data-prep/` | Cleaning script and its summary |
| `deploy/` | Docker, Caddy and deploy script for the VPS |
| `project-delivery/` | Report, delivery guidelines and the AI-graph documentation |
| `resources/` | The approved project proposal |
| `lectures/`, `exercises/` | Course slides and lab exercises |

## Data source
FAA Wildlife Strike Database, Federal Aviation Administration (https://wildlife.faa.gov).

## License
MIT, see [LICENSE](LICENSE).
