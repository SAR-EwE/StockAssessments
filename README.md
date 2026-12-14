# StockAssessments

This repo converts age-structured stock assessment outputs for South
Atlantic reef fish into inputs for the SAR Ecopath with Ecosim (EwE) model.

It reads Beaufort Assessment Model (BAM) output files (`.rdat`) and Stock
Synthesis output (`Report.sso`), groups assessment ages into EwE stanzas,
and writes:

- biomass, F, M and Z by stanza and year;
- landings and dead discards by fleet and stanza (currently one EwE fleet per
  species; configurable);
- base-year Ecopath inputs (biomass, F, M, Z, catch, biomass accumulation);
- relative abundance indices with CVs and selectivity summaries;
- multi-stanza parameters (vbK, Wmat/Winf, proportion mature, stanza start
  lengths);
- an alternative, Lorenzen-based M by stanza.

Species currently processed: black sea bass, gag, greater amberjack, gray
triggerfish, golden tilefish, red grouper, red porgy, red snapper, snowy
grouper, vermilion snapper and Spanish mackerel (BAM), and mutton snapper (Stock Synthesis,
cut from the Southeast US stock to the South Atlantic; see
[Stock Synthesis assessments](#stock-synthesis-assessments)). King mackerel is
included **provisionally**, rebuilt from a short Stock Synthesis report (see
[Provisional king mackerel](#provisional-king-mackerel)); its rows say so in
`output/species.csv`. Blueline tilefish and scamp rdats are in the repo but
switched off.

---

## Where to start

**You don't need to edit anything to get the EwE inputs.** The files in
`config/` are already filled in for the current assessments, and the
pipeline checks them against the rdats every time it runs. The results
from the current setup are already in `output/`.

What to do depends on what you need:

| I want to... | Do this |
|---|---|
| Use the current EwE inputs | Open the files in `output/`; nothing needs to run (see [Outputs](#outputs)) |
| Regenerate the outputs (e.g. after pulling changes) | [Run the pipeline](#run-the-pipeline) |
| Change a modelling choice (base year, stanza ages, which species, ...) | Edit the file listed in [Changing a modelling choice](#changing-a-modelling-choice), then run the pipeline |
| Add a new or updated assessment | Follow [Updating to a new assessment](#updating-to-a-new-assessment) |

Before using the outputs in a model for the first time, read through
`config/settings.yml` and the `ewe_stanza_ages` column of
`config/species.csv` to confirm the base year, model area and stanza
breaks are what you intend. Those are modelling choices. The other config
columns describe the rdat files, and the pipeline checks them for you.

### Set up (once)

1. **Install R (4.4 or later) and RStudio**, then the packages:

   ```r
   install.packages(c("yaml", "openxlsx", "testthat"))
   # Stock Synthesis output needs a current r4ss (CRAN's 1.44 can't read SS 3.30.21+ reports):
   install.packages("r4ss", repos = c("https://r4ss.r-universe.dev", "https://cloud.r-project.org"))
   ```

   To use the exact package versions the outputs were made with, run
   `renv::restore()` in the project instead. `renv.lock` records them.

2. **Clone the repo**, and open `StockAssessments.Rproj` in RStudio. That
   sets the working directory to the repo root, which every script expects.

### Run the pipeline

In RStudio, open `process_stock_assessments.R` and click **Source**. From a terminal in
the repo root, run:

```bash
Rscript process_stock_assessments.R
```

It prints `Processing <species>` for each species and ends with
`Wrote 15 tables and 13 workbooks to output/`. Then check what it printed:

- **`[warning] ... no selectivity set for index ...`** is expected (the GAJ
  video index has none) and harmless.
- **`Config validation failed`** means the config and an rdat disagree. The
  messages above it name the species, file and column to fix.
- **`reconciliation differences > 0.01%`** means a species' totals didn't add
  back up to the assessment. Investigate before using its outputs.

To confirm everything still works after a change, run the tests (about a
minute):

```bash
Rscript -e 'testthat::test_dir("tests/testthat")'
```

### Changing a modelling choice

Edit the file, save it, and run the pipeline again. Open the CSVs in Excel
or a text editor. Keep the column names unchanged, and save as CSV.

| To change... | Edit | Column / setting |
|---|---|---|
| Ecopath base year | `config/settings.yml` | `base_year` |
| Model area (for t/km²) | `config/settings.yml` | `model_area_km2` |
| Weighted or unweighted index CVs | `config/settings.yml` | `index_cv` |
| Which species are processed | `config/species.csv` | `include` (`TRUE`/`FALSE`) |
| EwE stanza breaks | `config/species.csv` | `ewe_stanza_ages`, e.g. `"0,1,4"` |
| Target M for the Lorenzen alternative M | `config/species.csv` | `altM_target` |
| Which EwE fleet a BAM fleet's catch goes to | `config/fleets.csv` | `ewe_fleet` |
| The selectivity summarized for an index | `config/indices.csv` | `selectivity` |
| The South Atlantic share of a wider stock (e.g. mutton snapper) | `config/region_shares.csv` | `share` |
| Gross efficiency (GE) rules for the consumption estimates | `config/settings.yml` | `consumption:` |
| A species' lifestyle class for GE (pelagic, benthopelagic, demersal) | `config/consumption.csv` | `lifestyle` |
| The EwE group (pool code) of each species stanza | `config/ewe_groups.csv` | `group_name` |
| The stanza an index is fitted to in Ecosim | `config/indices.csv` | `ewe_stanza` (blank = the stanza with most of the index's vulnerable biomass) |
| Years, missing value and groups file of the Ecosim time series | `config/settings.yml` | `ecosim_timeseries:` |
| The EwE fleet a species' relative F drives (pool code in `ecosim_relative_F.csv`) | `config/species.csv` | `ewe_effort_fleet` |

The other config columns (file names, maturity column, gutted weight,
length-weight units, fleet codes) describe the rdat files. Change them only
when the rdat changes. If one is wrong, the pipeline stops and says which.

#### Stanza breaks (`ewe_stanza_ages`)

Each species' row in `config/species.csv` lists the age (years) at which
each EwE stanza starts, separated by commas and in quotes:

| Value | Stanzas |
|---|---|
| `"0,1,4"` | age 0; ages 1-3; ages 4 and older (gag is currently `"0,1,5"`) |
| `"0,2,6"` | ages 0-1; ages 2-5; ages 6 and older |
| `0` | one stanza for all ages |

- The list must start at 0, increase, and not exceed the assessment's oldest
  age. The pipeline stops with an error otherwise.
- Every assessment age goes to the last stanza that starts at or before it.
- Most assessments start at age 1, so their age-0 stanza has no assessment
  ages. The biomass, F, M, Z and catch tables start at the age-1 stanza
  (columns `age1`, `age4`, ...). The stanza-length and alternative-M tables
  still include the age-0 stanza.
- Changing the breaks changes how ages are grouped, not the totals. Total
  biomass and catch for the species stay the same.
- The regression tests compare a species with the original OneDrive outputs
  only while its stanza breaks are unchanged. For a species you change,
  those comparisons are skipped; all other tests still apply.

#### Fleet assignments (`ewe_fleet`)

Each BAM fleet has one row in `config/fleets.csv`, and its `ewe_fleet`
column names the EwE fleet its landings and discards go to. Currently
every BAM fleet goes to a fleet named after its species (`GAG`, `RSN`, ...).
To use different EwE fleets, change those names. For example, to split gag
into commercial and recreational fleets:

| bam_fleet | sector | ewe_fleet |
|---|---|---|
| cH, cD | commercial | `GAG_comm` |
| HB, GR | recreational | `GAG_rec` |

The `sector` column can help with grouping. Any name works, and several
species can share an EwE fleet (e.g. `comm_handline`).

- **`output/catch_by_ewe_fleet.csv`** holds catch summed by EwE fleet,
  stanza, year and catch type. `catch_by_fleet.csv` keeps the BAM-fleet
  detail, with each fleet's EwE fleet alongside.
- **Not affected:** species totals (landings, discards, F, Ecopath inputs)
  don't depend on fleet assignment.
- **Updating an assessment:** your EwE fleet assignments are kept for fleet
  codes that are still in the new rdat. New fleet codes start out assigned to
  the species' own fleet, so check them.

## What `process_stock_assessments.R` does

1. **Loads the config** from `config/` and **checks it against every rdat**
   with `validate_config()`. It stops with a list of problems if any fleet,
   index, column or unit doesn't match.
2. **Processes each species with `include = TRUE`** (`process_species()`):
   reads the rdat, assigns ages to stanzas, and calculates everything listed
   above.
3. **Checks that the results add back up** to the assessment's own totals:
   landings, discards and biomass for every year. It warns if any differ by
   more than 0.01%.
4. **Writes** the combined CSV tables and one Excel workbook per species to
   `output/`.

A full run takes about a minute.

---

## Updating to a new assessment

When a new BAM assessment, update or FES revision comes out for a species:

1. **Add the rdat.** Copy it into `data/bam_rdats/`. Use the file naming
   convention `<ID>_SEDAR<number>[_suffix].rdat`, e.g. `RSN_SEDAR99.rdat`.
   Delete the superseded file; git history keeps it.

2. **Draft the config rows** from the new file. In R, from the repo root:

   ```r
   for (f in list.files("R", full.names = TRUE)) source(f)
   sugg <- suggest_config("data/bam_rdats/RSN_SEDAR99.rdat", species_id = "RSN")
   sugg   # review the species, fleets and indices tables
   ```

   `suggest_config()` reads everything it can from the rdat: fleet codes and
   catch types, SEDAR number, indices and matching selectivities, maturity
   column, gutted vs. whole weight, and length-weight units. For an existing
   species it carries over the stanza ages, include flag, alternative-M
   target, and fleet and index descriptions. It prints a message about
   anything it couldn't fill in.

3. **Write the rows** into `config/`. This replaces only that species' rows:

   ```r
   write_suggested_config(sugg)
   ```

   Then open the three CSVs and check that species' rows. In particular:

   - **`ewe_stanza_ages`:** confirm the stanza breaks still suit the EwE
     model.
   - **`gutted_to_whole`:** if landings are in gutted weight, choose `by_age`
     or `mean_ratio_gt1`.
   - **New fleets:** add `description` text, and check `sector`, which is
     guessed from the code (codes starting with `c` or `COM` are
     commercial).
   - **Indices with a blank `selectivity`:** fill these in from the
     assessment report, or leave blank to report no selectivity summary.

4. **Validate:**

   ```r
   validate_config(load_config())   # zero rows = everything matches
   ```

   Fix any errors it lists. Warnings about indices without a selectivity are
   allowed.

5. **Run the pipeline and the tests.** The regression tests compare a
   species with `tests/baseline/` only while it uses the rdat the baseline
   was made from. An updated species is skipped automatically. The other
   checks (reconciliation, F = (L+D)/B, and so on) still run for it.

6. **Update `data/bam_rdats/README.md`** (the file table and citation), then
   commit the new rdat, the `config/` changes and the regenerated `output/`
   together.

### Adding a new species

Follow the same steps with a new `species_id`. `suggest_config()` sets
`include = FALSE` and leaves `ewe_stanza_ages` blank. Fill those in and set
`include` to `TRUE`.

### Stock Synthesis assessments

Species with `model = SS3` in `config/species.csv` are read from a
Stock Synthesis `Report.sso` with `r4ss` (`R/read_ss3.R`), following the
approach of the WFS-FEM SS2EwE code. They produce the same outputs as the
BAM species. To add one:

1. **Put the model run** in `data/SS_output/<ID>_SEDAR<number>/`, keeping
   `Report.sso` (plus the data, control, starter, forecast and `.par` files
   for reference). `covar.sso` is large and not kept in git.
2. **Add the rows by hand** (`suggest_config()` is BAM-only):
   - `species.csv`: `file` = the path to `Report.sso` under `data/`,
     `model = SS3`, and `lw_length_unit = cm`, `lw_weight_unit = kg`. Leave
     `maturity_col` blank.
   - `fleets.csv`: one row per Stock Synthesis fishing fleet, using its
     fleet name as `bam_fleet`. Use `catch_type = both` if the model has dead
     discards for that fleet.
   - `indices.csv`: one row per fleet with CPUE observations. Set
     `selectivity` to the fleet whose age selectivity should be summarized,
     usually the same fleet.
3. **If the stock extends beyond the South Atlantic,** add rows to
   `config/region_shares.csv` (below): one `biomass` row and one row per
   fishing fleet.
4. **Run `validate_config(load_config())`.** It checks the rows against the
   `Report.sso`: fleets, catch types, indices, selectivity fleets, stanza
   ages and region shares.

How the outputs are built:
- **Biomass:** mid-year biomass at age (`batage`).
- **Catch:** retained and dead-discard catch at age by fleet, from `catage`
  and `discard_at_age` × each fleet's body weight at age, scaled to the
  model's own yearly totals (`retain(B)`, `dead(B)`).
- **M:** `Natural_Mortality` by year.
- **Indices:** `cpue` (CV = the input log-scale SE).
- **Life history:** growth, weight and maturity from `endgrowth`.

Ages the model never fills are dropped. Mutton snapper recruits settle at
age 1, so its stanzas start at age 1, as for BAM assessments that start at
age 1.

### Provisional king mackerel

The SEDAR 38 update file (`data/bam_rdats/KMACK_SEDAR38_update.rep`) is only
the short report that Stock Synthesis 3.24 writes beside `Report.sso`. It has
spawning biomass, recruitment, F by fleet and selectivity, but no at-age
tables.

King mackerel therefore uses `model = SS3_REP` (`R/read_ss3_rep.R`). Numbers
at age are rebuilt from the report plus the life history in
`config/provisional/KMACK_SEDAR38_update.yml`, taken from the assessment
report, and then summarized like any other species. In `output/species.csv`
its `status` is "provisional"; the validator also flags it.

How good the rebuild is (`docs/kmack_sedar38_update.html` has the details):
- **SSB:** rebuilt SSB is 0.91–0.93 of the reported value in every year, so
  biomass and catch are probably about 8% low.
- **Landings by fleet:** these match reported landings before 1990 but
  scatter after the size limits begin.
- **Assumptions:** the growth reference age (21 cm at age 1), mid-year
  spawning and the size limits are assumptions, marked ASSUMED in the
  parameter file.
- **Age 0:** with growth of 21 cm at age 1, age-0 fish are very small. The
  age-0 stanza's biomass is therefore tiny (about 130 mt), and its Lorenzen
  M is very high.
- **No indices:** the short report has no index observations.

Replace this as soon as the full model output is available: put the run in
`data/SS_output/` and switch the species to `model = SS3`.

---

## Repository layout

```
process_stock_assessments.R  runs the whole pipeline
config/                      species, fleet, index and region-share tables, plus global settings
data/bam_rdats/              BAM .rdat output files (see data/bam_rdats/README.md)
data/SS_output/              Stock Synthesis runs (Report.sso and input files)
data/glf_atl_landings/       regional landings (NOAA FOSS) used for region shares
docs/                        notes, the SEDAR assessment table, king mackerel rebuild
R/                           pipeline functions
output/                      generated EwE inputs (CSV tables + per-species xlsx)
tests/testthat/              automated tests
tests/baseline/              outputs of the original script, used for regression tests
legacy/                      original script, lightly edited to produce the baseline
renv.lock                    package versions used
```

### R functions (`R/`)

| File | Purpose |
|---|---|
| `config.R` | Load `config/` and validate it against the rdats |
| `new_assessment.R` | `suggest_config()` / `write_suggested_config()` for new rdats |
| `read_bam.R` | Read an rdat; model years; unit constants |
| `read_ss3.R` | Read a Stock Synthesis `Report.sso` and process an SS3 species; SS3 config checks |
| `read_ss3_rep.R` | Provisional: rebuild a species from a short SS report (`SS3_REP`) |
| `region_shares.R` | Regional shares from a FOSS landings export; apply `region_shares.csv` |
| `consumption.R` | Assessment-derived Q/B of the leading stanza (Z / GE) |
| `ecosim_timeseries.R` | Ecosim time series in the EwE CSV layout |
| `relative_f.R` | One F series per species (catch / vulnerable biomass) and its relative F for Ecosim effort |
| `stanzas.R` | Age-to-stanza mapping, biomass and M by stanza |
| `catch.R` | Landings and discards by fleet and stanza |
| `indices.R` | Index series, CVs and selectivity summaries |
| `life_history.R` | Multi-stanza parameters, stanza start lengths |
| `natural_mortality.R` | Lorenzen alternative M |
| `ecopath_inputs.R` | Base-year Ecopath inputs |
| `checks.R` | Reconciliation with the assessment totals |
| `process_species.R` | All steps for one species |
| `output.R` | Combine species and write CSV/xlsx |

---

## Configuration (`config/`)

All species-specific choices live here, not in the code. Species are matched
by `species_id` and file name, never by the species name stored inside the
rdat (e.g. the scamp rdat says "SA Red Grouper").

**`settings.yml`**

| Setting | Meaning |
|---|---|
| `data_dir` | Folder that `species.csv` file paths are relative to (`data`) |
| `base_year` | Ecopath base year (1995) |
| `model_area_km2` | Model area used for t/km² (336,192) |
| `index_cv` | `weighted` = `cv.U.*` (the CV used in the assessment fit), or `unweighted` |

**`species.csv`:** one row per rdat.

| Column | Meaning |
|---|---|
| `species_id` | Short code; matches the file prefix, index names and EwE fleet |
| `file` | Assessment file under `data/`, e.g. `bam_rdats/BSB_SEDAR76.rdat` or `SS_output/MUTSN_SEDAR79/BaseModel_SRFS/Report.sso` |
| `model` | `BAM`, `SS3`, or `SS3_REP` (short SS report; provisional rebuild, parameters in `config/provisional/`) |
| `common_name` | Name used in outputs |
| `include` | `TRUE` to process the species |
| `ewe_stanza_ages` | Start age of each EwE stanza, e.g. `"0,1,4"`; `0` alone = single stanza |
| `maturity_col` | `a.series` column with female maturity |
| `gutted_to_whole` | `none`; `by_age` (whole/gutted ratio at each age); or `mean_ratio_gt1` (mean of ratios > 1; gag) |
| `altM_target` | M the Lorenzen curve is scaled to: `M.constant` or `M.oldest_age` |
| `lw_length_unit`, `lw_weight_unit` | Units of the `wgt.a`/`wgt.b` length-weight parameters (checked against `a.series$weight`) |
| `ewe_effort_fleet` | EwE fleet number that the species' relative F drives: the pool code in `ecosim_relative_F.csv`. Blank until the species fleets are in the model |
| `notes` | Free text |

**`fleets.csv`:** one row per BAM fleet.

| Column | Meaning |
|---|---|
| `sedar` | SEDAR number; must match the rdat file name |
| `bam_fleet` | Fleet code in `CLD.est.mats` (`Lw.<code>`, `Dw.<code>`) |
| `catch_type` | `landings`, `discards`, or `both` |
| `sector` | `commercial` or `recreational` |
| `ewe_fleet` | EwE fleet that receives this fleet's catch; currently the `species_id` (see [Fleet assignments](#fleet-assignments-ewe_fleet)) |
| `description` | Free text |

**`indices.csv`:** one row per abundance index.

| Column | Meaning |
|---|---|
| `bam_index` | Index code in `t.series` (`U.<code>.ob`); for SS3, the fleet name in `cpue` |
| `selectivity` | `sel.age` element summarized for the index (blank = none); for SS3, a fleet name |
| `ewe_stanza` | Stanza the index is fitted to in Ecosim, e.g. `age4`. Blank = the stanza holding most of the index's vulnerable biomass (`vb_stanza` in `index_summary.csv`). Needed for an index with no selectivity, or one whose selectivity says nothing about age (mutton snapper `FIM_YOY` is 1 at every age) |

**`region_shares.csv`:** shares that cut a stock assessed over a wider area
(e.g. the whole Southeast US) to the South Atlantic. Biomass is multiplied by
the `biomass` row, and each fleet's catch by its own row. A species with no
rows is used whole.

| Column | Meaning |
|---|---|
| `component` | `biomass`, or a fleet code from `fleets.csv` |
| `share` | 0–1 |
| `basis`, `notes` | Where the share comes from |

For mutton snapper the shares come from the NOAA FOSS landings export in
`data/glf_atl_landings/`, pooled over 1995–2025 (the `years` column) with
`foss_region_shares()`:
- **Biomass:** 0.4729, the South Atlantic share of all landings.
- **Commercial fleets:** 0.1864, the South Atlantic share of commercial
  landings, since those fleets cover both regions.
- **`REC_E`:** 1, because it tracks South Atlantic recreational landings.
- **`REC_W`:** 0, because it tracks the Gulf.

From 2004 on, some confidential commercial landings have no pounds in the
export and are left out; 18 of those rows are South Atlantic and 11 Gulf.
To change the period, recompute with
`foss_region_shares(file, years = 1995:2025)` and update `share` and `years`.
The tests check that the shares match the FOSS file for the stated years.

**`consumption.csv`:** each species' lifestyle class for the gross-efficiency
rules (see Methods). Every included species needs a row.

| Column | Meaning |
|---|---|
| `lifestyle` | `pelagic`, `benthopelagic` or `demersal`; must match a `lifestyle_multiplier` in `settings.yml` |
| `notes` | Why |

**`ewe_groups.csv`:** the EwE functional group of each species stanza, for
the Ecosim time series. Every stanza in `ewe_stanza_ages` of an included
species needs a row. The pool code is looked up by `group_name` in the EwE
model's group list, `data/SAR EwE model groups.csv` (columns `num` and
`Group name`; set by `ecosim_timeseries: groups_file`). If the model's groups
are renumbered, update that file; the names here stay the same.

| Column | Meaning |
|---|---|
| `stanza` | Stanza label, `age` + start age, e.g. `age4` |
| `group_name` | Group name exactly as in the groups file, e.g. `Black Seabass 4+` |

---

## Outputs

`output/` (all weights in metric tons, whole weight):

| File | Contents |
|---|---|
| `species.csv` | Species processed: file, SEDAR, years, stanzas, model, `status` ("assessment output" or "provisional"), assessment units |
| `stanza_timeseries.csv` | Year x stanza: biomass, F, M, Z, landings, discards |
| `species_F.csv` | One F per species and year: dead catch, vulnerable biomass, `F` (catch / vulnerable biomass), the model's apical F, and both relative to the first Ecosim year (`F_rel`, `F_apical_rel`, `ref_year`) |
| `catch_by_fleet.csv` | Landings and discards by BAM fleet and stanza, with each fleet's EwE fleet |
| `catch_by_ewe_fleet.csv` | Landings and discards summed by EwE fleet and stanza |
| `ecopath_inputs.csv` | Base-year values by stanza and in total, with t/km² and biomass accumulation (`BA_1yr`, `BA_3yr`) |
| `indices.csv`, `indices_wide.csv` | Index observations (long, and year x index) |
| `index_summary.csv` | Mean CV, selectivity summary (A50, A95, Amax) and the stanza holding most of the vulnerable biomass (`vb_stanza`, `vb_share`) for each index |
| `multistanza_params.csv` | vbK, Wmat, Winf, Wmat/Winf, proportion mature by stanza |
| `stanza_lengths.csv` | Length (mm) at the start of each stanza |
| `alternative_M.csv` | Lorenzen-based M by stanza, unscaled and scaled to the assessment M |
| `checks.csv` | Year-by-year reconciliation with the assessment totals |
| `consumption_estimates.csv` | Assessment-derived Q/B of each species' leading (oldest) stanza: Z, the GE rules applied, Q/B, and the consumption it implies |
| `ecosim_timeseries.csv` | Ecosim time series to import into EwE: header rows Title, Weight, Pool code, Pool code 2 and Type, then one row per year (see Methods) |
| `ecosim_timeseries_key.csv` | One row per Ecosim series: title, weight, pool code, type, species, stanza, group, source, and how an index's stanza was chosen |
| `ecosim_relative_F.csv` | Relative F (`F_rel`), one `FishingEffort` series per species (`<species>_Frel_S<SEDAR>`), 1 in the first year, in the EwE CSV layout; to drive species-specific fleet effort |
| `xlsx/<species_id>.xlsx` | All of the above for one species, one sheet per table (not the Ecosim time series) |

## Methods

- **Stanzas:** each assessment age goes to the last EwE stanza that starts
  at or before it. An assessment that starts at age 1 has no age-0 stanza in
  the time series.
- **Biomass:** mid-year numbers at age (`N.age.mdyr`) x weight at age
  (`a.series$wgt.mt`), summed within stanzas.
- **Catch:** `CLD.est.mats` landings (`Lw.*`) and dead discards (`Dw.*`) by
  fleet and age, converted from gutted to whole weight where needed and from
  1000 lb to mt (x 0.453592), then summed within stanzas.
- **F** = (landings + dead discards) / mid-year biomass, by stanza.
- **M:** `a.series$M`, averaged within stanzas and weighted by mid-year
  numbers at age. **Z** = F + M.
- **Ecopath inputs:** values in `base_year`, plus `BA_1yr` = B(y+1)/B(y) − 1
  and `BA_3yr` = ΣB(y..y+2) / ΣB(y−3..y−1) − 1. The total row sums all
  stanzas.
- **Index summaries:**
  - CV is the mean of `cv.U.<index>` over years with data.
  - Selectivity (averaged over years if it varies by year) is summarized by
    the value closest to 1 and its age (Amax), and, on the ascending limb,
    the values closest to 0.5 and 0.95 and their ages.
- **Multi-stanza parameters:**
  - Wmat is the weight (lb) at the first age with ≥ 50% female maturity,
    and Winf the largest weight of mature ages.
  - Proportion mature is the mean maturity of the ages in each stanza.
  - Each stanza's start length is the smallest mean length at age in that
    stanza (0 for age 0).
- **Alternative M (Lorenzen 1996):**
  - M = 3W^−0.288 (W in g) at monthly ages. Weight comes from von
    Bertalanffy growth, with t0 = −0.5 when the assessment t0 < −1, and the
    length-weight relationship.
  - The scaled version is rescaled so mean M over the fully selected ages
    (mean F ≥ half of F at the oldest age) equals the assessment M.
  - Each stanza reports the survivorship-weighted mean, the M at its start
    age, and the M at its mid-age.
- **Consumption (Q/B) of the leading stanza** (`consumption_estimates.csv`):
  - Q/B = P/B / GE, with P/B = Z of the oldest stanza in `base_year`.
    EwE takes Q/B for the leading stanza only and derives the younger
    stanzas from growth. `QB_Z_window_mean` uses mean Z over `base_year` ± 2
    instead.
  - GE (gross efficiency, P/Q) is the product of three rules in
    `settings.yml`, kept inside the 0.05–0.3 range usual for fish:
    1. **Growth:** base GE rises linearly with the assessment's von
       Bertalanffy K, from 0.10 at K = 0.075 to 0.15 at K = 0.375, and is
       held at 0.10 or 0.15 outside that range. Fast growers put more of
       their food into growth. A line avoids jumps at class boundaries.
    2. **Lifestyle** (`consumption.csv`): × 0.5 for pelagic, continuously
       swimming mackerels and × 0.75 for active, reef-associated amberjack.
       Their higher metabolism leaves less food for growth.
    3. **Longevity:** × 0.8 when the leading stanza's M is below 0.20. Low M
       marks long-lived species, whose old fish spend most of their food on
       maintenance.
  - In full: Q/B = Z / (GE_K × m_life × m_long), with GE_K the growth GE,
    m_life the lifestyle multiplier and m_long the longevity multiplier.
  - **Sensitivity:** `QB_low` and `QB_high` are Q/B with GE × 1.25 and
    GE × 0.75 (`ge_range` in `settings.yml`).
  - `Winf_kg` is the largest weight at age among mature ages (as in
    `multistanza_params.csv`), not von Bertalanffy W∞. It is for
    reference only.
  - These are a consistent first set across species, not measured values.
    Check them against diet and bioenergetics studies where they exist.
- **Ecosim time series** (`ecosim_timeseries.csv`), from `stanza_timeseries`
  and the indices, for `first_year` to `last_year` in `settings.yml`
  (default 1995 to the latest year with data):
  - **Indices:** `BiomassRel`, weight 1 / mean CV. Each goes to the pool of
    the stanza holding most of its vulnerable biomass: selectivity at age ×
    mid-year biomass at age, with biomass averaged over the years the index
    was observed. `ewe_stanza` in `indices.csv` overrides this.
  - **Stanza biomass** (t/km²): `BiomassAbs` for the leading (oldest)
    stanza, `BiomassRel` for the younger ones. Weight = the mean weight of
    the species' indices in the file (1 if it has none).
  - **Catch** (landings + dead discards, t/km²): `Catches` for the leading
    stanza, `CatchesRel` for the younger ones; weight 1.
  - **F:** `FishingMortality` for every stanza; weight 1. After the
    assessment's last year (or any missing year), F carries its last value
    forward to `last_year`, so Ecosim has F to drive every year.
  - Age-0 groups get biomass, catch and F series only where the assessment
    has age-0 fish: black sea bass, Spanish mackerel and king mackerel. The
    other assessments start at age 1 (mutton snapper's recruits enter at
    age 1). Age-0 (YOY) indices go to the age-0 group: `SMACK_YOY` and
    `MUTSN_FIM_YOY`. A single-stanza species (gray triggerfish, ages 1–8)
    is its own leading stanza.
  - Series names are `<species>_<stanza>_<B|C|F>_S<SEDAR>` (no stanza for
    gray triggerfish, the only single-stanza species), and the
    index name for indices.
  - Missing years of index, biomass and catch series are left blank. A
    series with no data in the years is left out (e.g. the MARMAP blackfish
    trap index `BSB_Mbft`, 1981–1987, and `VSN_FST`); the pipeline lists
    them when it runs.
  - Effort series and non-assessed groups are not included. Add them in
    EwE or append columns to the file (see `ecosim_relative_F.csv` below
    for species effort).
- **Species F and relative F** (`species_F.csv`, `ecosim_relative_F.csv`):
  one fishing mortality series per species, to drive species-specific fleet
  effort in Ecosim.
  - `F` = total dead catch (landings + dead discards, all fleets and ages)
    / vulnerable biomass. Vulnerable biomass is mid-year biomass at age ×
    that year's combined selectivity: total F at age divided by its largest
    value. Changes in fleet mix and selectivity over time therefore carry
    through. It is in weight units, like Ecosim's F = C / B.
  - `F_apical` is the largest F at age, the model's fully selected F (BAM
    `F.full`; for Stock Synthesis, Z − M at age). It is kept for
    comparison. The two track each other closely (r ≥ 0.96 since 1995),
    except for mutton snapper (r ≈ 0.88). Its catch is cut to the South
    Atlantic fleet by fleet, so `F` is a regional rate while `F_apical` is
    stock-wide. The 2008 recreational catch spike makes `F_rel` 6.6 that
    year against an apical 2.3.
  - `F_rel` = `F` / `F` in the first Ecosim year (`first_year`, 1995), so
    it is 1 in that year. `ecosim_relative_F.csv` holds `F_rel` from
    `first_year` to `last_year` as `FishingEffort`, weight 1. The last value
    is carried forward past the assessment's last year, as for F.
  - Pool code = `ewe_effort_fleet` in `species.csv`. It is left blank (and
    the pipeline says so) until the species fleets exist in the model. A
    blank pool code will not import, so fill it in first, or copy the
    columns into the main time series file.

## Differences from the original OneDrive script

Biomass, F, M, Z, landings, discards, multi-stanza parameters, stanza lengths
and the index series match the original `BAM2EwE age0 corr.R` to machine
precision (the tests check this). These differences are deliberate bug
fixes:

- **Index CVs:** each index now gets its own weighted CV. The original
  repeated rows and attached CVs to the wrong indices for 8 of 10 species.
- **Ecopath total row:** `BA_1yr` and `BA_3yr` now use all stanzas; the
  original used only stanza 1. Gray triggerfish also gets an `age0` row.
- **Alternative M:** these fixes change the scaled stanza M by 2–31%,
  mostly in the age-0 stanza.
  - The t0 rule above is applied as intended; the original always used
    −0.5.
  - The length-weight units are correct; some were off by up to 70%.
  - Fully selected ages are taken by age, not by column position.
  - Scaling uses the mean over the fully selected ages.
- **Stanza lengths:** the duplicate gray triggerfish age-0 row is gone.
- **Fleets:** catch is assigned to one EwE fleet per species. The original
  comm/rec split misclassified several commercial fleets.

`tests/baseline/README.md` has details. To regenerate the original outputs
(needs the `xlsx` package, which needs Java, plus `plyr`):

```bash
Rscript legacy/BAM2EwE_age0_corr.R
```

## Open questions

- **Missing selectivity:** the GAJ video index (VID) has no matching
  selectivity in its rdat, so its selectivity summary is blank. (GAJ HB
  uses `sel.m.GR`, and VSN CVID uses `sel.m.CVT`.)
- **Fleet and index descriptions** in `config/` were inferred from BAM codes.
  Check the ones flagged "confirm" (e.g. VSN `cHTR`).
- **Citations:** `data/bam_rdats/README.md` still needs the full SEDAR
  citations.
