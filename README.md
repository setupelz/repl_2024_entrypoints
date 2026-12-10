# Entry points for assessing 'fair shares' in national mitigation contributions

[![paper](https://img.shields.io/badge/paper-10.1088%2F1748--9326%2Fada45f-1f6feb)](https://doi.org/10.1088/1748-9326/ada45f) [![Zenodo](https://zenodo.org/badge/862120956.svg)](https://zenodo.org/badge/latestdoi/862120956) [![licence](https://img.shields.io/badge/licence-MIT-8a8f98)](LICENSE)

- Paper: https://doi.org/10.1088/1748-9326/ada45f
- Archive of record: https://doi.org/10.5281/zenodo.22686916 (concept DOI; every release is archived on Zenodo)
- Summary page: https://setupelz.com/work/fair-shares-entry-points.html
- Replication notes: [REPLICATION.md](REPLICATION.md)

Replication archive for:

> Pelz, S., Ganti, G., Pachauri, S., Rogelj, J. and Riahi, K. (2025). Entry
> points for assessing 'fair shares' in national mitigation contributions.
> *Environmental Research Letters* 20(2), 024012.
> https://doi.org/10.1088/1748-9326/ada45f

The archive computes the country allocations of the European Union case study (Table 2 and the
Supplementary Information) from raw inputs and draws Supplementary Figure 1.

## Data access

- Ship in this repository: Global Carbon Budget 2023 national emissions, World Bank WDI GDP, the
  SSP2 population extract (193 countries) and the region mappings, all in `Data/raw/`.
- Downloaded by the pipeline: historical population from Our World in Data (not redistributed;
  see Inputs).
- Nothing is on request.

## Requirements

- R 4.2.3. Package versions are pinned in `renv.lock`: `Rscript -e 'renv::restore()'`.
- [uv](https://docs.astral.sh/uv/), for the one-off population download (Python with pandas
  3.1.2 and pyarrow 26.0.1, fetched by uv).

## Run

```bash
git clone https://github.com/setupelz/repl_2024_entrypoints
cd repl_2024_entrypoints
Rscript -e 'renv::restore()'
Rscript run_all.R        # about 30 seconds after the first download
```

`run_all.R` runs the steps below in order, each in its own process, and writes a log per step to
`logs/`:

0. `Code/00_download_inputs.py`, only if `Data/raw/population.csv` is absent: downloads the
   population series and checks both the download and the written file by MD5.
1. `Code/01_prepare_allocation_data.R` builds the 1990-2019 country panel and the allocation
   shares (`Data/processed/0_...csv` to `4_...csv`).
2. `Code/03_aggregate_region_budgets.R` runs `Code/02_allocate_country_budgets.R` (country
   allocations) and sums them to the EU27.
3. `Code/04_make_figS1.R` draws Supplementary Figure 1.
4. `Code/05_make_population_window_versions.R` writes Table 2 and Supplementary Figure 1 as
   published and updated.

The budget quantities are typed into `Code/02_allocate_country_budgets.R`: 247 GtCO2 from 2023
for 1.5 °C at 50% (Lamboll et al. 2023), 117 GtCO2 of 2020-2022 emissions, and 46 GtCO2 of
international bunker emissions to 2050, see REPLICATION.md. The 46 GtCO2 was provided by Zebedee
Nicholls (personal communication), from SSP1-1.9 and SSP1-2.6, as the code comment says; the
paper describes it as the median across IPCC AR6 C1 scenarios. No public table gives 46. The
nearest public values for 2020-2050 are 29.2 GtCO2 (SSP1-1.9) and 49.9 GtCO2 (SSP1-2.6), mean
39.5, from the CMIP6 marker scenarios in RCMIP v5.1.0 (`Code/checks/bunkers_ssp1_rcmip.py`), and
a median of 42.9 GtCO2 (all aviation) or 31.9 (60% of aviation counted as international) over
the 7 of 97 AR6 C1 scenarios that report world aviation and maritime CO2
(`Code/checks/ar6_c1_bunkers.py`).

## Script-to-output table

Files ending `_as_published` reproduce the published paper; files ending `_updated` use
population for 1990-2050, as the paper describes (REPLICATION.md, item 1).

| Script | Output | Paper |
| --- | --- | --- |
| `Code/00_download_inputs.py` | `Data/raw/population.csv` (not tracked) | input |
| `Code/01_prepare_allocation_data.R` | `Data/processed/0_...csv` to `4_...csv` (not tracked, except `1_iso3cmiss.csv`, the countries without complete data) | intermediates; the 852 GtCO2 of 1990-2019 emissions; the country set (REPLICATION.md) |
| `Code/02_allocate_country_budgets.R` | `Data/processed/rcb_lamboll_1.5p50_allcountry_gt_co2ffi_terr_yearend.csv`, `..._co2ffi_yearend.csv` | country allocations, start-of-1990 and start-of-2023 values |
| `Code/03_aggregate_region_budgets.R` | `Data/processed/region_rcb_eu27_1.5p50_lamboll_ffi.csv` | Table 2, EU27 values (77.5, -35.7, 27.1, -86.1) |
| `Code/04_make_figS1.R` | `Manuscript/Figures/figS1_eu_case_study_as_published.png` | Supplementary Figure 1 (A to C); SI text values -35.7 (EU27) and 82.5 (AFR) |
| `Code/05_make_population_window_versions.R` | `Manuscript/Tables/table2_region_budgets_as_published.csv`, `_updated.csv` | Table 2 and the SI text values, all regions, start of 1990 and start of 2023 |
| `Code/05_make_population_window_versions.R` | `Manuscript/Figures/figS1_eu_case_study_as_published.png`, `_updated.png` | Supplementary Figure 1 |
| `Code/05_make_population_window_versions.R` | `Data/processed/rcb_lamboll_1.5p50_allcountry_gt_co2ffi_terr_yearend_as_published.csv`, `_updated.csv` | country values behind both figure versions |
| no script; shipped as in the v1.0.0 deposit | `Manuscript/Tables/tableS1_regions.csv` | Supplementary Table S1 (regions and their countries) |
| `Code/checks/population_window_splice_ssp2020.R` (not in `run_all.R`) | `Data/processed/checks/splice_ssp2020/` | sensitivity of the updated values to the population splice |
| `Code/checks/ar6_c1_bunkers.py` (not in `run_all.R`; needs pyam and the public AR6 database) | `Data/processed/checks/ar6_c1_bunkers_by_scenario.csv` | check of the 46 GtCO2 bunker value |
| `Code/checks/bunkers_ssp1_rcmip.py` (not in `run_all.R`; Python standard library, downloads RCMIP v5.1.0, doi:10.5281/zenodo.4589756, CC BY-SA 4.0, into `Data/raw/_download/`) | `Data/processed/checks/bunkers_ssp1_rcmip.csv` | check of the 46 GtCO2 value against SSP1-1.9 and SSP1-2.6, as the code comment states |

`Code/04_make_figS1.R` and `Code/05_make_population_window_versions.R` write the same
`figS1_eu_case_study_as_published.png`. The regenerated country and EU27 tables agree with the
tables deposited in v1.0.0 to 2.5e-13 GtCO2, and the as-published figure is byte-identical to the
one drawn from the deposited tables on the platform it was made on (macOS, Apple Silicon). PNG
bytes depend on the installed fonts. Supplementary Table S1 is static (`Manuscript/Tables/tableS1_regions.csv`); its regions match the
mapping in `Data/raw/countrygroups/R11.yaml`.

## Layout

```
repl_2024_entrypoints/
├── run_all.R                    # entry point
├── Code/
│   ├── 00_download_inputs.py    # historical population download
│   ├── 01_ to 05_*.R            # allocation pipeline, Supplementary Figure 1, both versions
│   ├── allocation_functions.R   # helpers sourced by 01 and 02
│   └── checks/                  # population splice sensitivity and the two bunker checks
├── Data/
│   ├── raw/                     # inputs (see Inputs); countrygroups/ holds the region mappings
│   └── processed/               # allocation tables; checks/ holds the outputs of Code/checks/
├── Manuscript/
│   ├── Figures/                 # Supplementary Figure 1, as published and updated
│   └── Tables/                  # Table 2 regions, as published and updated; Supplementary Table S1
├── REPLICATION.md
├── renv.lock, renv/activate.R, .Rprofile, .here
├── CITATION.cff, LICENSE
```

## Inputs

| File | Source | Version or DOI | Licence | Ships |
| --- | --- | --- | --- | --- |
| `Data/raw/National_Fossil_Carbon_Emissions_2023v1.0.xlsx`, `National_LandUseChange_Carbon_Emissions_2023v1.0.xlsx` | Global Carbon Project, Global Carbon Budget 2023 | v1.0, doi:10.18160/GCP-2023 | Use conditional on citing the original sources | yes |
| `Data/raw/API_NY.GDP.MKTP.CD_DS2_en_csv_v2_5607117.csv` | World Bank WDI, GDP current US$ (`NY.GDP.MKTP.CD`) | last updated 2023-06-29 | CC BY 4.0 with World Bank terms [unverified] | yes |
| `Data/raw/API_NY.GDP.MKTP.PP.CD_DS2_en_csv_v2_1090665.csv` | World Bank WDI, GDP PPP (read, not used in the paper) | last updated 2024-06-28 | as above | yes |
| `Data/raw/population.csv` | Our World in Data, "Population (historical estimates)", from HYDE, Gapminder and UN WPP | OWID catalog `grapher/demography/2023-03-31/population`, MD5-checked | OWID processing CC BY 4.0; the underlying sources keep their own terms [unverified] | no: downloaded by `Code/00_download_inputs.py`. Whether the catalog URL is permanent is not confirmed |
| `Data/raw/SspDb_country_data_2013-06-12_SSP2_IIASA-WiC_POP_extract.csv` | IIASA SSP Database, IIASA-WiC POP, SSP2_v9_130115 (KC and Lutz 2017) | 2013-06-12 release; 193 country rows | SSP Database terms: no redistribution of a substantial portion; this extract only, with attribution | yes (updated run only) |
| `Data/raw/countrygroups/iso3c_region_mapping_20240319.csv` | Authors (regioniso3c) | 2024-03-19 | MIT | yes |
| `Data/raw/countrygroups/owid_entity_codes.csv` | Authors: ISO3 codes for Our World in Data entity names, from the June 2023 population file | | MIT | yes |
| `Data/raw/countrygroups/R11.yaml` | Authors | | MIT | yes |

## Licence

Code and the authors' tables: MIT ([LICENSE](LICENSE)). Third-party inputs keep the licences
listed above.

## Citation

Cite the paper above. `CITATION.cff` gives the machine-readable citation.
