"""Step 00: downloads the historical population series and writes Data/raw/population.csv.

Reads:  the Our World in Data catalog release grapher/demography/2023-03-31/population (feather),
        Data/raw/countrygroups/owid_entity_codes.csv.
Writes: Data/raw/population.csv (the download is kept in Data/raw/_download/). Not tracked.
Paper:  input to step 01 (population weights of Table 2 and Supplementary Figure 1).

The allocation used Our World in Data's "Population (historical estimates)" as downloaded in
June 2023. That file is not redistributed here. Our World in Data's live download has since moved
to newer UN data, so this script fetches the dated release that matches it (column
`population_historical`). For 1990-2019 (the years the allocation reads) it is identical to the
June 2023 file for every country and year except Vatican and Netherlands Antilles, which the
2023-03-31 release covers for fewer years. Neither changes a published value.
The output has the layout of the June 2023 file: Entity, Code, Year,
"Population (historical estimates)".

Run from the repository root:
    uv run --no-project --with pandas==3.1.2 --with pyarrow==26.0.1 python Code/00_download_inputs.py
run_all.R calls this when the file is absent. Both the download and the output are checked by MD5;
a mismatch stops the run.
"""

import hashlib
import sys
import urllib.request
from pathlib import Path

import pandas as pd

URL = "https://catalog.ourworldindata.org/grapher/demography/2023-03-31/population/population.feather"
FEATHER_MD5 = "a827dfcd060cc4f4ccd0338b536ad109"
OUTPUT_MD5 = "3bb6dbd93ad149e24759ff408b8c2ba3"

ROOT = Path(__file__).resolve().parents[1]
EQUITY = ROOT / "Data" / "raw"
CACHE = EQUITY / "_download"
FEATHER = CACHE / "owid_population_2023-03-31.feather"
OUT = EQUITY / "population.csv"
CODES = EQUITY / "countrygroups" / "owid_entity_codes.csv"


def md5(path: Path) -> str:
    return hashlib.md5(path.read_bytes()).hexdigest()


def main() -> int:
    CACHE.mkdir(parents=True, exist_ok=True)
    if not FEATHER.exists():
        print(f"Downloading {URL}")
        req = urllib.request.Request(URL, headers={"User-Agent": "replication-archive"})
        with urllib.request.urlopen(req, timeout=120) as r:
            FEATHER.write_bytes(r.read())
    got = md5(FEATHER)
    if got != FEATHER_MD5:
        print(f"MD5 of {FEATHER.name} is {got}, expected {FEATHER_MD5}. The catalog file has changed; stopping.",
              file=sys.stderr)
        return 1

    d = pd.read_feather(FEATHER)
    d["country"] = d["country"].astype(str)
    d = d[d["population_historical"].notna()]
    codes = pd.read_csv(CODES)
    out = (d.merge(codes, on="country", how="left")
            .rename(columns={"country": "Entity", "year": "Year",
                             "population_historical": "Population (historical estimates)"}))
    out["Population (historical estimates)"] = out["Population (historical estimates)"].round().astype("int64")
    out = out[["Entity", "Code", "Year", "Population (historical estimates)"]].sort_values(["Entity", "Year"])
    out.to_csv(OUT, index=False, lineterminator="\n")

    got = md5(OUT)
    if OUTPUT_MD5 is not None and got != OUTPUT_MD5:
        print(f"MD5 of {OUT.name} is {got}, expected {OUTPUT_MD5}; stopping.", file=sys.stderr)
        return 1
    print(f"Wrote {OUT.relative_to(ROOT.parent)} ({len(out)} rows, md5 {got})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
