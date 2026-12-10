# Step 01: builds the 1990-2019 country panel and the allocation shares (authors' allocation pipeline).
# Reads:  Data/raw/ (Global Carbon Budget 2023, World Bank WDI GDP, population.csv from step 00,
#         countrygroups/iso3c_region_mapping_20240319.csv); Code/allocation_functions.R.
# Writes: Data/processed/0_emiss_gtco2_all.csv to 4_emiss_gtco2_terr_19902023.csv (not tracked).
# Paper:  the 852 GtCO2 of 1990-2019 emissions and the country set behind Table 2.

# LOAD PACKAGES ----------------------------------------------------------------

#install.packages("pacman")
library(pacman)

# processing
p_load(dplyr, tidyr, readr, readxl, writexl, purrr, ggplot2, forcats, stringr, 
       patchwork, countrycode)

# misc
p_load(here, countrycode, zoo)

# options
options(scipen = 999)

# source custom functions
source(here("Code", "allocation_functions.R"))

# COUNTRY NAMES AND REGIONAL GROUPING ------------------------------------------

# Determine country-years for analysis
iso3c_tbl <- read_csv(here("Data", "raw", "countrygroups", "iso3c_region_mapping_20240319.csv"), show_col_types = FALSE) %>% 
  select(iso3c) %>% 
  group_by(iso3c) %>% 
  expand(year = 1990:2019) %>% 
  ungroup() 

# GDP MER 1990-2019 (WDI) ------------------------------------------------------

recent_gdpmer <- 
  read_csv(here("Data", "raw", "API_NY.GDP.MKTP.CD_DS2_en_csv_v2_5607117.csv"),
           skip = 3, show_col_types = FALSE) %>% 
  select(iso3c = `Country Code`, matches("\\d{4}")) %>% 
  pivot_longer(-iso3c, names_to = "year", values_to = "gdpcurrmer") %>% 
  mutate(year = as.numeric(year)) %>% 
  filter(year >= 1990, year <= 2019)

recent_gdpmer <- recent_gdpmer %>% 
  group_by(iso3c) %>% 
  mutate(gdpcurrmer = na.approx(gdpcurrmer, rule = 2, maxgap = 5)) %>% 
  ungroup() %>% 
  # Add psuedo-iso3c for Bunkers
  bind_rows(
    tibble(iso3c = "Bunkers", year = 1990:2019, gdpcurrmer = 0)
  )

# GDP PPP 1990-2019 (WDI) ------------------------------------------------------

recent_gdpppp <- 
  read_csv(here("Data", "raw", "API_NY.GDP.MKTP.PP.CD_DS2_en_csv_v2_1090665.csv"),
           skip = 3, show_col_types = FALSE) %>% 
  select(iso3c = `Country Code`, matches("\\d{4}")) %>% 
  pivot_longer(-iso3c, names_to = "year", values_to = "gdpcurrppp") %>% 
  mutate(year = as.numeric(year)) %>% 
  filter(year >= 1990, year <= 2019)

recent_gdpppp <- recent_gdpppp %>% 
  group_by(iso3c) %>% 
  mutate(gdpcurrppp = na.approx(gdpcurrppp, rule = 2, maxgap = 5)) %>% 
  ungroup() %>% 
  # Add psuedo-iso3c for Bunkers
  bind_rows(
    tibble(iso3c = "Bunkers", year = 1990:2019, gdpcurrppp = 0)
  )

# HISTORICAL POPULATION (OWID) -------------------------------------------------

pophist <- read_csv(here("Data", "raw", "population.csv"), show_col_types = FALSE) %>% 
  filter(Year >= 1990, Year <= 2019) %>% 
  mutate(Code = ifelse(Entity == "World", "WLD", Code)) %>% 
  select(iso3c = Code, year = Year, pop = `Population (historical estimates)`) %>% 
  # Add psuedo-iso3c for Bunkers
  bind_rows(
    tibble(iso3c = "Bunkers", year = 1990:2019, pop = 0)
  )

# GLOBAL CARBON PROJECT EMISSIONS ----------------------------------------------

# Territorial CO2-FFI emissions
terr_co2ffi <- read_xlsx(here("Data", "raw", 
                              "National_Fossil_Carbon_Emissions_2023v1.0.xlsx"),
                         sheet = 2, skip = 11) %>% 
  rename(year = `...1`) %>% 
  filter(year != "QF") %>%
  pivot_longer(-year, names_to = "country_name", values_to = "MtC") %>% 
  mutate(terr_GtCO2 = MtC * 44/12 / 1e3,
         iso3c = countrycode(country_name, origin = "country.name", destination = "iso3c"),
         iso3c = ifelse(country_name == "World", "WLD", iso3c)) %>% 
  mutate(iso3c = ifelse(country_name == "Bunkers", "Bunkers", iso3c)) %>% 
  filter(!country_name %in% c("KP Annex B", "Non KP Annex B", "OECD", "Non-OECD", 
                              "EU27", "Africa", "Asia", "Central America", "Europe", 
                              "Middle East", "North America", "Oceania", "South America", 
                              "Statistical Difference")) %>% 
  select(iso3c, year, terr_GtCO2)

# Consumption-based CO2-FFI emissions
cons_co2ffi <- read_xlsx(here("Data", "raw", 
                              "National_Fossil_Carbon_Emissions_2023v1.0.xlsx"),
                         sheet = 3, skip = 8) %>% 
  rename(year = `...1`) %>% 
  filter(year != "QF") %>%
  pivot_longer(-year, names_to = "country_name", values_to = "MtC") %>% 
  mutate(cons_GtCO2 = MtC * 44/12 / 1e3,
         iso3c = countrycode(country_name, origin = "country.name", destination = "iso3c")) %>% 
  mutate(iso3c = ifelse(country_name == "Bunkers", "Bunkers", iso3c),
         iso3c = ifelse(country_name == "World", "WLD", iso3c)) %>% 
  filter(!country_name %in% c("KP Annex B", "Non KP Annex B", "OECD", "Non-OECD", 
                              "EU27", "Africa", "Asia", "Central America", "Europe", 
                              "Middle East", "North America", "Oceania", "South America", 
                              "Statistical Difference")) %>% 
  select(iso3c, year, cons_GtCO2)

# Territorial LULUCF emissions
terr_lulucf_blue <- read_xlsx(here("Data", "raw", 
                               "National_LandUseChange_Carbon_Emissions_2023v1.0.xlsx"),
                         sheet = 2, skip = 7) %>% 
  rename(year = `unit: Tg C/year`) %>% 
  filter(year != "QF") %>%
  mutate(year = as.numeric(year)) %>% 
  pivot_longer(-year, names_to = "country_name", values_to = "MtC") %>% 
  mutate(lulucf_GtCO2_blue = MtC * 44/12 / 1e3,
         iso3c = countrycode(country_name, origin = "country.name", destination = "iso3c")) %>% 
  filter(!country_name %in% c("OTHER", "DISPUTED", "EU27")) %>% 
  mutate(iso3c = ifelse(country_name == "Global", "WLD", iso3c)) %>% 
  select(iso3c, year, lulucf_GtCO2_blue) %>% 
  # Add psuedo-iso3c for Bunkers
  bind_rows(
    tibble(iso3c = "Bunkers", year = unique(.$year), lulucf_GtCO2_blue = 0)
  )

terr_lulucf_hc2023 <- read_xlsx(here("Data", "raw", 
                                   "National_LandUseChange_Carbon_Emissions_2023v1.0.xlsx"),
                              sheet = 3, skip = 7) %>% 
  rename(year = `unit: Tg C/year`) %>% 
  filter(year != "QF") %>%
  mutate(year = as.numeric(year)) %>% 
  pivot_longer(-year, names_to = "country_name", values_to = "MtC") %>% 
  mutate(lulucf_GtCO2_hc2023 = MtC * 44/12 / 1e3,
         iso3c = countrycode(country_name, origin = "country.name", destination = "iso3c")) %>% 
  filter(!country_name %in% c("OTHER", "DISPUTED", "EU27")) %>% 
  mutate(iso3c = ifelse(country_name == "Global", "WLD", iso3c)) %>% 
  select(iso3c, year, lulucf_GtCO2_hc2023) %>% 
  # Add psuedo-iso3c for Bunkers
  bind_rows(
    tibble(iso3c = "Bunkers", year = unique(.$year), lulucf_GtCO2_hc2023 = 0)
  )

terr_lulucf_oscar <- read_xlsx(here("Data", "raw", 
                                    "National_LandUseChange_Carbon_Emissions_2023v1.0.xlsx"),
                               sheet = 4, skip = 7) %>% 
  rename(year = `unit: Tg C/year`) %>% 
  filter(year != "QF") %>%
  mutate(year = as.numeric(year)) %>% 
  pivot_longer(-year, names_to = "country_name", values_to = "MtC") %>% 
  mutate(lulucf_GtCO2_oscar = MtC * 44/12 / 1e3,
         iso3c = countrycode(country_name, origin = "country.name", destination = "iso3c")) %>% 
  filter(!country_name %in% c("OTHER", "DISPUTED", "EU27")) %>% 
  mutate(iso3c = ifelse(country_name == "Global", "WLD", iso3c)) %>% 
  select(iso3c, year, lulucf_GtCO2_oscar) %>% 
  # Add psuedo-iso3c for Bunkers
  bind_rows(
    tibble(iso3c = "Bunkers", year = unique(.$year), lulucf_GtCO2_oscar = 0)
  )

terr_lulucf <- list(terr_lulucf_blue, terr_lulucf_hc2023, terr_lulucf_oscar) %>% 
  reduce(full_join) 

# Check global LULUCF emissions match country-reported emissions
terr_lulucf %>% 
  filter(iso3c == "WLD") %>% 
  summarise(across(starts_with("lulucf"), sum))
terr_lulucf %>% 
  filter(iso3c != "WLD") %>% 
  summarise(across(starts_with("lulucf"), sum))

emiss_gtco2 <- list(terr_co2ffi, cons_co2ffi, terr_lulucf) %>% 
  reduce(full_join) %>% 
  filter(year >= 1990, year <= 2021)

emiss_gtco2_allyear <- list(terr_co2ffi, cons_co2ffi, terr_lulucf) %>% 
  reduce(full_join) %>% 
  mutate(lulucf_GtCO2_mean = rowMeans(select(., matches("lulucf_GtCO2")))) %>% 
  arrange(iso3c, year) %>% 
  select(iso3c, year, terr_GtCO2, cons_GtCO2, lulucf_GtCO2_mean, everything())

# Save all-year emissions to file 
emiss_gtco2_allyear %>% 
  write_csv(here("Data", "processed", "0_emiss_gtco2_all.csv"))

# DETERMINE SET OF COUNTRIES WITH COMPLETE DATA --------------------------------

# Remove missing data across all input sources and inner join
final_iso3c <- 
  list(pophist %>% 
         group_by(iso3c) %>%
         filter(!any(across(pop, is.na))),
       emiss_gtco2 %>% 
         group_by(iso3c) %>%
         filter(!any(across(all_of(names(emiss_gtco2 %>% select(-iso3c))), is.na))),
       recent_gdpmer %>% 
         group_by(iso3c) %>%
         filter(!any(across(gdpcurrmer, is.na))),
       recent_gdpppp %>% 
         group_by(iso3c) %>%
         filter(!any(across(gdpcurrppp, is.na)))) %>% 
  map(~na.omit(.) %>% distinct(iso3c)) %>% 
  reduce(inner_join) %>% 
  filter(iso3c != "WLD") %>% 
  mutate(country_name = countrycode(iso3c, origin = "iso3c", destination = "country.name"),
         country_name = ifelse(iso3c == "Bunkers", "Bunkers", country_name))

# Determine which countries were removed from analysis
iso3c_missing <- iso3c_tbl %>% 
  distinct(iso3c) %>% 
  filter(!iso3c %in% final_iso3c$iso3c) %>% 
  arrange(iso3c) %>% 
  mutate(country_name = countrycode(iso3c, origin = "iso3c", destination = "country.name"))

write_csv(iso3c_missing, here("Data", "processed", "1_iso3cmiss.csv"))

# FINALISE COMPLETE PROCESSED ANALYSIS DATASETS --------------------------------

# Filter GDP MER dataset to analysis iso3c vector and add rest-of-world totals
recent_gdpmer_row <- 
  tibble(iso3c = "ROW", year = 1990:2019, gdpcurrmer = 
           (recent_gdpmer %>%
              filter(iso3c == "WLD") %>%
              pull(gdpcurrmer)) -
           (recent_gdpmer %>%
              filter(iso3c %in% final_iso3c$iso3c) %>%
              group_by(year) %>% 
              summarise(gdpcurrmer = sum(gdpcurrmer)) %>% 
              pull(gdpcurrmer)))

recent_gdpmer_analysis <- recent_gdpmer %>% 
  filter(iso3c %in% final_iso3c$iso3c) %>% 
  bind_rows(recent_gdpmer_row)

# Check that the rest-of-world total is correct (minor rounding errors expected)
sum(recent_gdpmer_analysis$gdpcurrmer) - 
  (recent_gdpmer %>% 
     filter(iso3c == "WLD") %>% 
     pull(gdpcurrmer) %>% sum(.))

# Filter GDP PPP dataset to analysis iso3c vector and add rest-of-world totals
recent_gdpppp_row <- 
  tibble(iso3c = "ROW", year = 1990:2019, gdpcurrppp = 
           (recent_gdpppp %>%
              filter(iso3c == "WLD") %>%
              pull(gdpcurrppp)) -
           (recent_gdpppp %>%
              filter(iso3c %in% final_iso3c$iso3c) %>%
              group_by(year) %>% 
              summarise(gdpcurrppp = sum(gdpcurrppp)) %>% 
              pull(gdpcurrppp)))

recent_gdpppp_analysis <- recent_gdpppp %>% 
  filter(iso3c %in% final_iso3c$iso3c) %>% 
  bind_rows(recent_gdpppp_row)

# Check that the rest-of-world total is correct (minor rounding errors expected)
sum(recent_gdpppp_analysis$gdpcurrppp) - 
  (recent_gdpppp %>% 
     filter(iso3c == "WLD") %>% 
     pull(gdpcurrppp) %>% sum(.))

# Filter pophist dataset to analysis iso3c vector and add rest-of-world totals
pophist_row <- 
  tibble(iso3c = "ROW", year = 1990:2019, pop = 
           (pophist %>%
              filter(iso3c == "WLD") %>%
              pull(pop)) -
           (pophist %>%
              filter(iso3c %in% final_iso3c$iso3c) %>%
              group_by(year) %>% 
              summarise(pop = sum(pop)) %>% 
              pull(pop)))

pophist_analysis <- pophist %>% 
  filter(iso3c %in% final_iso3c$iso3c) %>% 
  bind_rows(pophist_row)

# Check that the rest-of-world total is correct
sum(pophist_analysis$pop) - 
  (pophist %>% 
     filter(iso3c == "WLD") %>% 
     pull(pop) %>% sum(.))

# Filter emiss_gtco2 dataset to analysis iso3c vector and add rest-of-world totals
emiss_gtco2_row <- emiss_gtco2 %>% 
  filter(iso3c %in% final_iso3c$iso3c) %>%
  group_by(year) %>% 
  summarise(across(matches("GtCO2"), sum)) %>% 
  left_join(
    emiss_gtco2 %>% 
      filter(iso3c == "WLD") %>%
      group_by(year) %>% 
      summarise(across(matches("GtCO2"), sum, .names = "{.col}_world")) 
  ) %>% 
  transmute(
    year = year,
    terr_GtCO2 = terr_GtCO2_world - terr_GtCO2, 
    cons_GtCO2 = cons_GtCO2_world - cons_GtCO2, 
    lulucf_GtCO2_blue = lulucf_GtCO2_blue_world - lulucf_GtCO2_blue, 
    lulucf_GtCO2_hc2023 = lulucf_GtCO2_hc2023_world - lulucf_GtCO2_hc2023, 
    lulucf_GtCO2_oscar = lulucf_GtCO2_oscar_world - lulucf_GtCO2_oscar)

emiss_gtco2_analysis <- emiss_gtco2 %>% 
  filter(iso3c %in% final_iso3c$iso3c) %>% 
  bind_rows(emiss_gtco2_row %>% mutate(iso3c = "ROW"))

# Check that the rest-of-world total is correct (minor rounding errors expected)
emiss_gtco2_analysis %>% 
  summarise(across(terr_GtCO2:lulucf_GtCO2_oscar, sum)) - 
  emiss_gtco2 %>% 
  filter(iso3c == "WLD") %>% 
  summarise(across(terr_GtCO2:lulucf_GtCO2_oscar, sum))
  
# Filter all datasets to analysis iso3c vector and collapse into named list
analysis_datasets <- 
  list(pophist_analysis = pophist_analysis,
       emiss_gtco2_analysis = emiss_gtco2_analysis,
       recent_gdpmer_analysis = recent_gdpmer_analysis,
       recent_gdpppp_analysis = recent_gdpppp_analysis) %>% 
  reduce(left_join) %>% 
  mutate(lulucf_GtCO2_mean = rowMeans(select(., matches("lulucf_GtCO2")))) %>% 
  select(iso3c, year, pop, gdpcurrmer, gdpcurrppp, terr_GtCO2, cons_GtCO2, lulucf_GtCO2_mean, everything())

# Save as excel sheet
analysis_datasets %>% write_csv(here("Data", "processed", "2_analysisdata.csv"))

# Prepare analysis dataset
iso3c_analysis <- 
  analysis_datasets %>% 
  group_by(iso3c) %>% 
  summarise(pop_1990 = sum(ifelse(year == 1990, pop, NA_real_), na.rm = T),
            pop_19902050 = sum(ifelse(year >= 1990 & year <= 2050, pop, NA_real_), na.rm = T),
            pop_2015 = sum(ifelse(year == 2016, pop, NA_real_), na.rm = T),
            pop_2016 = sum(ifelse(year == 2016, pop, NA_real_), na.rm = T)) %>% 
  ungroup() %>% 
  left_join(
    analysis_datasets %>% 
      group_by(iso3c) %>% 
      summarise(gdpmer_2016 = sum(ifelse(year == 2016, gdpcurrmer, NA_real_), na.rm = TRUE),
                gdpppp_2016 = sum(ifelse(year == 2016, gdpcurrppp, NA_real_), na.rm = TRUE),
                gdpmer_2015 = sum(ifelse(year == 2015, gdpcurrmer, NA_real_), na.rm = TRUE),
                gdpppp_2015 = sum(ifelse(year == 2015, gdpcurrppp, NA_real_), na.rm = TRUE),
                gdpmer_1990 = sum(ifelse(year == 1990, gdpcurrmer, NA_real_), na.rm = TRUE),
                gdpmer_19902019 = sum(ifelse(year >= 1990 & year <= 2019, gdpcurrmer, NA_real_), na.rm = TRUE),
                gdpppp_1990 = sum(ifelse(year == 1990, gdpcurrppp, NA_real_), na.rm = TRUE))) %>% 
  filter(iso3c != "Bunkers") %>% 
  mutate(
    # EPC 1990
    epc_pp1990_share = (pop_1990) / sum(pop_1990),
    # EPC 2016
    epc_pp2016_share = (pop_2016) / sum(pop_2016),
    # EPC 2015
    epc_pp2015_share = (pop_2015) / sum(pop_2015),
    # PC 2016 scaled using GDP per capita 2016 (MER)
    pc_pp2016_atp_mer_pf2_share =
      (penaltyfunc2(gdpmer_2016/pop_2016) * (pop_2016)) /
      sum(penaltyfunc2(gdpmer_2016/pop_2016) * pop_2016, na.rm = T),
    # PC 2016 scaled using GDP per capita 2016 (PPP)
    pc_pp2016_atp_ppp_pf2_share =
      (penaltyfunc2(gdpppp_2016/pop_2016) * (pop_2016)) /
      sum(penaltyfunc2(gdpppp_2016/pop_2016) * pop_2016, na.rm = T),
    # PC 2015 scaled using GDP per capita 2015 (MER)
    pc_pp2015_atp_mer_pf2_share =
      (penaltyfunc2(gdpmer_2015/pop_2015) * (pop_2015)) /
      sum(penaltyfunc2(gdpmer_2015/pop_2015) * pop_2015, na.rm = T),
    # PC 2015 scaled using GDP per capita 2015 (PPP)
    pc_pp2015_atp_ppp_pf2_share =
      (penaltyfunc2(gdpppp_2015/pop_2015) * (pop_2015)) /
      sum(penaltyfunc2(gdpppp_2015/pop_2015) * pop_2015, na.rm = T),
    # PC 1990 scaled using GDP per capita 1990 (MER)
    pc_pp1990_atp_mer_pf2_share =
      (penaltyfunc2(gdpmer_1990/pop_1990) * (pop_1990)) /
      sum(penaltyfunc2(gdpmer_1990/pop_1990) * pop_1990, na.rm = T),
    # PC 1990 scaled using GDP per capita 1990 (PPP)
    pc_pp1990_atp_ppp_pf2_share =
      (penaltyfunc2(gdpppp_1990/pop_1990) * (pop_1990)) /
      sum(penaltyfunc2(gdpppp_1990/pop_1990) * pop_1990, na.rm = T),
    
    # Added for entry-points paper (not CLN tool related)
    
    # ECPC 1990
    ecpc_pp1990_share = (pop_19902050) / sum(pop_19902050),
    # CPC 1990 scaled using cumulative GDP per capita 1990-2019 (MER)
    cpc_pp1990_atp_mer_pf2_share =
      (penaltyfunc2(gdpmer_19902019/pop_19902050) * (pop_19902050)) /
      sum(penaltyfunc2(gdpmer_19902019/pop_19902050) * pop_19902050, na.rm = T))

# Write country level budgets to file
iso3c_analysis %>% 
  select(iso3c, matches("pp1990"), matches("pp2015"), matches("pp2016")) %>% 
  write_csv(here("Data", "processed", "3_iso3c_shares.csv"))

# Check total bunkers (from 1990 and 2015 and 2016 to 2019)
bunkers <- emiss_gtco2 %>% filter(iso3c == "Bunkers") %>% 
  summarise(bunkers19902019 = sum(terr_GtCO2, na.rm = T),
            bunkers20152019 = sum(terr_GtCO2[year >= 2015]),
            bunkers20162019 = sum(terr_GtCO2[year >= 2016]))

# Save territorial emissions to the latest year available ----------------------

emiss_gtco2_terr <- list(terr_co2ffi, terr_lulucf) %>% 
  reduce(full_join) %>% 
  filter(year >= 1990)

# Filter emiss_gtco2 dataset to analysis iso3c vector and add rest-of-world totals
emiss_gtco2_terr_row <- emiss_gtco2_terr %>% 
  filter(iso3c %in% final_iso3c$iso3c) %>%
  group_by(year) %>% 
  summarise(across(matches("GtCO2"), sum)) %>% 
  left_join(
    emiss_gtco2_terr %>% 
      filter(iso3c == "WLD") %>%
      group_by(year) %>% 
      summarise(across(matches("GtCO2"), sum, .names = "{.col}_world")) 
  ) %>% 
  transmute(
    year = year,
    terr_GtCO2 = terr_GtCO2_world - terr_GtCO2, 
    lulucf_GtCO2_blue = lulucf_GtCO2_blue_world - lulucf_GtCO2_blue, 
    lulucf_GtCO2_hc2023 = lulucf_GtCO2_hc2023_world - lulucf_GtCO2_hc2023, 
    lulucf_GtCO2_oscar = lulucf_GtCO2_oscar_world - lulucf_GtCO2_oscar)

emiss_gtco2_terr_all <- emiss_gtco2_terr %>% 
  filter(iso3c %in% final_iso3c$iso3c) %>% 
  arrange(iso3c) %>% 
  bind_rows(emiss_gtco2_terr_row %>% mutate(iso3c = "ROW"))

# Check that the rest-of-world total is correct (minor rounding errors expected)
emiss_gtco2_terr_all %>% 
  summarise(across(terr_GtCO2:lulucf_GtCO2_oscar, sum)) - 
  emiss_gtco2_terr %>% 
  filter(iso3c == "WLD") %>% 
  summarise(across(terr_GtCO2:lulucf_GtCO2_oscar, sum))

# Write territorial emissions to file
emiss_gtco2_terr_all %>% 
  write_csv(here("Data", "processed", "4_emiss_gtco2_terr_19902023.csv"))
