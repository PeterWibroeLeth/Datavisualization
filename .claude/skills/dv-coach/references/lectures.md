# Course concepts, lecture by lecture (DV, Fall 2026, Parisa Niloofar)

Slides are in `lectures/`. The slides follow Alex Lex, *Visualization for Data Science*. The textbook is Tamara Munzner, *Visualization Analysis and Design* (CRC Press, 2014).

Use this file for three things:
1. Justifying design choices in the report. Name the lecture so the grader sees the course theory.
2. Explaining a concept to a group member.
3. Exam preparation.

| # | Week / date | File | Topic |
|---|---|---|---|
| 1 | w36, 4 Sep | `DV-w36-lec01-Introduction` | Introduction, course info |
| 2 | w37, 11 Sep | `DV-w37-lec02-PerceptionCognitionColor1/2` | Perception, color, change blindness, Gestalt |
| 3 | w38, 18 Sep | `DV-w38-lec03-DataTypes` | Data and variable types |
| 4 | w39, 25 Sep | `DV-w39-lec04-VisualizationAlphabet` | Marks and channels |
| 5 | w40, 2 Oct | `DV-w40-lec05-Graphs&RShiny` | ggplot2 graph taxonomy, gganimate, plotly, Shiny |
| 6 | w41, 9 Oct | `DV-w41-lec06-TimeSeriesAnalysis` | Time series components, ARIMA, forecasting |
| 7 | w43, 23 Oct | `DV-w43-lec07-DisignGuidelines` | Design guidelines 1: scales, normalization, distributions |
| 8a | w45, 6 Nov | `DV-w45-lec08-DisignGuidelines2` | Design guidelines 2: pie charts, chart junk, 3D, small multiples |
| 8b | w45, 6 Nov | `DV-w45-lec08-Interaction` | Interaction |
| 9 | w46, 13 Nov | `DV-w46-lec09-Views&VisTabularData` | Linked views, partitioning, tabular techniques |
| 10 | w47, 20 Nov | `DV-w47-lec10-MapsNetworks&Text` | Maps, networks, text |
| 11 | w48, 27 Nov | (not in repo yet) | Storytelling, tasks and design evaluation |
| 12 | w49, 4 Dec | — | Project presentation and feedback |

Lecture 11 (storytelling, tasks, design evaluation) is not in `lectures/` yet. Until it is, use Munzner's what–why–how framing and its nested model (domain → abstraction → idiom → algorithm). Say that this goes beyond the slides.

---

## L1 Introduction
- **Definition:** visualization is the process that transforms (abstract) data into *interactive graphical representations* for *exploration, confirmation or presentation*.
- "The purpose of computing is insight, not numbers" (Hamming). "The purpose of visualization is insight, not pictures" (Card, Mackinlay, Shneiderman).
- **Why visualize:** to communicate (inform humans) and to explore when questions are not well defined. Purpose runs on a spectrum, from exploration (StratomeX, cancer subtypes) to a biased story (US job losses before and after Obama).
- **When not to visualize:** a well-defined question on a well-defined dataset, or no human needed (high-frequency trading, a "bottle broken?" check, automatic data products).
- **Ability matrix:** computers do storage, calculation and search. Humans do pattern discovery, context and action. *Insight comes from the human.*
- **Why computers:** scale, interaction (drill down), integration with algorithms, efficiency (reuse), quality, storytelling over time.
- **Why not just statistics:** Anscombe's quartet and the Datasaurus (Matejka & Fitzmaurice, CHI 2017). Both have the same summary statistics but very different shapes.
- **Human limits:** "not everything that can be drawn can be read". Change blindness: the "Door" study (Simons & Levin, 1998).
- **History:** cave paintings, Galileo, Muybridge (1878), Playfair's pie chart (1801) and trade-balance time series (1786), John Snow's cholera map (1854), Minard's Napoleon map (1869), Sutherland's Sketchpad and Engelbart.
- **Course info:** groups of 3–4, pick a dataset, build a dashboard. The listed software is R + RStudio; **update:** data handling may now also be done in Excel. The project (report, dashboard, short video) is 65% of the grade and the written exam (about six open questions) is 35%.

## L2a Perception and color
- Perception (fast, unconscious) vs cognition (reasoning). Vision is built top-down from prior expectations (pareidolia, emergence images). The eye moves in fixations (200–600 ms) and saccades.
- **Relative judgments are strong, absolute judgments are weak.** Compare against a common baseline.
- Color is not the same as wavelength. HSV = hue, saturation, value. Additive color (light) vs subtractive color (paint and ink).
- **Colormaps:** categorical vs ordered, sequential vs diverging, segmented (binned) vs continuous, univariate vs bivariate. Match the colormap to the attribute type (expressiveness).
- Categorical colors: about 6, never more than about 10. Quantitative: use value (lightness), **not hue, and no rainbow colormaps**. Binned colormaps are often more accurate; continuous ones are faster to read.
- **Color blindness:** about 8–10% of men and 1% of women, mostly red-green. Use viridis, ColorBrewer or Okabe-Ito, and encode redundantly.
- Brightness is relative: simultaneous contrast, the Cornsweet illusion, "the dress".
- **Preattentive popout:** about 200–250 ms, independent of the number of distractors. It works for single features, **not for conjunctions**. Hue pops out more than shape. Use popout to highlight, and use it sparingly.

## L2b Change blindness, attention, Gestalt
- **Change blindness:** we keep little detail between views, and interruptions make it worse. **Relevance:** animations and filter changes can hide changes. Keep axes fixed, use smooth transitions and mark what changed.
- **Inattentional blindness:** the gorilla experiment. We see what we attend to.
- **Gestalt principles:** proximity, similarity, connectedness (beats proximity and similarity), enclosure/common region (strongest), continuity, symmetry, figure/ground. Use them for highlight-by-dimming and for linking items across views.

## L3 Data
- **Dataset types:** tables, networks/trees, fields (grids), geometry. Unstructured text and images must be given structure first.
- **Data elements:** items (rows, observations, records), attributes (variables, features), links, positions, grids. The slides stress that these are *different from data types in programming*.
- **Semantics:** "Basil, 7, S, Pear" means nothing without metadata. A codebook supplies that.
- **Variable types (the course taxonomy; the report's variable table must use exactly these):**
  - **Numerical, continuous** (sleep hours, race times, IQ score)
  - **Numerical, discrete** (number of countries visited, counts)
  - **Categorical, nominal** ("regular categorical", labels: gender, college major, product name, *telephone area code*)
  - **Categorical, ordinal** (bedtime bins, Likert scale "dread 1–5", Amazon star rating)
  - A number is not automatically numerical. Ask whether arithmetic on it means anything (area codes, IDs, airport codes).
- Relationships between variables: spot data errors visually (a GPA above 4.0).
- **Explanatory vs response variable.** **Observational studies show association, not causation.** Only randomized experiments show causation. This matters for the Story/Results section.
- **Data model vs conceptual model:** the same float can be treated as continuous, as ordinal (hot/warm/cold) or as nominal (burned / not burned). Derived attributes and hierarchies are covered here too.

## L4 Visualization alphabet: marks and channels
- **Marks** represent items (point = 0D, line = 1D, area = 2D; 3D volume is rare) or links (connection, containment, which can be nested).
- **Channels** (Bertin's visual variables, *Semiology of Graphics*, 1967) change a mark's appearance based on an attribute.
- **Magnitude channels** (how much? which rank?): position, length, angle, area, saturation, lightness. Use them for **ordinal and quantitative** data.
- **Identity channels** (what? where?): shape, color hue, spatial region, motion. Use them for **categorical** data.
- **Effectiveness ranking:** position on a common scale > position on unaligned scales > length > tilt/angle > area > depth > lightness/saturation > curvature > volume.
- **Expressiveness:** use a channel whose properties match the attribute type. **Use a channel proportional to the data.** Bars must start at zero, otherwise length lies.
- **Channel properties:** selective, associative, quantitative, order, length (how many distinguishable values).
  - Position: the strongest channel, good for every type. Problems are clutter and that it is not free for spatial data.
  - Length (1D): good. 2D size is OK. 3D size is bad.
  - Color hue: good for categories, limited to 7–10, **not quantitative**. Use it to highlight or brush.
  - Shape: many classes, but no grouping or ordering. Chernoff faces fail.
- **Redundant encoding:** encode the same attribute twice (position plus color) for robustness and accessibility.
- **Stevens' power law:** perceived = intensity^n. Length is close to linear. Area is underestimated (doubling the diameter quadruples the area). Brightness is compressed. Size bubbles by **area (sqrt scale), not diameter**.
- Other factors in accuracy: alignment, distractors, distance, common scale (Cleveland & McGill; Heer & Bostock).
- **Example (NYT corporate taxes):** marks = points (companies). Size = market cap. x-position = tax rate. Color = the tax rate again (redundant). Faceting uses position as an identity channel.

## L5 Graphs and R Shiny
- **ggplot2 is a grammar of graphics:** data + `aes` mappings + geoms + scales + facets + labels + theme. Explore iteratively (CPS85 wages example).
- **Graph taxonomy:**
  - One categorical variable: bar, pie, treemap.
  - One quantitative variable: histogram (bin choice matters), dot plot, kernel density.
  - Categorical × categorical: stacked or dodged bar, mosaic.
  - Quantitative × quantitative: scatter, line, time series.
  - Categorical × quantitative: grouped density, box plot, violin, ridgeline, mean ± SE, jitter + box.
  - Multivariate: color/shape grouping, faceting, maps, time-dependent graphs.
- **Whipsawing:** several series drawn as one zig-zag line. Fix by mapping `group` or `color`.
- **Overplotting:** fix with alpha, jitter, aggregation (`geom_bin2d`, `geom_hex`, density contours, box plots over `cut_width`).
- **gganimate:** build the static plot, then add a transition (`transition_states` for categories, `transition_time` / `transition_reveal` for time) and tune `transition_length`/`state_length`. Use `{frame_time}` or `{closest_state}` in the title.
- **plotly / `ggplotly()`:** tooltips and zoom. **Shiny:** `ui` + `server` + `shinyApp()`. **Publishing:** Posit Connect Cloud or shinyapps.io.

## L6 Time series analysis
- A time series is observations x_t made sequentially in time. The course covers discrete time. "Time" can be any ordered variable with a direction (machine order, depth).
- **Components:** trend T_t, seasonal effect S_t, irregular (residual) ε_t. Decomposition is plotted as panels: observed, seasonal, trend, residual. Examples: US population (trend), J&J earnings (trend plus seasonality), global temperature, airline passengers (trend, 12-month seasonality, growing variance = heteroskedasticity).
- **Goals:** model the data and forecast. Observations are not independent or identically distributed, and variance may change.
- **Stationarity:** mean, variability and pattern stay about the same. Remove trend and seasonality (for example by differencing) to get there.
- **Models:** AR(p) (past values), MA(q) (past shocks), ARMA, seasonal ARMA, **ARIMA(p,d,q)** (d = differencing).
- **ACF/PACF:** the PACF cuts off after lag p for AR(p). The ACF cuts off after lag q for MA(q). Both tail off for ARMA. `forecast::auto.arima()`.
- **Steps:** visualize → make stationary → identify p,q → fit → evaluate (AIC/BIC, residuals should look like white noise) → forecast with **prediction intervals**. Intervals widen with the horizon. **Holt-Winters** exponential smoothing is an alternative.
- **Project relevance:** strikes per month form a time series with a clear trend and a yearly (migration) seasonality. A decomposition (`stl()` / `decompose()`) can show these, and a forecast with prediction intervals is an optional extra graph.

## L7 Design guidelines 1: scales, normalization, distributions
- **Rules:** (1) use the best channel for the most important aspect; (2) show all the data and only the data; (3) "use a baseline that shows the data, not the zero-point" (Tufte). Ask what a meaningful baseline is. Bars still need zero, because length encodes the value.
- **Tufte's integrity principles:** show data variation, not design variation. Use clear, detailed labeling and appropriate scales. The size of the graphic effect must be proportional to the numbers.
- **Lie factor** = size of effect shown in the graphic / size of effect in the data. It should be about 1. Example: 5.6 / 1.13 = 4.96.
- Scale distortions: truncated axes, uneven y-steps, irregularly spaced time on an even axis. *Time progresses linearly and cannot be rearranged.*
- **Framing:** a chart can lie the way words can. Example: global warming shown with a cherry-picked window.
- **Log scales** suit data that warrants them (exponential growth), but they are an expert tool. Label them clearly.
- **Normalization (comparing apples to apples):** adjust for population size (cases per million) and for prices. **Project relevance:** raw strike counts per state or airport mostly reflect traffic. Normalize per 10,000 movements when possible, or say clearly that the values are raw counts.
- **Distributions:** a bar showing a mean hides the distribution ("within-the-bar bias"). Prefer box, violin or jitter plots. Be careful with aggregated charts and with regression lines drawn by eye.

## L8a Design guidelines 2
- **Pie charts** only show part-of-whole. Improve them: label wedges directly, drop the legend, use fewer slices (group the rest as "other"), keep contrast. Never use them for multi-answer questions or for change over time. **Alternatives:** show the number directly, a simple bar, a 100% stacked horizontal bar, a slope graph.
- **Clean vs embellished:** maximize the data-ink ratio and avoid chart junk. Bateman et al. (2010): embellished "Holmes" charts were *as accurate* and *more memorable*. Chart junk has pros (persuasion, memorability, engagement) and cons (bias, trust, interpretability, space, effort). **It depends.** Alignment matters.
- **No unjustified 3D:** depth perception is poor (Stevens exponent ≈ 0.67). 3D adds occlusion, perspective distortion, shading confounds and tilted text.
- **More data than fits in one chart:** animation, or multiple views. **"Eyes beat memory"**, so prefer **small multiples** over animation when comparing states. Simplify.
- **Critique template (use it for the AI graph and in the exam):** What questions does it answer? What data, exactly? How is each data type encoded? Is the encoding appropriate? What were the designer's goals? Can you read it precisely, and would it work without labels? What do you like or dislike? Then propose two redesigns.
- Example fix: a quantity encoded by circle *diameter* should be encoded by *area*. Then ask whether circles are the right encoding at all.

## L8b Interaction
- **Spectrum:** static content, then animated content (auto-play, the user is not in control), then interactive content (changes come from user actions).
- **Why interact:** too much data, or too many ways to show it. Interaction amplifies cognition (we understand better when we can touch and see cause and effect). **Direct manipulation** gives continuous feedback and is easier than queries or sliders.
- **Types:**
  - Single view: change over time / animated transitions, navigation (pan, zoom, rotate, scrollytelling), semantic zooming, focus+context (elision, magic lenses, distortion, hyperbolic geometry, smart aggregation), filtering and dynamic querying.
  - Multiple views: selection, linking and brushing, adapting representations.
- **Animated transitions** help users track changes (stacked-to-grouped bars). **Caveat:** changes are hard to track, so show all states in multiple views ("eyes over memory").
- **Shneiderman's Visual Information-Seeking Mantra (1996): "Overview first, zoom and filter, then details on demand."** Use it to structure and justify the dashboard.

## L9 Views and tabular data
- **Linked views:** several views visible at once, where actions in one affect the others. Design options: highlighting (link or not), navigation (shared or not), encoding (same or multiform), dataset (shared, subset or none).
- **Partitioning:** split the data into groups by (usually categorical) attributes. Decide the order of splits and how many views. Trellis plots (barley). Superimposition vs juxtaposition. HiVE (London property).
- **Avoid dual axes** (spurious correlations).
- **Scale of tables:** about 50 dimensions or about 1,000 records is fine for "just vis". Beyond 1,000 dimensions or about 10,000 records, add analytical methods (aggregation, filtering). **Project relevance:** about 85k records means aggregate before plotting.
- **Task → technique (visual vocabulary):**
  - Magnitude: bar variants, isotype.
  - Part of whole: stacked bar (absolute vs proportional, Titanic example), pie/donut.
  - Distribution: histogram (bins ≈ √n or log2(n)+1; with unequal bins show density as area), density plot.
  - Deviation: compare to a reference point (symmetry).
  - Change over time: line chart (simple, familiar, accurate), stacked area (overall trend), sparklines, horizon graphs, clipped graphs, **heatmap and calendar heatmap**.
  - Ranking: sorted bars, bump charts.
  - Correlation: scatter (with regression line), parallel coordinates, star plots.
- **Critique questions (NYT yield curve):** data shown, marks and channels, value and problems of 3D, role of interactivity, how the story is told, effectiveness, likes and dislikes.

## L10 Maps, networks, text
- **Maps:** use them when spatial relationships are paramount. Map tasks: find a location, find a route, read an attribute at a location, compare locations. **Ask "do we really need a map?"** Maps make complex comparisons hard.
- **Magnitude of effect vs perceived effect:** large, empty areas dominate choropleths (Kerry vs Bush 2004). Scale symbols to population or density instead.
- Direct mapping (one point per item, like a mashup of addresses) raises **ethics** questions (the gun-owner addresses map). Ask whether making public data accessible is a problem.
- Small-scale and non-geographic "maps" are possible too.
- **Networks:** nodes and links with attributes. Task taxonomy: paths, most connections, strongest ties. **Three representations:** node-link, matrix, implicit (trees as icicle, treemap, sunburst). Tools: Gephi, NetworkX, D3 gallery.
- **Text:** bag-of-words counts, the text-unit hierarchy, Wordle/word clouds (frequency becomes size), word trees. UpSet-style set intersections (Simpsons practice).
- **Project relevance:** the airport bubble map needs symbol area ∝ strikes (sqrt scale) and should not be a choropleth of raw state totals. Justify why location is paramount, for example migration flyways.

---

## Exam preparation (written, on premises, about 6–10 open questions, 90 min)
Likely question styles, based on the in-lecture practice questions:
- Classify variables (continuous / discrete / nominal / ordinal) and justify the choice, including tricky cases like area codes, IDs, years and Likert scales.
- Name the marks and channels in a given chart, and rate expressiveness and effectiveness.
- Choose a chart for a task (magnitude, part of whole, distribution, deviation, time, ranking, correlation) and justify it.
- Critique a chart with the L8a template: lie factor, truncated baseline, rainbow map, pie misuse, 3D, dual axes, area vs diameter, overplotting, whipsawing. Then redesign it.
- Explain popout and its limits, change blindness and why it matters for animation, or one Gestalt principle in a dashboard.
- Normalization, the Shneiderman mantra, linked views, focus+context, when to use a map.
- Time series components, stationarity, AR vs MA, how to read ACF/PACF, what a prediction interval shows.
- Association vs causation, and Anscombe/Datasaurus.

Drill one question at a time. Let the student answer in their own words, then mark it for completeness and use of course vocabulary.
