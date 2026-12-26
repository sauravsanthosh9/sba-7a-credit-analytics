import os
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

import pandas as pd
from sqlalchemy import create_engine
from dotenv import load_dotenv

# 1. Load database credentials from .env
load_dotenv()
user = os.getenv("POSTGRES_USER")
password = os.getenv("POSTGRES_PASSWORD")
db = os.getenv("POSTGRES_DB")

engine = create_engine(f"postgresql://{user}:{password}@localhost:5432/{db}")


# 2. Resolve quarterly snapshot path dynamically (optional CLI arg: asof_YYMMDD)
raw_dir = Path("data/raw")
if len(sys.argv) > 1:
    asof_code = sys.argv[1]
    csv_path = raw_dir / f"FOIA_7a_FY2020_Present_asof_{asof_code}.csv"
    if not csv_path.exists():
        raise FileNotFoundError(f"Snapshot not found: {csv_path}")
else:
    matches = sorted(raw_dir.glob("FOIA_7a_*_asof_*.csv"))
    if not matches:
        raise FileNotFoundError(f"No SBA 7(a) FOIA CSV found in {raw_dir}")
    csv_path = matches[-1] # Picks the latest quarterly snapshot


table_name = "raw_sba_7a"
ingestion_ts = datetime.now(timezone.utc)

# 3. Read in chunks as raw text (dtype=str) so leading zeros and messy columns load safely, and stamp with ingestion_timestamp
print(f"Starting ingestion from {csv_path}(timestamp: {ingestion_ts.isoformat()})...")
start_time = time.time()

chunks = pd.read_csv(csv_path, chunksize=50000, dtype=str)

total_rows = 0
for i, chunk in enumerate(chunks):
    chunk["ingestion_timestamp"] = ingestion_ts
    mode = "replace" if i == 0 else "append"
    chunk.to_sql(name=table_name, con=engine, if_exists=mode, index=False)
    total_rows += len(chunk)
    print(f"Loaded chunk {i + 1} ({total_rows:,} rows so far)...")

elapsed = time.time() - start_time
print(f"Done! Loaded {total_rows:,} rows into '{table_name}' in {elapsed:.1f} seconds.")