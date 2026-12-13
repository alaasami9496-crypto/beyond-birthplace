create schema Staging;--raw data--
go
create schema Clean;   --cleaned views--
go
create schema PowerBi;    
go
------------------------------------------------------------------
create table Staging.CountyHealthRankings
(
  fips varchar(5),
  overdose_ci_high DECIMAL(18,6),
  overdose_ci_low DECIMAL(18,6),
  overdose_denominator DECIMAL(18,6),
  overdose_numerator DECIMAL(18,6),
  overdose_rate DECIMAL(18,6),
  fmd_ci_high DECIMAL(18,6),
  fmd_ci_low DECIMAL(18,6),
  fmd_denominator DECIMAL(18,6),
  fmd_numerator DECIMAL(18,6), 
  fmd_raw DECIMAL(18,6),
  homicide_ci_high DECIMAL(18,6), 
  homicide_ci_low DECIMAL(18,6),
  homicide_denominator DECIMAL(18,6), 
  homicide_numerator DECIMAL(18,6),
  homicide_rate DECIMAL(18,6),
  lifeexp_ci_high DECIMAL(18,6),
  lifeexp_ci_low DECIMAL(18,6),
  lifeexp DECIMAL(18,6),
  state_abbr VARCHAR(2),
  suicide_ci_high DECIMAL(18,6), 
  suicide_ci_low DECIMAL(18,6),
  suicide_denominator DECIMAL(18,6),
  suicide_numerator DECIMAL(18,6),
  suicide_rate DECIMAL(18,6)
);
---------------------------------------------------------------------
create table Staging.OpportunityAtlas
(
  county INT,
  kfr_n DECIMAL(18,6),
  kfr_p25 DECIMAL(18,6),
  kfr_p25_se DECIMAL(18,6),
  kfr_p75 DECIMAL(18,6),
  kfr_p75_se DECIMAL(18,6),
  somecoll_n DECIMAL(18,6),
  somecoll_p25 DECIMAL(18,6),
  somecoll_p25_se DECIMAL(18,6),
  state INT, 
  fips varchar(5),
  dup_kfr_n DECIMAL(18,6),
  dup_kfr_p25 DECIMAL(18,6),
  dup_kfr_p25_se DECIMAL(18,6),
  dup_kfr_p75 DECIMAL(18,6),
  dup_kfr_p75_se DECIMAL(18,6),
  dup_somecoll_n DECIMAL(18,6),
  dup_somecoll_p25 DECIMAL(18,6),
  dup_somecoll_p25_se DECIMAL(18,6),
  coll_p25 DECIMAL(18,6), 
  coll_n DECIMAL(18,6),
  coll_p25_se DECIMAL(18,6)
);
------------------------------------------------------------------------
create table Staging.CDC_Places
(
  fips varchar(5),
  depression_ci VARCHAR(30),
  depression_pct DECIMAL(18,6),
  diabetes_ci VARCHAR(30),
  diabetes_pct DECIMAL(18,6),
  obesity_ci VARCHAR(30),
  obesity_pct DECIMAL(18,6),
  state_abbr VARCHAR(2)
);
-------------------------------------------------------------------------
create table Staging.SVI
(
fips varchar(5),
svi_score DECIMAL(18,6),
state_abbr VARCHAR(2)
);
---------------------------------------------------------------------------
create table Staging.UsdaFoodEnvironment
(
fips varchar(5),
value DECIMAL(18,6),
variable_code VARCHAR(20)
);
------------------------------------------------------------------------
BULK INSERT Staging.SVI
FROM 'E:\DEPI\Final project\Data_after_cleaning\svi_2022_county.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, KEEPNULLS, CODEPAGE = '65001');

BULK INSERT Staging.CountyHealthRankings
FROM 'E:\DEPI\Final project\Data_after_cleaning\county_health_rankings.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, KEEPNULLS, CODEPAGE = '65001');

BULK INSERT Staging.OpportunityAtlas
FROM 'E:\DEPI\Final project\Data_after_cleaning\opportunity_atlas.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, KEEPNULLS, CODEPAGE = '65001');

BULK INSERT Staging.CDC_Places
FROM 'E:\DEPI\Final project\Data_after_cleaning\places_2025_county.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, KEEPNULLS, CODEPAGE = '65001');

BULK INSERT Staging.UsdaFoodEnvironment
FROM 'E:\DEPI\Final project\Data_after_cleaning\usda_food_environment_rates.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, KEEPNULLS, CODEPAGE = '65001');
-------------------------------------------------------------------------------
--- profiliiiiiing----
---------------------
-------------------------------------------------------------------------------
create view Clean.CountyHealthRankings AS
SELECT
  fips,
  lifeexp AS life_expectancy,
  (lifeexp_ci_high - lifeexp_ci_low) AS life_expectancy_ci_width,
  fmd_raw * 100.0 AS mental_distress_pct,  
  overdose_rate AS overdose_per_100k,
  suicide_rate AS suicide_per_100k,
  homicide_rate AS homicide_per_100k,
  CASE WHEN overdose_rate IS NULL THEN 1 ELSE 0 END AS overdose_suppressed,
  CASE WHEN suicide_rate  IS NULL THEN 1 ELSE 0 END AS suicide_suppressed,
  CASE WHEN homicide_rate IS NULL THEN 1 ELSE 0 END AS homicide_suppressed
FROM Staging.CountyHealthRankings;
GO
---------------------------------------------------------------------------
create Clean.SVI AS
SELECT fips, state_abbr, svi_score          -- 0 = أقل هشاشة اجتماعية، 1 = أعلى هشاشة
FROM Staging.SVI;
------------------------------------------------------------------------------------
CREATE view Clean.CDC_Places AS
SELECT
  fips,
  depression_pct, diabetes_pct, obesity_pct,
  CASE WHEN depression_pct IS NULL THEN 1 ELSE 0 END AS places_missing
FROM Staging.CDC_Places;
GO
------------------------------------------------------------------------------------
CREATE OR ALTER VIEW Clean.UsdaFoodEnvironment AS
SELECT
  fips,
  MAX(CASE WHEN variable_code = 'FFRPTH20'  AND value >= 0 THEN value END) AS fastfood_per_1k,
  MAX(CASE WHEN variable_code = 'GROCPTH20' AND value >= 0 THEN value END) AS grocery_per_1k
FROM Staging.UsdaFoodEnvironment
GROUP BY fips ;
GO
---------------------------------------------------------------------------------------
CREATE OR ALTER VIEW Clean.OpportunityAtlas AS
SELECT
  fips,
  state AS state_fips,
  kfr_n  AS n_kids,
  kfr_p25   AS income_rank_p25,
  kfr_p25_se AS income_rank_p25_se,
  CASE WHEN kfr_p75      BETWEEN 0 AND 1 THEN kfr_p75      END AS income_rank_p75,
  CASE WHEN somecoll_p25 BETWEEN 0 AND 1 THEN somecoll_p25 END AS some_college_rate,
  CASE WHEN coll_p25     BETWEEN 0 AND 1 THEN coll_p25     END AS college_rate,
  CASE WHEN kfr_p25 IS NOT NULL AND kfr_n >= 100 AND kfr_p25_se <= 0.03
       THEN 1 ELSE 0 END                         AS target_reliable
FROM Staging.OpportunityAtlas;
GO
----------------------------------------------------------------------
SELECT
  o.fips,
  s.state_abbr,
  -- target and its reliability
  o.income_rank_p25, o.income_rank_p25_se, o.n_kids, o.target_reliable,
  o.income_rank_p75, o.some_college_rate, o.college_rate,
  -- social vulnerability
  s.svi_score,
  -- health
  c.life_expectancy, c.life_expectancy_ci_width, c.mental_distress_pct,
  c.overdose_per_100k, c.suicide_per_100k, c.homicide_per_100k,
  p.depression_pct, p.diabetes_pct, p.obesity_pct,
  -- food environment
  u.fastfood_per_1k, u.grocery_per_1k,
  -- coverage flags
  CASE WHEN s.fips IS NOT NULL THEN 1 ELSE 0 END AS has_svi,
  CASE WHEN c.fips IS NOT NULL THEN 1 ELSE 0 END AS has_chr,
  CASE WHEN p.depression_pct IS NOT NULL THEN 1 ELSE 0 END AS has_places,
  CASE WHEN u.fips IS NOT NULL THEN 1 ELSE 0 END AS has_usda
INTO dbo.county_master

FROM Clean.OpportunityAtlas o
LEFT JOIN Clean.SVI s ON s.fips = o.fips
LEFT JOIN Clean.CountyHealthRankings c ON c.fips = o.fips
LEFT JOIN Clean.CDC_Places p ON p.fips = o.fips
LEFT JOIN Clean.UsdaFoodEnvironment u ON u.fips = o.fips

WHERE LEFT(o.fips, 2) NOT IN ('09', '72');   -- exclude Connecticut and Puerto Rico
GO

-- Primary key: the column must be NOT NULL first, in its own batch
ALTER TABLE dbo.county_master
ALTER COLUMN fips VARCHAR(5) NOT NULL;
GO

ALTER TABLE dbo.county_master
ADD CONSTRAINT pk_county_master PRIMARY KEY (fips);
GO
-- Analysis-ready view
CREATE OR ALTER VIEW clean.master_analysis AS
SELECT * FROM dbo.county_master
WHERE target_reliable = 1 AND has_svi = 1 AND has_chr = 1;
GO
---------------------------------------------------------
CREATE OR ALTER VIEW PowerBi.vw_county AS
WITH q AS (
  SELECT
    fips,
    NTILE(4) OVER (ORDER BY svi_score)       AS svi_quartile,
    NTILE(4) OVER (ORDER BY income_rank_p25) AS opportunity_quartile
  FROM clean.master_analysis
)
SELECT
  m.fips,
  m.state_abbr,
  -- target
  m.income_rank_p25,
  m.income_rank_p25_se,
  m.income_rank_p75,
  m.n_kids,
  m.some_college_rate,
  m.college_rate,
  -- vulnerability
  m.svi_score,
  -- health
  m.life_expectancy,
  m.mental_distress_pct,
  m.depression_pct,
  m.diabetes_pct,
  m.obesity_pct,
  m.overdose_per_100k,
  m.suicide_per_100k,
  m.homicide_per_100k,
  -- food environment
  m.fastfood_per_1k,
  m.grocery_per_1k,
  -- opportunity gap inside the county (rich kids minus poor kids)
  m.income_rank_p75 - m.income_rank_p25          AS opportunity_gap,
  -- analysis-set membership and quartiles
  CASE WHEN q.fips IS NOT NULL THEN 1 ELSE 0 END AS in_analysis_set,
  q.svi_quartile,
  CASE q.svi_quartile
    WHEN 1 THEN 'Q1 - Lowest vulnerability'
    WHEN 2 THEN 'Q2'
    WHEN 3 THEN 'Q3'
    WHEN 4 THEN 'Q4 - Highest vulnerability'
    ELSE 'Not in analysis set' END               AS svi_quartile_label,
  q.opportunity_quartile,
  CASE q.opportunity_quartile
    WHEN 1 THEN 'Q1 - Lowest opportunity'
    WHEN 2 THEN 'Q2'
    WHEN 3 THEN 'Q3'
    WHEN 4 THEN 'Q4 - Highest opportunity'
    ELSE 'Not in analysis set' END               AS opportunity_quartile_label,
  -- coverage flags (explain the missing data to the report reader)
  m.has_places,
  m.has_usda,
  CASE WHEN m.homicide_per_100k IS NULL THEN 1 ELSE 0 END AS homicide_suppressed
FROM dbo.county_master m
LEFT JOIN q ON q.fips = m.fips;
GO
---------------------------------------------------------
CREATE VIEW PowerBi.vw_state_summary AS
SELECT
  state_abbr,
  COUNT(*)                                                   AS counties,
  SUM(n_kids)                                                AS total_kids,
  ROUND(AVG(svi_score), 3)                                   AS avg_svi,
  ROUND(AVG(life_expectancy), 1)                             AS avg_life_expectancy
FROM clean.master_analysis
GROUP BY state_abbr;
GO
----------------------------------------------------
CREATE OR ALTER VIEW PowerBi.vw_data_quality AS
SELECT
  v.variable,
  v.source,
  COUNT(*)                                                          AS n_counties,
  SUM(CASE WHEN v.x IS NULL THEN 1 ELSE 0 END)                      AS n_missing,
  ROUND(100.0 * SUM(CASE WHEN v.x IS NULL THEN 1 ELSE 0 END)
        / COUNT(*), 1)                                              AS pct_missing,
  v.note
FROM PowerBi.vw_county c
CROSS APPLY (VALUES
  ('life_expectancy',     'County Health Rankings', CAST(c.life_expectancy     AS FLOAT), 'Few missing; some estimates are noisy in small counties'),
  ('mental_distress_pct', 'County Health Rankings', CAST(c.mental_distress_pct AS FLOAT), 'Complete'),
  ('depression_pct',      'CDC PLACES',             CAST(c.depression_pct      AS FLOAT), 'Kentucky and Pennsylvania are empty in the PLACES file'),
  ('diabetes_pct',        'CDC PLACES',             CAST(c.diabetes_pct        AS FLOAT), 'Kentucky and Pennsylvania are empty in the PLACES file'),
  ('obesity_pct',         'CDC PLACES',             CAST(c.obesity_pct         AS FLOAT), 'Kentucky and Pennsylvania are empty in the PLACES file'),
  ('fastfood_per_1k',     'USDA Food Environment',  CAST(c.fastfood_per_1k     AS FLOAT), 'Value not available in USDA source (negative codes treated as missing)'),
  ('grocery_per_1k',      'USDA Food Environment',  CAST(c.grocery_per_1k      AS FLOAT), 'Value not available in USDA source (negative codes treated as missing)'),
  ('overdose_per_100k',   'County Health Rankings', CAST(c.overdose_per_100k   AS FLOAT), 'Suppressed when deaths are too few; NOT random, biased toward small counties'),
  ('suicide_per_100k',    'County Health Rankings', CAST(c.suicide_per_100k    AS FLOAT), 'Suppressed when deaths are too few; NOT random, biased toward small counties'),
  ('homicide_per_100k',   'County Health Rankings', CAST(c.homicide_per_100k   AS FLOAT), 'Suppressed when deaths are too few; NOT random, biased toward small counties')
) AS v(variable, source, x, note)
WHERE c.in_analysis_set = 1
GROUP BY v.variable, v.source, v.note;
GO
----------------------------------------------------------
CREATE TABLE Powerbi.data_dictionary (
  column_name  VARCHAR(60)    NOT NULL PRIMARY KEY,
  description  NVARCHAR(400)  NOT NULL,
  source       NVARCHAR(100)  NOT NULL,
  unit         NVARCHAR(60)   NULL,
  notes        NVARCHAR(400)  NULL
);
GO

INSERT INTO PowerBi.data_dictionary (column_name, description, source, unit, notes) VALUES
('fips',               N'County key: 2-digit state FIPS + 3-digit county FIPS', N'Census FIPS', N'text, 5 chars', N'Always 5 characters with leading zero. Use as the relationship key.'),
('county_name',        N'County name', N'Census Gazetteer 2024', NULL, N'One county has no mapped name (old Alaska code 02261), shown as Unmapped.'),
('county_label',       N'County name with state, e.g. Autauga County, AL', N'Census Gazetteer 2024', NULL, N'Use in slicers and tooltips: county names repeat across states.'),
('state_abbr',         N'Two-letter state code', N'SVI / PLACES / CHR', NULL, NULL),
('latitude',           N'Latitude of the county internal point', N'Census Gazetteer 2024', N'degrees', N'For map visuals.'),
('longitude',          N'Longitude of the county internal point', N'Census Gazetteer 2024', N'degrees', N'For map visuals.'),
('land_area_sqmi',     N'Land area of the county', N'Census Gazetteer 2024', N'square miles', NULL),
('income_rank_p25',    N'TARGET. Mean household income rank in adulthood of children whose parents were at the 25th percentile of national income', N'Opportunity Atlas', N'rank 0-1', N'Higher = better outcomes for low-income children. Birth cohorts are older than the health data.'),
('income_rank_p25_se', N'Standard error of income_rank_p25', N'Opportunity Atlas', N'rank 0-1', N'Smaller = more reliable estimate.'),
('income_rank_p75',    N'Same outcome for children whose parents were at the 75th percentile', N'Opportunity Atlas', N'rank 0-1', N'Values outside 0-1 were set to NULL.'),
('n_kids',             N'Number of children in the sample behind the estimate', N'Opportunity Atlas', N'children', N'Counties under 100 are excluded from the analysis set.'),
('some_college_rate',  N'Share of children (parents at 25th percentile) who attended some college', N'Opportunity Atlas', N'share 0-1', N'Values outside 0-1 were set to NULL.'),
('college_rate',       N'Share of children (parents at 25th percentile) who completed college', N'Opportunity Atlas', N'share 0-1', N'Values outside 0-1 were set to NULL (some negative values in the raw file).'),
('svi_score',          N'Overall Social Vulnerability Index percentile ranking', N'CDC/ATSDR SVI 2022', N'rank 0-1', N'0 = least vulnerable, 1 = most vulnerable.'),
('life_expectancy',    N'Life expectancy at birth', N'County Health Rankings', N'years', N'Some estimates in very small counties are noisy.'),
('mental_distress_pct',N'Adults reporting frequent mental distress', N'County Health Rankings', N'percent', N'Converted from a fraction (0.12) to percent (12.0) to match PLACES.'),
('depression_pct',     N'Adults with depression, age-adjusted prevalence', N'CDC PLACES 2025', N'percent', N'Kentucky and Pennsylvania are empty in the source file.'),
('diabetes_pct',       N'Adults with diabetes, age-adjusted prevalence', N'CDC PLACES 2025', N'percent', N'Kentucky and Pennsylvania are empty in the source file.'),
('obesity_pct',        N'Adults with obesity, age-adjusted prevalence', N'CDC PLACES 2025', N'percent', N'Kentucky and Pennsylvania are empty in the source file.'),
('overdose_per_100k',  N'Drug overdose deaths', N'County Health Rankings', N'per 100,000', N'NULL = suppressed (too few deaths), NOT zero. Missingness is biased toward small counties.'),
('suicide_per_100k',   N'Suicide deaths', N'County Health Rankings', N'per 100,000', N'NULL = suppressed (too few deaths), NOT zero.'),
('homicide_per_100k',  N'Homicide deaths', N'County Health Rankings', N'per 100,000', N'NULL = suppressed (too few deaths), NOT zero. About half of counties are suppressed.'),
('fastfood_per_1k',    N'Fast-food restaurants per 1,000 residents (2020)', N'USDA Food Environment', N'per 1,000', N'Negative codes in the source (not available) were converted to NULL.'),
('grocery_per_1k',     N'Grocery stores per 1,000 residents (2020)', N'USDA Food Environment', N'per 1,000', N'Negative codes in the source (not available) were converted to NULL.'),
('opportunity_gap',    N'income_rank_p75 minus income_rank_p25: gap between children of richer and poorer parents in the same county', N'Derived', N'rank difference', N'NULL when either input is NULL.'),
('in_analysis_set',    N'1 if the county is used in the analysis', N'Derived', N'flag 0/1', N'Requires: target from at least 100 children, standard error <= 0.03, SVI and CHR data present. Use as a page-level filter.'),
('svi_quartile',       N'Quartile of svi_score within the analysis set', N'Derived', N'1-4', N'4 = highest vulnerability. NULL outside the analysis set.'),
('svi_quartile_label', N'Readable label for svi_quartile', N'Derived', NULL, N'Use in legends and slicers.'),
('opportunity_quartile',N'Quartile of income_rank_p25 within the analysis set', N'Derived', N'1-4', N'4 = highest opportunity. NULL outside the analysis set.'),
('opportunity_quartile_label', N'Readable label for opportunity_quartile', N'Derived', NULL, N'Use in legends and slicers.'),
('has_places',         N'1 if PLACES health data exists for the county', N'Derived', N'flag 0/1', N'0 for all Kentucky and Pennsylvania counties.'),
('has_usda',           N'1 if the county appears in the USDA file', N'Derived', N'flag 0/1', N'Individual USDA values can still be NULL.'),
('homicide_suppressed',N'1 if homicide rate is suppressed in the source', N'Derived', N'flag 0/1', N'Helps explain missing homicide values.');
GO
---------------------------------------------------------