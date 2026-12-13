# FinalProject: SQL Phase (SQL Server)

**Project:** From Birthplace to Future. Does the county where a child is born relate to that child's economic opportunity later in life?

`FinalProject_edited_.sql` builds the whole SQL layer of the project in one script: it loads five public county-level datasets, cleans them, joins them into one table with one row per county, and exposes a small set of views that Power BI reads.

```
CSV files  ->  Staging (raw)  ->  Clean (views)  ->  dbo.county_master  ->  PowerBi (views)  ->  Power BI
```

## Requirements

- **SQL Server 2017 or later.** The loader uses `BULK INSERT ... FORMAT = 'CSV'`. The script was developed and run on SQL Server 2022 (16.0.1000.6).
- A database where you can create schemas and tables (the project used a database named `FinalProject`).
- The five CSV files below, in a folder that the **SQL Server service account** can read. If SQL Server runs on another machine, the folder must be on that machine.

## Input files

The CSVs come from the `Data_after_cleaning` folder. They were prepared in Python first, and the SQL layers handle the issues that profiling still found in them.

| File | Loads into | Rows | Source |
|---|---|---|---|
| `opportunity_atlas.csv` | `Staging.OpportunityAtlas` | 3,219 | Opportunity Atlas (the project target) |
| `svi_2022_county.csv` | `Staging.SVI` | 3,144 | CDC/ATSDR Social Vulnerability Index 2022 |
| `county_health_rankings.csv` | `Staging.CountyHealthRankings` | 3,152 | County Health Rankings |
| `places_2025_county.csv` | `Staging.CDC_Places` | 3,143 | CDC PLACES 2025 |
| `usda_food_environment_rates.csv` | `Staging.UsdaFoodEnvironment` | 6,288 | USDA Food Environment (long format, 2 rows per county) |

## How to run

1. Create an empty database and select it (`USE FinalProject;`).
2. In the five `BULK INSERT` statements (starting at line 89), change the folder path to the location of the CSV files on your machine.
3. Run the script from top to bottom. The `GO` separators matter: a `CREATE VIEW` statement must be the first statement in its batch.
4. Run the checks in **Verifying the build** below.

The script is a one-time build. It uses plain `CREATE SCHEMA` / `CREATE TABLE` / `SELECT ... INTO` without dropping anything first, so to rebuild it, run it on a fresh database or drop the objects first.

## What the script contains

| Starts at line | Section |
|---|---|
| 1 | Schemas: `Staging`, `Clean`, `PowerBi` |
| 8 | Five staging tables (same columns, same order as the CSVs) |
| 89 | `BULK INSERT` of the five files |
| 112 | Clean views (one per source) |
| 163 | `dbo.county_master`, the integrated table (one row per county) |
| 194 | Primary key on `fips` |
| 202 | `Clean.master_analysis`, the analysis-ready view |
| 207 | `PowerBi.vw_county` |
| 265 | `PowerBi.vw_state_summary` |
| 276 | `PowerBi.vw_data_quality` |
| 302 | `PowerBi.data_dictionary` (table and its rows) |

### The three schemas

- **`Staging`** holds the raw data exactly as loaded. It is never edited.
- **`Clean`** holds one view per source. All cleaning happens here, so every decision is visible and reversible.
- **`PowerBi`** is the only schema the report author needs. Nothing else is exposed to Power BI.

### Data types

- `fips` is `VARCHAR(5)`, not a number, so codes such as `01001` keep their leading zero.
- Decimal measures are `DECIMAL(18,6)`. A `DECIMAL` or `NUMERIC` without a scale silently drops fractions.

## Cleaning decisions

| View | What it does | Why |
|---|---|---|
| `Clean.CountyHealthRankings` | Multiplies `fmd_raw` by 100 (`mental_distress_pct`) | Stored as a fraction (0.18); CDC PLACES stores percents |
| | Keeps `overdose`, `suicide` and `homicide` rates as `NULL` when missing and adds a `*_suppressed` flag | `NULL` means too few deaths to report, not zero |
| | Adds `life_expectancy_ci_width` | Shows which life expectancy estimates are weak |
| `Clean.SVI` | Passes the score through unchanged | Profiling found no `NULL` or out-of-range scores |
| `Clean.CDC_Places` | Adds `places_missing` flag | Every Kentucky and Pennsylvania county has no PLACES values |
| `Clean.UsdaFoodEnvironment` | Pivots two rows per county into one row with two columns | The source is in long format |
| | Keeps only `value >= 0` | Negative codes (-9999, -8888) mean "not available" and would wreck averages |
| `Clean.OpportunityAtlas` | Sets `income_rank_p75`, `some_college_rate` and `college_rate` to `NULL` outside 0 to 1 | A rank or share cannot be negative or above 1 |
| | Adds `target_reliable` = 1 when `n_kids >= 100` and `income_rank_p25_se <= 0.03` | Counties built on few children, or with a noisy estimate, are unreliable |

Columns that are not selected: the empty `fmd_numerator` and `fmd_denominator`, the eight duplicate `dup_*` columns, and the text confidence intervals in PLACES. Other supporting columns (confidence bounds, numerators, denominators) are left out because the analysis does not use them.

### The master table

`dbo.county_master` starts from `Clean.OpportunityAtlas` (it holds the target) and attaches the other four sources with `LEFT JOIN` on `fips`. Counties of **Connecticut (`09`) and Puerto Rico (`72`) are excluded**: their county codes cannot be matched across the sources. Four coverage flags (`has_svi`, `has_chr`, `has_places`, `has_usda`) show which sources exist for each county, so missing data stays visible.

`Clean.master_analysis` keeps counties with `target_reliable = 1` and both SVI and County Health Rankings data. This is the population used for analysis.

## Objects for Power BI

| Object | Purpose |
|---|---|
| `PowerBi.vw_county` | Main table, one row per county (28 columns). Adds the opportunity gap (`income_rank_p75 - income_rank_p25`), `in_analysis_set`, and quartiles of vulnerability and opportunity with text labels |
| `PowerBi.vw_state_summary` | Per state: number of counties, total children, average SVI and average life expectancy (simple averages across counties) |
| `PowerBi.vw_data_quality` | Per variable: how many counties are missing a value, the percentage, and the reason |
| `PowerBi.data_dictionary` | Meaning, source and unit of each column |

Text labels such as `Not in analysis set` replace `NULL` in the quartile labels so that slicers show a meaningful value.

## Verifying the build

```sql
SELECT COUNT(*) FROM Staging.SVI;                        -- 3,144
SELECT COUNT(*) FROM Staging.CountyHealthRankings;       -- 3,152
SELECT COUNT(*) FROM Staging.OpportunityAtlas;           -- 3,219
SELECT COUNT(*) FROM Staging.CDC_Places;                 -- 3,143
SELECT COUNT(*) FROM Staging.UsdaFoodEnvironment;        -- 6,288

SELECT COUNT(*) FROM dbo.county_master;                  -- 3,133
SELECT COUNT(*) FROM Clean.master_analysis;              -- 3,003
SELECT COUNT(*) - COUNT(DISTINCT fips) FROM dbo.county_master;   -- 0

SELECT COUNT(*) AS counties, SUM(in_analysis_set) AS analysis_set
FROM PowerBi.vw_county;                                  -- 3,133 and 3,003
```

## Connecting Power BI

1. Get Data, SQL Server, enter the server name and the database, choose **Import** mode and Windows authentication.
2. Load the objects in the `PowerBi` schema only.
3. Keep `fips` as **Text**, so the leading zero is not lost.
4. Filter analytical pages on `in_analysis_set = 1`.

## Limitations

- Results are county-level associations. They do not show causation and say nothing about individual children.
- The opportunity measure describes children born roughly between 1978 and 1983, while vulnerability, health and food data come from 2020 to 2025.
- Death rates are suppressed in many small counties, so mortality results lean toward larger counties.
- Kentucky and Pennsylvania have no CDC PLACES values; Connecticut and Puerto Rico are excluded.
- The source files identify counties by FIPS code only, so the views contain no county names.
- The reliability rule (at least 100 children, standard error of at most 0.03) is a project decision.

## Related files

- `Profiling_problems_solved.sql`: queries that measure each raw-data problem the Clean views fix.
- SQL phase documentation and the Power BI dashboards guide (Claude Docs).
