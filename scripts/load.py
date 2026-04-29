import os

import pandas as pd
from sqlalchemy import create_engine, text


DATABASE_URL = os.getenv(
    "DATABASE_URL",
    "postgresql://postgres@localhost:5432/fracfocus",
)
engine = create_engine(DATABASE_URL)
print("âœ“ Connected to PostgreSQL")

PROCESSED = "data/processed/"

print("Loading disclosures...")
disc  = pd.read_csv(PROCESSED + "disclosures.csv",    low_memory=False)
print(f"  {len(disc):,} rows")

print("Loading chemicals...")
chem  = pd.read_csv(PROCESSED + "chemicals.csv",      low_memory=False)
print(f"  {len(chem):,} rows")

print("Loading water sources...")
water = pd.read_csv(PROCESSED + "water_sources.csv",  low_memory=False)
print(f"  {len(water):,} rows")


print("\nWriting disclosures to PostgreSQL...")
disc.to_sql("disclosures",    engine, if_exists="replace", 
            index=False, chunksize=10000)
print("âœ“ Disclosures done")

print("Writing chemicals to PostgreSQL...")
chem.to_sql("chemicals",      engine, if_exists="replace", 
            index=False, chunksize=10000)
print("âœ“ Chemicals done")

print("Writing water_sources to PostgreSQL...")
water.to_sql("water_sources", engine, if_exists="replace", 
            index=False, chunksize=10000)
print("âœ“ Water sources done")


print("\nAdding indexes...")
with engine.connect() as conn:
    conn.execute(text("CREATE INDEX IF NOT EXISTS idx_disc_state ON disclosures(statename);"))
    conn.execute(text("CREATE INDEX IF NOT EXISTS idx_disc_year  ON disclosures(year);"))
    conn.execute(text("CREATE INDEX IF NOT EXISTS idx_disc_op    ON disclosures(operatorname);"))
    conn.execute(text("CREATE INDEX IF NOT EXISTS idx_chem_disc  ON chemicals(disclosureid);"))
    conn.execute(text("CREATE INDEX IF NOT EXISTS idx_chem_ing   ON chemicals(ingredientname);"))
    conn.execute(text("CREATE INDEX IF NOT EXISTS idx_water_disc ON water_sources(disclosureid);"))
    conn.commit()
print("âœ“ Indexes added")


print("\nVerifying...")
with engine.connect() as conn:
    d = conn.execute(text("SELECT COUNT(*) FROM disclosures")).scalar()
    c = conn.execute(text("SELECT COUNT(*) FROM chemicals")).scalar()
    w = conn.execute(text("SELECT COUNT(*) FROM water_sources")).scalar()

print(f"âœ“ Disclosures  : {d:,} rows")
print(f"âœ“ Chemicals    : {c:,} rows")
print(f"âœ“ Water sources: {w:,} rows")
print("\nâœ“ All data loaded into PostgreSQL successfully!")

