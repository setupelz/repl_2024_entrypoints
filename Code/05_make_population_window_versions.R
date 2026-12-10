# Table 2 and Supplementary Figure 1 with two population windows, side by side (REPLICATION.md item 1).
# Reads:  Data/processed/2_analysisdata.csv, 4_emiss_gtco2_terr_19902023.csv and the country table from
#         step 02; Data/raw/SspDb_country_data_2013-06-12_SSP2_IIASA-WiC_POP_extract.csv; Code/04_make_figS1.R.
# Writes: Manuscript/Tables/table2_region_budgets_{as_published,updated}.csv,
#         Manuscript/Figures/figS1_eu_case_study_{as_published,updated}.png,
#         Data/processed/rcb_lamboll_1.5p50_allcountry_gt_co2ffi_terr_yearend_{as_published,updated}.csv.
#
# _as_published: population weight summed over 1990-2019, as the published code does.
# _updated:      population 1990-2019 (OWID) plus SSP2 2020-2050 (IIASA-WiC POP, SSP2_v9_130115,
#                SSP database 2013-06-12), the 1990-2050 window the paper describes.
# The capability term keeps cumulative GDP over cumulative population for 1990-2019 in both.
# Splice (an analyst choice, following the authors' own 2024 implementation, not in this archive):
#   countries: OWID 2019 value, SSP2 5-year points from 2025, linear interpolation.
#   ROW:       OWID ROW 2019 level, carried forward with the growth of the summed
#              SSP2 population of all SSP countries outside the analysis set.
# Run from the repository root after step 03 (run_all.R does this).

suppressMessages({library(dplyr); library(tidyr); library(readr); library(zoo); library(here)})
options(scipen = 999)
penaltyfunc2 <- function(x) {1 / sqrt(x)}
dir.create(here("Manuscript", "Figures"), recursive = TRUE, showWarnings = FALSE)
dir.create(here("Manuscript", "Tables"), recursive = TRUE, showWarnings = FALSE)

ad   <- read_csv(here("Data", "processed", "2_analysisdata.csv"), show_col_types = FALSE)
emis <- read_csv(here("Data", "processed", "4_emiss_gtco2_terr_19902023.csv"), show_col_types = FALSE)
ssp  <- read_csv(here("Data", "raw",
                      "SspDb_country_data_2013-06-12_SSP2_IIASA-WiC_POP_extract.csv"), show_col_types = FALSE) %>%
  select(iso3c = REGION, matches("^20[2-5][05]$")) %>%
  pivot_longer(-iso3c, names_to = "year", values_to = "pop") %>%
  mutate(year = as.numeric(year), pop = pop * 1e6) %>% filter(year <= 2050)

rcb_1990 <- 1170  # as in Code/02_allocate_country_budgets.R: round(852 + 247 + 117 - 46)

countries <- setdiff(unique(ad$iso3c), c("Bunkers", "ROW"))
missing_ssp <- setdiff(countries, ssp$iso3c)
if (length(missing_ssp)) stop("Analysis countries missing from SSP2: ", paste(missing_ssp, collapse = ", "))

hist <- ad %>% filter(iso3c != "Bunkers") %>% select(iso3c, year, pop)

# Countries: OWID 1990-2019, SSP2 2025-2050, linear interpolation between.
fut_c <- hist %>% filter(iso3c %in% countries, year == 2019) %>%
  bind_rows(ssp %>% filter(iso3c %in% countries, year >= 2025)) %>%
  group_by(iso3c) %>% complete(year = 2019:2050) %>% arrange(year) %>%
  mutate(pop = na.approx(pop)) %>% ungroup() %>% filter(year >= 2020)

# ROW: OWID ROW 2019 level x growth of SSP2 rest-of-world (SSP countries outside the set).
ssp_row <- ssp %>% filter(!iso3c %in% countries) %>% group_by(year) %>% summarise(pop = sum(pop)) %>%
  complete(year = 2020:2050) %>% mutate(pop = na.approx(pop))
row2019 <- hist %>% filter(iso3c == "ROW", year == 2019) %>% pull(pop)
fut_r <- ssp_row %>% transmute(iso3c = "ROW", year, pop = row2019 * pop / pop[year == 2020])

pop_all <- bind_rows(hist, fut_c, fut_r)

shares <- ad %>% filter(iso3c != "Bunkers") %>% group_by(iso3c) %>%
  summarise(pop_19902019 = sum(pop), gdpmer_19902019 = sum(gdpcurrmer)) %>%
  left_join(pop_all %>% group_by(iso3c) %>% summarise(pop_19902050 = sum(pop), n_years = n()), by = "iso3c") %>%
  mutate(
    # as published: the population weight is the 1990-2019 sum
    ecpc_as_published = pop_19902019 / sum(pop_19902019),
    cpc_as_published  = penaltyfunc2(gdpmer_19902019 / pop_19902019) * pop_19902019 /
      sum(penaltyfunc2(gdpmer_19902019 / pop_19902019) * pop_19902019),
    # updated: the population weight is the 1990-2050 sum, as the paper describes
    ecpc_updated = pop_19902050 / sum(pop_19902050),
    cpc_updated  = penaltyfunc2(gdpmer_19902019 / pop_19902019) * pop_19902050 /
      sum(penaltyfunc2(gdpmer_19902019 / pop_19902019) * pop_19902050))
stopifnot(all(shares$n_years == 61), abs(colSums(shares[, grep("_as_|_updated", names(shares))]) - 1) < 1e-12)

paths <- function(v) {
  emis %>% select(iso3c, year, GtCO2 = terr_GtCO2) %>% arrange(iso3c, year) %>%
    group_by(iso3c) %>% mutate(GtCO2_cmltv1990 = cumsum(GtCO2)) %>% ungroup() %>%
    left_join(shares %>% select(iso3c, e = paste0("ecpc_", v), c = paste0("cpc_", v)), by = "iso3c") %>%
    transmute(iso3c, type = "terr", year,
              ecpc_pp1990_share_gtco2_nobunkers_rcbyearend = e * rcb_1990 - GtCO2_cmltv1990,
              cpc_pp1990_atp_mer_pf2_share_gtco2_nobunkers_rcbyearend = c * rcb_1990 - GtCO2_cmltv1990) %>%
    mutate(across(ends_with("rcbyearend"), ~ ifelse(iso3c == "Bunkers", NA_real_, .)))
}

# Check: the as-published reimplementation reproduces the pipeline output.
pub <- read_csv(here("Data", "processed", "rcb_lamboll_1.5p50_allcountry_gt_co2ffi_terr_yearend.csv"), show_col_types = FALSE)
chk <- paths("as_published") %>% inner_join(pub, by = c("iso3c", "type", "year"), suffix = c("", ".pub"))
d <- max(abs(chk$ecpc_pp1990_share_gtco2_nobunkers_rcbyearend - chk$ecpc_pp1990_share_gtco2_nobunkers_rcbyearend.pub),
         abs(chk$cpc_pp1990_atp_mer_pf2_share_gtco2_nobunkers_rcbyearend - chk$cpc_pp1990_atp_mer_pf2_share_gtco2_nobunkers_rcbyearend.pub), na.rm = TRUE)
cat("max |as_published reimplementation - pipeline output|:", d, "\n")
stopifnot(d < 1e-9)

for (v in c("as_published", "updated")) {
  p <- paths(v)
  write_csv(p, here("Data", "processed", paste0("rcb_lamboll_1.5p50_allcountry_gt_co2ffi_terr_yearend_", v, ".csv")))
  # figure: run the deposited visualisation code on this table, writing figS1_eu_case_study_<v>.png
  src <- readLines(here("Code", "04_make_figS1.R"))
  src <- sub('here("Data", "processed", "rcb_lamboll_1.5p50_allcountry_gt_co2ffi_terr_yearend.csv")',
             sprintf('here("Data", "processed", "rcb_lamboll_1.5p50_allcountry_gt_co2ffi_terr_yearend_%s.csv")', v), src, fixed = TRUE)
  src <- sub('ggsave(here("Manuscript", "Figures", "figS1_eu_case_study_as_published.png")', sprintf('ggsave(here("Manuscript", "Figures", "figS1_eu_case_study_%s.png")', v), src, fixed = TRUE)
  stopifnot(any(grepl(sprintf("_yearend_%s.csv", v), src, fixed = TRUE)),  # both substitutions applied
            any(grepl(sprintf("figS1_eu_case_study_%s.png", v), src, fixed = TRUE)))
  e <- new.env(); suppressMessages(eval(parse(text = src), envir = e))
  agg <- e$rcb1990_2023_agg %>% filter(year %in% c(1990, 2022)) %>%
    pivot_wider(names_from = name, values_from = rcbyear)
  # start-of-1990 allocation = year-end 1990 + 1990 emissions
  em1990 <- emis %>% filter(year == 1990, iso3c != "Bunkers") %>%
    left_join(e$rcb1990_2023 %>% distinct(region, iso3c), by = "iso3c") %>%
    group_by(region) %>% summarise(em1990 = sum(terr_GtCO2))
  tab <- agg %>% left_join(em1990, by = "region") %>% ungroup() %>%
    mutate(ECPC1990 = ifelse(year == 1990, pp1990 + em1990, pp1990),
           CPC1990adjCAP = ifelse(year == 1990, pp1990_atp_mer_pf2 + em1990, pp1990_atp_mer_pf2),
           when = ifelse(year == 1990, "start 1990", "start 2023")) %>%
    select(region, when, ECPC1990, CPC1990adjCAP)
  write_csv(tab, here("Manuscript", "Tables", paste0("table2_region_budgets_", v, ".csv")))
  cat("\n==", v, "==\n"); print(as.data.frame(tab), digits = 4)
}

s <- shares %>% filter(iso3c %in% c("AUT","BEL","BGR","CYP","CZE","DEU","DNK","ESP","EST","FIN","FRA","GRC","HRV","HUN",
                                    "IRL","ITA","LTU","LUX","LVA","MLT","NLD","POL","PRT","ROU","SVK","SVN","SWE")) %>%
  summarise(across(c(ecpc_as_published, cpc_as_published, ecpc_updated, cpc_updated), sum))
cat("\nEU27 shares of the 1990 budget:\n"); print(as.data.frame(s), digits = 4)

# Countries whose remaining allocation at the start of 2023 changes sign.
a <- read_csv(here("Data", "processed", "rcb_lamboll_1.5p50_allcountry_gt_co2ffi_terr_yearend_as_published.csv"), show_col_types = FALSE)
b <- read_csv(here("Data", "processed", "rcb_lamboll_1.5p50_allcountry_gt_co2ffi_terr_yearend_updated.csv"), show_col_types = FALSE)
flips <- inner_join(a %>% filter(year == 2022), b %>% filter(year == 2022), by = c("iso3c", "type", "year"),
                    suffix = c("_pub", "_cor")) %>%
  transmute(iso3c,
            ecpc_pub = ecpc_pp1990_share_gtco2_nobunkers_rcbyearend_pub, ecpc_cor = ecpc_pp1990_share_gtco2_nobunkers_rcbyearend_cor,
            cpc_pub = cpc_pp1990_atp_mer_pf2_share_gtco2_nobunkers_rcbyearend_pub, cpc_cor = cpc_pp1990_atp_mer_pf2_share_gtco2_nobunkers_rcbyearend_cor) %>%
  filter(sign(ecpc_pub) != sign(ecpc_cor) | sign(cpc_pub) != sign(cpc_cor))
cat("\nSign changes at start of 2023:\n"); print(as.data.frame(flips), digits = 3)
