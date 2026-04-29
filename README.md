# Hydraulic Fracturing Analysis

End-to-end data analysis project for hydraulic fracturing disclosure data. The project cleans raw FracFocus-style CSV extracts, loads the processed tables into PostgreSQL, creates SQL analysis views, and uses those views as the data model for a Power BI dashboard.

## Project Overview

This analysis focuses on hydraulic fracturing jobs, chemical usage, operator behavior, water use, disclosure quality, and possible data quality issues such as suspicious job dates. The workflow is designed so large raw and processed data files stay local, while the reproducible code, SQL, notebook, and dashboard export can be versioned safely.

## Repository Structure

- `scripts/clean.py` cleans raw CSV files and writes generated outputs to `data/processed/`.
- `scripts/load.py` loads processed CSV files into PostgreSQL tables.
- `notebooks/views.sql` creates SQL views used for analysis and Power BI reporting.
- `notebooks/explore.ipynb` contains exploratory analysis.
- `power-BI-dashabord/report (2).pdf` is an exported Power BI dashboard/report preview.

## Data Policy

Raw and processed data are intentionally excluded from Git because the files are large and generated locally.

Expected local folders:

```text
data/
  raw/
  processed/
```

Place the raw source CSV files in `data/raw/`. After running the cleaning script, processed files will be created in `data/processed/`.

## Setup

Create and activate a Python environment:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

Install the Python packages used by the pipeline:

```powershell
pip install pandas sqlalchemy psycopg2-binary
```

Create a PostgreSQL database named `fracfocus`:

```sql
CREATE DATABASE fracfocus;
```

Set the database connection string. Do not hardcode database passwords in the repository.

```powershell
$env:DATABASE_URL = "postgresql://postgres@localhost:5432/fracfocus"
```

If your local PostgreSQL user requires a password, set it only in your local terminal or `.env` file, not in Git:

```powershell
$env:DATABASE_URL = "postgresql://postgres:YOUR_PASSWORD@localhost:5432/fracfocus"
```

## Run the Pipeline

Clean the raw data:

```powershell
python scripts/clean.py
```

Load the processed files into PostgreSQL:

```powershell
python scripts/load.py
```

Create the analysis views in PostgreSQL:

```powershell
psql -d fracfocus -f notebooks/views.sql
```

The SQL file creates views for yearly job counts, state and operator summaries, water usage, top chemicals, chemical transparency, suspicious dates, location quality, and dashboard-ready KPI tables.

## Power BI Dashboard Setup

Open Power BI Desktop and connect to PostgreSQL:

1. Select **Get Data**.
2. Choose **PostgreSQL database**.
3. Enter your server, usually `localhost`.
4. Enter the database name: `fracfocus`.
5. Use Import mode for faster dashboard interaction, or DirectQuery if you want the report to query PostgreSQL live.
6. Select the `vw_*` views created by `notebooks/views.sql`.
7. Load the views and build visuals from the dashboard-ready tables.

Recommended Power BI views to load:

- `vw_kpi_summary`
- `vw_jobs_by_year`
- `vw_jobs_by_state`
- `vw_top_operators`
- `vw_water_by_state`
- `vw_water_by_operator`
- `vw_top_chemicals`
- `vw_transparency_by_year`
- `vw_transparency_by_operator`
- `vw_suspicious_dates`
- `vw_job_map`
- `vw_location_clean`
- `vw_depth_water_clean`

If Power BI cannot connect to PostgreSQL, install the PostgreSQL connector driver recommended by Power BI, restart Power BI Desktop, and try the connection again.

## Notes

- `data/raw/`, `data/processed/`, `.venv/`, and `.env` files are ignored by Git.
- Keep credentials in local environment variables only.
- The committed PDF is a static dashboard export. The live editable Power BI file is not included in this repository.
