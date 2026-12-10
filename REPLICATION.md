# Replication notes

Pelz, S., Ganti, G., Pachauri, S., Rogelj, J. and Riahi, K. (2025). Entry points for assessing 'fair shares' in national mitigation contributions. *Environmental Research Letters* 20(2), 024012. https://doi.org/10.1088/1748-9326/ada45f

The repository has been audited and updated since publication. The following minor changes were identified.

The archive was rerun against the published article and its journal supplement (the "Case study detail" document). The paper's case study allocates a 1.5 °C remaining carbon budget to the European Union and other regions. The deposited figure code redraws Supplementary Figure 1 exactly from the deposited allocation tables. The allocation tables were also rebuilt from the raw Global Carbon Project, World Bank and population inputs, using the authors' allocation scripts kept outside the deposit; they match the deposited tables to floating-point precision. The allocations in Table 2 and the supplement, the 852 GtCO2 of 1990–2019 emissions and the 1170 GtCO2 total were recomputed from the data. The 247, 117 and 46 GtCO2 inputs are typed into the code and are not computed from data in the archive (item 4).

## Changes to results

**1. Table 2 and the supplement: the allocation uses population for 1990–2019 only, where the paper describes 1990–2050. The values below use 1990–2050 population.**

Table 2 and Supplementary Equations (1) and (2) describe an equal cumulative per capita allocation over 1990–2050, with SSP2 population projections for 2020–2050. The code builds its data only for 1990–2019 and does not load SSP2 projections, so the population weights are 1990–2019 sums.

The 1990–2050 run adds 2020–2050 population and changes nothing else. It rests on these choices:
- the IIASA-WiC SSP2 population projection (model "IIASA-WiC POP", scenario SSP2_v9_130115), from the SSP database file of 12 June 2013;
- linear interpolation from each country's 2019 historical value to the SSP2 points for 2025 to 2050;
- for the rest-of-world group, its 2019 historical level carried forward at the growth of the summed SSP2 population of the SSP countries outside the analysis set.

The capability adjustment still uses cumulative GDP over cumulative population for 1990–2019, as the paper describes. The 247, 117, 46, 852 and 1170 GtCO2 quantities are unchanged.

| Value | Published | 1990–2050 population |
| --- | --- | --- |
| Table 2, ECPC1990, 1990 | 77.5 GtCO2-FFI | 69.1 GtCO2-FFI |
| Table 2, ECPC1990, 2023 | -35.7 GtCO2-FFI | -44.0 GtCO2-FFI |
| Table 2, CPC1990adjCAP, 1990 | 27.1 GtCO2-FFI | 23.1 GtCO2-FFI |
| Table 2, CPC1990adjCAP, 2023 | -86.1 GtCO2-FFI | -90.0 GtCO2-FFI |
| Supplement text, EU27, 2023, ECPC1990 | -35.7 GtCO2-FFI | -44.0 GtCO2-FFI |
| Supplement text, AFR, 2023, ECPC1990 | 82.5 GtCO2-FFI | 105.2 GtCO2-FFI |

Supplementary Figure 1 changes in all three panels. Panel B, beginning of 2023, in GtCO2-FFI (published → 1990–2050 population):

| Region | ECPC1990 | CPC1990adjCAP |
| --- | --- | --- |
| NAM | -142.4 → -143.4 | -186.9 → -187.6 |
| EU27 | -35.7 → -44.0 | -86.1 → -90.0 |
| FSU | -33.1 → -39.8 | -42.0 → -48.2 |
| PAO | -26.2 → -29.7 | -46.4 → -47.5 |
| MEA | -8.6 → -6.1 | -14.9 → -15.0 |
| OWEU | -3.1 → -3.8 | -17.5 → -18.0 |
| EEU | 0.4 → 0.4 | 0.4 → 0.3 |
| CPA | 26.2 → -1.7 | -6.0 → -35.4 |
| PAS | 34.7 → 33.4 | 29.5 → 26.7 |
| LAM | 45.9 → 45.1 | 15.1 → 13.0 |
| ROW | 59.9 → 74.4 | 41.0 → 49.9 |
| AFR | 82.5 → 105.2 | 153.8 → 188.2 |
| SAS | 211.0 → 221.5 | 371.4 → 374.9 |

Under ECPC1990, four countries change sign:
- China, from 12.9 to -14.6 GtCO2-FFI. This is the CPA sign change in panel B.
- Lithuania (0.09 to -0.02), Portugal (0.04 to -0.15) and Romania (0.48 to -0.19), all within 0.5 GtCO2-FFI of zero and all shown in panel C.

No country changes sign under CPC1990adjCAP. The main text does not discuss China or any region other than the EU.

The EU27 allocation remaining in 2023 is negative under both approaches, as published, which is the outcome the Conclusion states. Regions whose population grows faster after 2019 gain (Africa, South Asia, the rest of the world). The EU, China and the former Soviet Union lose.

The 1990–2050 values depend on how SSP2 is joined to the historical series. Using SSP2 levels directly from 2020 gives -43.9 (ECPC1990) and -90.0 (CPC1990adjCAP) for the EU27 in 2023.

Both versions are in `Manuscript/Tables/` and `Manuscript/Figures/` (files ending `_as_published` and `_updated`), written by `Code/05_make_population_window_versions.R`; the sensitivity run is `Code/checks/population_window_splice_ssp2020.R`.

## Text and labels

**2. Table 2 and Supplement: population source.** Historical population is labelled "UN". The code reads Our World in Data's "Population (historical estimates)" series (`population.csv`), which combines UN World Population Prospects with other sources.

**3. Supplement, Equations (1) and (2):** the equations subtract national emissions to the year p - 1 (2019), giving a budget from 2020. The text, Table 2 and the code subtract emissions to 2022 and report budgets from 2023.

**4. Source of the international bunker deduction.** The paper describes the 46 GtCO2 deduction as the median of the IPCC AR6 C1 scenarios. The value was provided by Zebedee Nicholls (personal communication) from SSP1-1.9 and SSP1-2.6, as the comment in `Code/02_allocate_country_budgets.R` says.

The value is typed into the code, not computed, and no public table gives it. The nearest public values for 2020–2050 are:
- 29.2 GtCO2 (SSP1-1.9) and 49.9 GtCO2 (SSP1-2.6), mean 39.5, from the CMIP6 marker emissions in RCMIP v5.1.0 (`Code/checks/bunkers_ssp1_rcmip.py`);
- in the public AR6 Scenarios Database, where only 7 of the 97 C1 scenarios report world aviation and maritime CO2, a median of 42.9 GtCO2 with all aviation counted, or 31.9 GtCO2 with 60% of aviation counted as international (`Code/checks/ar6_c1_bunkers.py`).

No result changes. The 117 GtCO2 of 2020–2022 emissions and the 247 GtCO2 budget are also typed in, from Lamboll et al. (2023).

## Notes on method

- **GDP in current prices.** The capability adjustment sums World Bank GDP in current US dollars (indicator NY.GDP.MKTP.CD) over 1990–2019. Summing nominal values gives later years more weight than a constant-price series would. The paper says "GDP MER" without naming the price basis.
- **Country set.** The analysis covers 115 countries plus a rest-of-world group. A country is included only if it has complete population, GDP, fossil CO2, consumption CO2 and land-use CO2 data, so the land-use series affect which countries are included, although land-use emissions are excluded from the budget. The excluded countries are listed in `Data/processed/1_iso3cmiss.csv`.
- **Unused columns in the deposited table.** The deposited country table includes `epc_pp2015_*` columns. In the code that produced them, the 2015 population is taken from 2016. The paper does not use these columns.
- **Supplementary Table S1** lists only the countries in the analysis set for each region. The figure's regions follow it exactly; they are subsets of the R11 regions named in `Data/raw/countrygroups/R11.yaml`.

## Changes made to run the archive

These fix the software environment or add the steps the deposit leaves out. No analysis logic was changed.

- `geomtextpath` 0.1.3 does not run with `textshaping` 0.4.0 or later ("Column `x_midpoint` doesn't exist"). Version 0.1.4 is used.
- The allocation scripts (`Code/01_prepare_allocation_data.R` to `Code/03_aggregate_region_budgets.R`) and their raw inputs (`Data/raw/`, 3.6 MB) come from the authors' working folder; the public deposit has only their output tables. With them, `Rscript run_all.R` rebuilds both deposited tables from raw data (largest difference 2.5e-13 GtCO2) and the figure byte for byte. `5_use_region.R` (now `Code/03_aggregate_region_budgets.R`) wrote to `output/` in lower case, which works only on a case-insensitive file system; it now writes to `Data/processed/`.
- The historical population file (Our World in Data, downloaded June 2023) is not redistributed. `Code/00_download_inputs.py` downloads the matching dated release from the Our World in Data catalog (2023-03-31) and writes it in the same layout. For 1990 to 2019 it is identical for every country except Vatican and Netherlands Antilles, which the release covers for fewer years. Every intermediate file and both tables are byte-identical to those built from the June 2023 file.
- `run_all.R` creates `Data/processed/`, `Manuscript/Figures/` and `Manuscript/Tables/` when they are absent, so a fresh clone runs end to end.
- Package versions are recorded in `renv.lock` (R 4.2.3).
