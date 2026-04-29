DROP VIEW IF EXISTS vw_suspicious_dates CASCADE;
DROP VIEW IF EXISTS vw_job_outliers CASCADE;
DROP VIEW IF EXISTS vw_transparency_by_year CASCADE;
DROP VIEW IF EXISTS vw_transparency_by_operator CASCADE;
DROP VIEW IF EXISTS vw_efficiency_analysis CASCADE;
DROP VIEW IF EXISTS vw_operator_behavior CASCADE;
DROP VIEW IF EXISTS vw_job_map CASCADE;
DROP VIEW IF EXISTS vw_jobs_by_county CASCADE;
DROP VIEW IF EXISTS vw_chemical_count_per_job CASCADE;
DROP VIEW IF EXISTS vw_purpose_distribution CASCADE;
DROP VIEW IF EXISTS vw_top_chemicals CASCADE;
DROP VIEW IF EXISTS vw_water_by_operator CASCADE;
DROP VIEW IF EXISTS vw_water_by_state CASCADE;
DROP VIEW IF EXISTS vw_top_operators CASCADE;
DROP VIEW IF EXISTS vw_jobs_by_state CASCADE;
DROP VIEW IF EXISTS vw_jobs_by_year CASCADE;
DROP VIEW IF EXISTS vw_kpi_summary CASCADE;
DROP VIEW IF EXISTS vw_chemicals_base CASCADE;
DROP VIEW IF EXISTS vw_disclosures_base CASCADE;



CREATE OR REPLACE VIEW vw_disclosures_base AS
SELECT
    disclosureid,
    CAST(jobstartdate AS DATE) AS jobstartdate,
    CAST(jobenddate AS DATE) AS jobenddate,
    EXTRACT(YEAR FROM CAST(jobstartdate AS DATE))::INT AS year,
    EXTRACT(MONTH FROM CAST(jobstartdate AS DATE))::INT AS month,
    apinumber,
    statename,
    countyname,
    operatorname,
    wellname,
    latitude,
    longitude,
    projection,
    tvd,
    totalbasewatervolume,
    totalbasenonwatervolume,
    ffversion,
    federalwell,
    indianwell,
    date_suspect
FROM disclosures
WHERE jobstartdate IS NOT NULL
  AND TRIM(jobstartdate) <> ''
  AND EXTRACT(YEAR FROM CAST(jobstartdate AS DATE))::INT BETWEEN 2011 AND 2026;

CREATE OR REPLACE VIEW vw_chemicals_base AS
SELECT
    disclosureid,
    CAST(jobstartdate AS DATE) AS jobstartdate,
    CAST(jobenddate AS DATE) AS jobenddate,
    EXTRACT(YEAR FROM CAST(jobstartdate AS DATE))::INT AS year,
    EXTRACT(MONTH FROM CAST(jobstartdate AS DATE))::INT AS month,
    statename,
    countyname,
    operatorname,
    tradename,
    supplier,
    purpose,
    ingredientsid,
    casnumber,
    ingredientname,
    ingredientcommonname,
    percenthighadditive,
    percenthfjob,
    ingredientcomment,
    ingredientmsds,
    massingredient,
    claimantcompany,
    is_trade_secret
FROM chemicals
WHERE jobstartdate IS NOT NULL
  AND TRIM(jobstartdate) <> ''
  AND EXTRACT(YEAR FROM CAST(jobstartdate AS DATE))::INT BETWEEN 2011 AND 2026;



CREATE OR REPLACE VIEW vw_kpi_summary AS
SELECT
    COUNT(*) AS total_jobs,
    COUNT(DISTINCT operatorname) AS total_operators,
    COUNT(DISTINCT statename) AS total_states,
    SUM(totalbasewatervolume) AS total_water_used,
    AVG(totalbasewatervolume) AS avg_water_per_job
FROM vw_disclosures_base;

CREATE OR REPLACE VIEW vw_jobs_by_year AS
SELECT
    year,
    COUNT(*) AS total_jobs
FROM vw_disclosures_base
GROUP BY year
ORDER BY year;

CREATE OR REPLACE VIEW vw_jobs_by_state AS
SELECT
    statename,
    COUNT(*) AS total_jobs
FROM vw_disclosures_base
WHERE statename IS NOT NULL
GROUP BY statename
ORDER BY total_jobs DESC;

CREATE OR REPLACE VIEW vw_top_operators AS
SELECT
    operatorname,
    COUNT(*) AS total_jobs
FROM vw_disclosures_base
WHERE operatorname IS NOT NULL
GROUP BY operatorname
ORDER BY total_jobs DESC;

CREATE OR REPLACE VIEW vw_water_by_state AS
SELECT
    statename,
    SUM(totalbasewatervolume) AS total_water_used,
    AVG(totalbasewatervolume) AS avg_water_per_job
FROM vw_disclosures_base
WHERE statename IS NOT NULL
GROUP BY statename
ORDER BY total_water_used DESC;

CREATE OR REPLACE VIEW vw_water_by_operator AS
SELECT
    operatorname,
    SUM(totalbasewatervolume) AS total_water_used,
    AVG(totalbasewatervolume) AS avg_water_per_job
FROM vw_disclosures_base
WHERE operatorname IS NOT NULL
GROUP BY operatorname
ORDER BY total_water_used DESC;

CREATE OR REPLACE VIEW vw_top_chemicals AS
SELECT
    ingredientname,
    COUNT(*) AS usage_count
FROM vw_chemicals_base
WHERE ingredientname IS NOT NULL
  AND TRIM(ingredientname) <> ''
GROUP BY ingredientname
ORDER BY usage_count DESC;

CREATE OR REPLACE VIEW vw_purpose_distribution AS
SELECT
    purpose,
    COUNT(*) AS usage_count
FROM vw_chemicals_base
WHERE purpose IS NOT NULL
  AND TRIM(purpose) <> ''
GROUP BY purpose
ORDER BY usage_count DESC;

CREATE OR REPLACE VIEW vw_chemical_count_per_job AS
SELECT
    disclosureid,
    COUNT(*) AS chemical_count
FROM vw_chemicals_base
GROUP BY disclosureid;

CREATE OR REPLACE VIEW vw_jobs_by_county AS
SELECT
    statename,
    countyname,
    COUNT(*) AS total_jobs
FROM vw_disclosures_base
WHERE statename IS NOT NULL
  AND countyname IS NOT NULL
  AND TRIM(countyname) <> ''
GROUP BY statename, countyname
ORDER BY total_jobs DESC;

CREATE OR REPLACE VIEW vw_job_map AS
SELECT
    disclosureid,
    year,
    statename,
    countyname,
    operatorname,
    wellname,
    latitude,
    longitude,
    totalbasewatervolume
FROM vw_disclosures_base
WHERE latitude IS NOT NULL
  AND longitude IS NOT NULL;


CREATE OR REPLACE VIEW vw_operator_behavior AS
SELECT
    d.operatorname,
    COUNT(DISTINCT d.disclosureid) AS total_jobs,
    AVG(COALESCE(c.chemical_count, 0)) AS avg_chemicals_per_job,
    AVG(d.totalbasewatervolume) AS avg_water_per_job
FROM vw_disclosures_base d
LEFT JOIN vw_chemical_count_per_job c
    ON d.disclosureid = c.disclosureid
WHERE d.operatorname IS NOT NULL
GROUP BY d.operatorname
ORDER BY total_jobs DESC;

CREATE OR REPLACE VIEW vw_efficiency_analysis AS
SELECT
    d.disclosureid,
    d.year,
    d.operatorname,
    d.statename,
    d.tvd,
    d.totalbasewatervolume,
    COALESCE(c.chemical_count, 0) AS chemical_count
FROM vw_disclosures_base d
LEFT JOIN vw_chemical_count_per_job c
    ON d.disclosureid = c.disclosureid;

CREATE OR REPLACE VIEW vw_transparency_by_operator AS
SELECT
    operatorname,
    COUNT(*) AS total_chemical_records,
    SUM(CASE WHEN casnumber IS NULL OR TRIM(casnumber) = '' THEN 1 ELSE 0 END) AS missing_cas_records,
    AVG(CASE WHEN is_trade_secret THEN 1.0 ELSE 0.0 END) * 100 AS trade_secret_pct
FROM vw_chemicals_base
WHERE operatorname IS NOT NULL
GROUP BY operatorname
ORDER BY trade_secret_pct DESC;

CREATE OR REPLACE VIEW vw_transparency_by_year AS
SELECT
    year,
    AVG(CASE WHEN is_trade_secret THEN 1.0 ELSE 0.0 END) * 100 AS trade_secret_pct,
    AVG(CASE WHEN casnumber IS NULL OR TRIM(casnumber) = '' THEN 1.0 ELSE 0.0 END) * 100 AS missing_cas_pct
FROM vw_chemicals_base
GROUP BY year
ORDER BY year;

CREATE OR REPLACE VIEW vw_job_outliers AS
SELECT
    d.disclosureid,
    d.year,
    d.operatorname,
    d.statename,
    d.countyname,
    d.totalbasewatervolume,
    d.tvd,
    d.date_suspect,
    COALESCE(c.chemical_count, 0) AS chemical_count
FROM vw_disclosures_base d
LEFT JOIN vw_chemical_count_per_job c
    ON d.disclosureid = c.disclosureid;

CREATE OR REPLACE VIEW vw_suspicious_dates AS
SELECT
    disclosureid,
    jobstartdate,
    year,
    operatorname,
    statename,
    countyname,
    date_suspect
FROM vw_disclosures_base
WHERE date_suspect = TRUE;

CREATE OR REPLACE VIEW vw_location_clean AS
SELECT
    disclosureid,
    operatorname,
    statename,
    countyname,
    latitude,
    longitude,
    totalbasewatervolume
FROM vw_disclosures_base
WHERE latitude IS NOT NULL
  AND longitude IS NOT NULL
  AND latitude BETWEEN 15 AND 75
  AND longitude BETWEEN -180 AND -60
  AND totalbasewatervolume IS NOT NULL
  AND totalbasewatervolume > 0;

CREATE OR REPLACE VIEW vw_depth_water_clean AS
SELECT
    disclosureid,
    operatorname,
    statename,
    tvd,
    totalbasewatervolume
FROM vw_disclosures_base
WHERE tvd IS NOT NULL
  AND totalbasewatervolume IS NOT NULL
  AND tvd > 0
  AND totalbasewatervolume > 0
  AND tvd < 50000
  AND totalbasewatervolume < 100000000;

CREATE OR REPLACE VIEW vw_job_duration AS
SELECT
    disclosureid,
    operatorname,
    statename,
    jobstartdate,
    jobenddate,
    (jobenddate - jobstartdate) AS duration_days
FROM vw_disclosures_base
WHERE jobenddate IS NOT NULL;

SELECT * FROM vw_jobs_by_year;
SELECT * FROM vw_jobs_by_state LIMIT 10;
SELECT * FROM vw_jobs_by_state LIMIT 10;
SELECT * FROM vw_transparency_by_year;
SELECT * FROM vw_suspicious_dates;