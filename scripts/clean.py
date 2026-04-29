import pandas as pd
import glob
import os
import datetime
RAW = "data/raw/"
PROCESSED = "data/processed/"


disc_files = glob.glob(RAW + "DisclosureList_*.csv")
print(f"Found {len(disc_files)} DisclosureList files")
disc = pd.concat([pd.read_csv(f, low_memory=False) for f in disc_files])
print(f"Disclosures raw: {len(disc):,} rows")


chem_files = glob.glob(RAW + "FracFocusRegistry_*.csv")
print(f"Found {len(chem_files)} FracFocusRegistry files")
chem = pd.concat([pd.read_csv(f, low_memory=False) for f in chem_files])
print(f"Chemicals raw: {len(chem):,} rows")

water_files = glob.glob(RAW + "WaterSource_*.csv")
print(f"Found {len(water_files)} WaterSource files")
water = pd.concat([pd.read_csv(f, low_memory=False) for f in water_files])
print(f"Water sources raw: {len(water):,} rows")


def clean_cols(df):
    df.columns = df.columns.str.strip().str.lower()
    return df

disc  = clean_cols(disc)
chem  = clean_cols(chem)
water = clean_cols(water)
print("✓ Column names standardized")


date_cols = ["jobstartdate", "jobenddate"]

for df_name, df in [("disclosures", disc), ("chemicals", chem)]:
    for col in date_cols:
        if col in df.columns:
            df[col] = pd.to_datetime(df[col], errors="coerce")
print("✓ Dates parsed")



before = len(disc)
disc  = disc.drop_duplicates(subset=["disclosureid"])
print(f"✓ Disclosures: dropped {before - len(disc):,} duplicates")

before = len(chem)
chem  = chem.drop_duplicates(subset=["ingredientsid"])
print(f"✓ Chemicals: dropped {before - len(chem):,} duplicates")

before = len(water)
water = water.drop_duplicates(subset=["watersourceid"])
print(f"✓ Water sources: dropped {before - len(water):,} duplicates")


for df in [disc, chem, water]:
    str_cols = df.select_dtypes(include="str").columns
    for col in str_cols:
        try:
            df[col] = df[col].str.strip()
        except Exception:
            pass

disc["totalbasewatervolume"]    = pd.to_numeric(disc["totalbasewatervolume"],    errors="coerce")
disc["totalbasenonwatervolume"] = pd.to_numeric(disc["totalbasenonwatervolume"], errors="coerce")
disc["tvd"]                     = pd.to_numeric(disc["tvd"],                     errors="coerce")
chem["percenthfjob"]            = pd.to_numeric(chem["percenthfjob"],            errors="coerce")
chem["massingredient"]          = pd.to_numeric(chem["massingredient"],          errors="coerce")
print("✓ Numeric columns fixed")


chem["is_trade_secret"] = chem["claimantcompany"].notna()
trade_pct = chem["is_trade_secret"].mean() * 100
print(f"✓ Trade secret rate: {trade_pct:.1f}%")


print("\n── Null counts in disclosures ──")
print(disc.isnull().sum()[disc.isnull().sum() > 0])
print("\n── Null counts in chemicals ──")
print(chem.isnull().sum()[chem.isnull().sum() > 0])


today = datetime.datetime.today().year
disc["date_suspect"] = (
    (disc["jobstartdate"].dt.year < 1955) | 
    (disc["jobstartdate"].dt.year > today)
)
suspect_count = disc["date_suspect"].sum()
print(f"✓ Flagged {suspect_count:,} records with suspicious dates")


disc["year"]  = disc["jobstartdate"].dt.year
disc["month"] = disc["jobstartdate"].dt.month


for df in [disc, chem]:
    for col in ["jobstartdate", "jobenddate"]:
        if col in df.columns:
            df[col] = df[col].dt.strftime("%Y-%m-%d")


os.makedirs(PROCESSED, exist_ok=True)
disc.to_csv(PROCESSED  + "disclosures.csv",    index=False)
chem.to_csv(PROCESSED  + "chemicals.csv",      index=False)
water.to_csv(PROCESSED + "water_sources.csv",  index=False)
print("\n✓ All files saved to data/processed/")


print("\n══ FINAL ROW COUNTS ══")
print(f"Disclosures  : {len(disc):,}")
print(f"Chemicals    : {len(chem):,}")
print(f"Water sources: {len(water):,}")
print(f"Date range   : {disc['jobstartdate'].min()} → {disc['jobstartdate'].max()}")
print(f"States       : {disc['statename'].nunique()}")
print(f"Operators    : {disc['operatorname'].nunique()}")