# Hydraulic Fracturing Analysis

End-to-end hydraulic fracturing data analysis project using FracFocus-style disclosure, chemical, and water source data.

## Project structure

- `scripts/clean.py` cleans raw CSV extracts and writes generated files to `data/processed/`.
- `scripts/load.py` loads processed CSVs into PostgreSQL.
- `notebooks/views.sql` contains SQL views used for analysis and dashboarding.
- `notebooks/explore.ipynb` contains exploratory analysis.
- `power-BI-dashabord/report (2).pdf` is an exported dashboard/report artifact.

## Data policy

Raw and processed data files are intentionally excluded from Git because they are large generated/local artifacts. Recreate `data/processed/` by placing the raw files under `data/raw/` and running the cleaning pipeline locally.

## Database configuration

`load.py` reads the PostgreSQL connection from `DATABASE_URL`. Example:

```powershell
$env:DATABASE_URL = "postgresql://postgres@localhost:5432/fracfocus"
python scripts/load.py
```
