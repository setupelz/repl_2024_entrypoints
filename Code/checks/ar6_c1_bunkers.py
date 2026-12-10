"""Check: median international bunker CO2 across AR6 C1 scenarios (REPLICATION.md item 4).

Reads:  the public AR6 Scenarios Database through pyam (no file). Not run by run_all.R.
Writes: Data/processed/checks/ar6_c1_bunkers_by_scenario.csv (per-scenario sums only).
Paper:  tests the 46 GtCO2 bunker deduction typed into Code/02_allocate_country_budgets.R.


The paper (Table 2; SI) subtracts "projected median international bunker
emissions from 2020 under C1 scenarios from IPCC AR6 (46 GtCO2)". The archive
types 46 into Code/02_allocate_country_budgets.R. This script tries to recompute it
from the public AR6 Scenarios Database (IIASA platform "ar6-public", read
anonymously through pyam), World region, C1 category.

AR6 has no single international-bunker variable for most models. Two
readings are reported:
  A. Aviation + Maritime, as reported (includes domestic aviation; upper bound)
  B. 0.6 x Aviation + Maritime (international share of aviation as in the
     fair-shares library's AR6 bunker definition)
Each is summed over 2020-2050 (annual linear interpolation, both ends
included) and over 2020-2100, and the median across C1 scenarios is printed.

Run: <python 3.12 with pyam-iamc 3.2.0, ixmp4 0.14.0, sqlalchemy 2.0.36> -I Code/checks/ar6_c1_bunkers.py
Data: AR6 Scenarios Database v1.1, doi:10.5281/zenodo.5886911 (AR6 database
licence; the time series themselves are not written to the archive).
"""

from pathlib import Path

import numpy as np
import pandas as pd
import pyam

ROOT = Path(__file__).resolve().parents[2]
AV = "Emissions|CO2|Energy|Demand|Transportation|Aviation"
MA = "Emissions|CO2|Energy|Demand|Transportation|Maritime"

conn = pyam.iiasa.Connection("ar6-public")
meta = conn.meta(default_only=True)
cat_col = next(c for c in ("Category", "category") if c in meta.columns)
c1 = meta[meta[cat_col] == "C1"].reset_index()[["model", "scenario"]]
print(f"AR6 meta rows: {len(meta)}; C1 scenarios: {len(c1)}")

df = pyam.read_iiasa("ar6-public", variable=[AV, MA], region="World", meta=False)
data = df.timeseries().reset_index()
data = data.merge(c1, on=["model", "scenario"])
years = [c for c in data.columns if isinstance(c, (int, np.integer))]


def cumulative(row, start, end):
    s = row[years].astype(float).dropna()
    if s.empty or s.index.min() > start or s.index.max() < end:
        return np.nan
    grid = np.arange(start, end + 1)
    return np.interp(grid, s.index.astype(float), s.values).sum() / 1e3  # Mt -> Gt


out = []
for (m, sc), g in data.groupby(["model", "scenario"]):
    rows = {v: g[g["variable"] == v].iloc[0] for v in (AV, MA) if (g["variable"] == v).any()}
    if len(rows) < 2:
        continue
    rec = {"model": m, "scenario": sc}
    for start, end in ((2020, 2050), (2020, 2100)):
        av, ma = cumulative(rows[AV], start, end), cumulative(rows[MA], start, end)
        rec[f"A_av_plus_ma_{start}_{end}"] = av + ma
        rec[f"B_0.6av_plus_ma_{start}_{end}"] = 0.6 * av + ma
    out.append(rec)

res = pd.DataFrame(out)
(ROOT / "Data" / "processed" / "checks").mkdir(parents=True, exist_ok=True)
res.to_csv(ROOT / "Data" / "processed" / "checks" / "ar6_c1_bunkers_by_scenario.csv", index=False)
print(f"C1 scenarios reporting both variables: {len(res)}")
for col in res.columns[2:]:
    v = res[col].dropna()
    print(f"{col}: n={len(v)} median={v.median():.1f} GtCO2 (range {v.min():.1f} to {v.max():.1f})")
