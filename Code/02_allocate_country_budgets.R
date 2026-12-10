# Step 02: allocates the 1.5 degC (50%) budget to countries; sourced by step 03, not run on its own.
# Reads:  Data/processed/2_analysisdata.csv, 3_iso3c_shares.csv, 4_emiss_gtco2_terr_19902023.csv.
# Writes: Data/processed/rcb_lamboll_1.5p50_allcountry_gt_co2ffi_yearend.csv and
#         rcb_lamboll_1.5p50_allcountry_gt_co2ffi_terr_yearend.csv (country allocations by year).
# Paper:  country values behind Table 2 and Supplementary Figure 1. Budget inputs are typed in below.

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

# LOAD PREPARED DATA -----------------------------------------------------------

analysis_datasets <- read_csv(here("Data", "processed", "2_analysisdata.csv"), 
                              show_col_types = FALSE)
iso3c_analysis <- read_csv(here("Data", "processed", "3_iso3c_shares.csv"),
                           show_col_types = FALSE)

# CALCULATE EMISSIONS FROM EACH STARTING YEAR TO 2019 --------------------------

# Calculate both terr and cons emissions as a cross-check (identical)
emiss19902019 <- analysis_datasets %>% 
  filter(year >= 1990, year <= 2019) %>% 
  summarise(emiss19902019_terr_nobunkers = sum(terr_GtCO2[iso3c != "Bunkers"]),
            emiss19902019_terr_withbunkers = sum(terr_GtCO2),
            emiss19902019_terr_lulucf_nobunkers = sum(terr_GtCO2[iso3c != "Bunkers"]) + sum(lulucf_GtCO2_mean),
            emiss19902019_terr_lulucf_withbunkers = sum(terr_GtCO2) + sum(lulucf_GtCO2_mean),
            emiss20162019_terr_nobunkers = sum(terr_GtCO2[iso3c != "Bunkers" & year >= 2016]),
            emiss20162019_terr_withbunkers = sum(terr_GtCO2[year >= 2016]),
            emiss20162019_terr_lulucf_nobunkers = sum(terr_GtCO2[iso3c != "Bunkers" & year >= 2016]) + sum(lulucf_GtCO2_mean[year >= 2016]),
            emiss20162019_terr_lulucf_withbunkers = sum(terr_GtCO2[year >= 2016]) + sum(lulucf_GtCO2_mean[year >= 2016]),
            emiss20152019_terr_nobunkers = sum(terr_GtCO2[iso3c != "Bunkers" & year >= 2015]),
            emiss20152019_terr_withbunkers = sum(terr_GtCO2[year >= 2015]),
            emiss20152019_terr_lulucf_nobunkers = sum(terr_GtCO2[iso3c != "Bunkers" & year >= 2015]) + sum(lulucf_GtCO2_mean[year >= 2015]),
            emiss20152019_terr_lulucf_withbunkers = sum(terr_GtCO2[year >= 2015]) + sum(lulucf_GtCO2_mean[year >= 2015]),
            emiss19902019_cons_nobunkers = sum(cons_GtCO2[iso3c != "Bunkers"]),
            emiss19902019_cons_withbunkers = sum(cons_GtCO2),
            emiss19902019_cons_lulucf_nobunkers = sum(cons_GtCO2[iso3c != "Bunkers"]) + sum(lulucf_GtCO2_mean),
            emiss19902019_cons_lulucf_withbunkers = sum(cons_GtCO2) + sum(lulucf_GtCO2_mean),
            emiss20162019_cons_nobunkers = sum(cons_GtCO2[iso3c != "Bunkers" & year >= 2016]),
            emiss20162019_cons_withbunkers = sum(cons_GtCO2[year >= 2016]),
            emiss20162019_cons_lulucf_nobunkers = sum(cons_GtCO2[iso3c != "Bunkers" & year >= 2016]) + sum(lulucf_GtCO2_mean[year >= 2016]),
            emiss20162019_cons_lulucf_withbunkers = sum(cons_GtCO2[year >= 2016]) + sum(lulucf_GtCO2_mean[year >= 2016]),
            emiss20152019_cons_nobunkers = sum(cons_GtCO2[iso3c != "Bunkers" & year >= 2015]),
            emiss20152019_cons_withbunkers = sum(cons_GtCO2[year >= 2015]),
            emiss20152019_cons_lulucf_nobunkers = sum(cons_GtCO2[iso3c != "Bunkers" & year >= 2015]) + sum(lulucf_GtCO2_mean[year >= 2015]),
            emiss20152019_cons_lulucf_withbunkers = sum(cons_GtCO2[year >= 2015]) + sum(lulucf_GtCO2_mean[year >= 2015])) 

# DETERMINE REMAINING BUDGETS  -------------------------------------------------

# Take remaining carbon budget and apply corrections for bunkers
# See SI Table 2 from Lamboll et al (2023). https://doi.org/10.1038/s41558-023-01848-5
rcb_2023_lamboll <- 
  case_when(rcb == "1.5p50" ~ 247,
            rcb == "1.5p66" ~ 60,
            rcb == "2p66" ~ 944,
            rcb == "2p83" ~ 504)

# Add CO2 emissions from 2020 to 2023 (117 GtCO2, from Lamboll et al.)
rcb_2020_lamboll = rcb_2023_lamboll + 117

rcb_2023_forster <- 
  case_when(rcb == "1.5p50" ~ 250,
            rcb == "1.5p66" ~ 150,
            rcb == "2p66" ~ 950,
            rcb == "2p83" ~ 800)

# Add CO2 emissions from 2020 to 2023 (117 GtCO2, from Lamboll et al.)
rcb_2020_forster = rcb_2023_forster + 117

rcb_2020_ar6 <- 
  case_when(rcb == "1.5p50" ~ 500,
            rcb == "1.5p66" ~ 400,
            rcb == "2p66" ~ 1150,
            rcb == "2p83" ~ 900)

rcb_2020 <- case_when(rcbsource == "Lamboll" ~ rcb_2020_lamboll,
                      rcbsource == "Forster" ~ rcb_2020_forster,
                      rcbsource == "AR6" ~ rcb_2020_ar6)

message("Remaining carbon budget in 2020, from ", rcbsource, ", for ", rcb, ": ",  rcb_2020, " (GtCO2)")

# Zeb: Exclude international aviation and shipping (but not domestic). 
# Use SSP1-19 and SSP1-26 to estimate this contribution to 2050 (which is 
# assumed to be approx. net zero year). Contribution estimated to be 46 GtCO2. 
# Using SSPs means the contribution of international aviation and shipping is 
# probably too low, which means budgets are biased too high if anything, which 
# is a bias we are ok with.
rcb_2020_nobunkers <- rcb_2020 - 46

message("RCB in 2020 after future international bunker emissions (46 GtCO2) removed: ", rcb_2020_nobunkers, " (GtCO2)")

rcb_2016_nobunkers = round(emiss19902019$emiss20162019_terr_nobunkers + rcb_2020_nobunkers)

message("RCB in 2016 after future international bunker emissions (46 GtCO2) removed: ", rcb_2016_nobunkers, " (GtCO2)")

rcb_2015_nobunkers = round(emiss19902019$emiss20152019_terr_nobunkers + rcb_2020_nobunkers)

message("RCB in 2015 after future international bunker emissions (46 GtCO2) removed: ", rcb_2015_nobunkers, " (GtCO2)")

rcb_1990_nobunkers <- round(emiss19902019$emiss19902019_terr_nobunkers + rcb_2020_nobunkers)

message("RCB in 1990 after future international bunker emissions (46 GtCO2) removed: ", rcb_1990_nobunkers, " (GtCO2)")

# Allocate remaining budgets from 1990 and 2016
iso3c_analysis_rcb <- iso3c_analysis %>% 
  transmute(
    iso3c = iso3c,
    epc_pp1990_share_gtco2_nobunkers = epc_pp1990_share * rcb_1990_nobunkers, 
    epc_pp2015_share_gtco2_nobunkers = epc_pp2015_share * rcb_2015_nobunkers,
    epc_pp2016_share_gtco2_nobunkers = epc_pp2016_share * rcb_2016_nobunkers, 
    pc_pp2015_atp_mer_pf2_share_gtco2_nobunkers = pc_pp2015_atp_mer_pf2_share * rcb_2015_nobunkers,
    pc_pp2015_atp_ppp_pf2_share_gtco2_nobunkers = pc_pp2015_atp_ppp_pf2_share * rcb_2015_nobunkers,
    pc_pp2016_atp_mer_pf2_share_gtco2_nobunkers = pc_pp2016_atp_mer_pf2_share * rcb_2016_nobunkers, 
    pc_pp2016_atp_ppp_pf2_share_gtco2_nobunkers = pc_pp2016_atp_ppp_pf2_share * rcb_2016_nobunkers, 
    pc_pp1990_atp_mer_pf2_share_gtco2_nobunkers = pc_pp1990_atp_mer_pf2_share * rcb_1990_nobunkers, 
    pc_pp1990_atp_ppp_pf2_share_gtco2_nobunkers = pc_pp1990_atp_ppp_pf2_share * rcb_1990_nobunkers,
    
    # Added for entry-points paper (not CLN tool related)
    
    ecpc_pp1990_share_gtco2_nobunkers = ecpc_pp1990_share * rcb_1990_nobunkers,
    cpc_pp1990_atp_mer_pf2_share_gtco2_nobunkers = cpc_pp1990_atp_mer_pf2_share * rcb_1990_nobunkers)

# DETERMINE YEAR END REMAINING BUDGETS TO END 2019 (START 2020) ----------------

rcb_paths <- analysis_datasets %>% 
  transmute(iso3c = iso3c, year = year,
            terr = terr_GtCO2,
            cons = cons_GtCO2) %>% 
  pivot_longer(-c(iso3c, year), names_to = "type", values_to = "GtCO2") %>% 
  arrange(iso3c, type, year) %>% 
  group_by(iso3c, type) %>% 
  mutate(GtCO2_cmltv1990 = cumsum(GtCO2),
         GtCO2_cmltv2015 = cumsum(ifelse(year >= 2015, GtCO2, 0)),
         GtCO2_cmltv2016 = cumsum(ifelse(year >= 2016, GtCO2, 0))) %>%
  ungroup() %>% 
  left_join(iso3c_analysis_rcb, by = join_by(iso3c)) %>% 
  group_by(iso3c, type) %>% 
  mutate(across(matches("pp1990"), 
                ~ifelse(year >= 1990, .[year == 1990] - GtCO2_cmltv1990, NA_real_), 
                .names = "{.col}_rcbyearend"),
         across(matches("pp2015"),
                ~ifelse(year >= 2015, .[year == 2015] - GtCO2_cmltv2015, NA_real_),
                .names = "{.col}_rcbyearend"),
         across(matches("pp2016"), 
                ~ifelse(year >= 2016, .[year == 2016] - GtCO2_cmltv2016, NA_real_),
                .names = "{.col}_rcbyearend"))

# Write country-level remaining carbon budgets to file
rcb_paths %>% 
  select(iso3c, type, year, matches("rcb")) %>%
  write_csv(here("Data", "processed", tolower(paste0("rcb_", rcbsource, "_", rcb, "_ALLCOUNTRY_gt_co2ffi_yearend", ".csv"))))

# Write territorial remaining carbon budgets to 2023 to file
rcb_paths_terr_2023 <- read_csv(here("Data", "processed", "4_emiss_gtco2_terr_19902023.csv")) %>% 
  transmute(iso3c = iso3c, year = year,
            terr = terr_GtCO2) %>% 
  pivot_longer(-c(iso3c, year), names_to = "type", values_to = "GtCO2") %>% 
  arrange(iso3c, type, year) %>% 
  group_by(iso3c, type) %>% 
  mutate(GtCO2_cmltv1990 = cumsum(GtCO2),
         GtCO2_cmltv2015 = cumsum(ifelse(year >= 2015, GtCO2, 0)),
         GtCO2_cmltv2016 = cumsum(ifelse(year >= 2016, GtCO2, 0))) %>%
  ungroup() %>% 
  left_join(iso3c_analysis_rcb, by = join_by(iso3c)) %>% 
  group_by(iso3c, type) %>% 
  mutate(across(matches("pp1990"), 
                ~ifelse(year >= 1990, .[year == 1990] - GtCO2_cmltv1990, NA_real_), 
                .names = "{.col}_rcbyearend"),
         across(matches("pp2015"),
                ~ifelse(year >= 2015, .[year == 2015] - GtCO2_cmltv2015, NA_real_),
                .names = "{.col}_rcbyearend"),
         across(matches("pp2016"), 
                ~ifelse(year >= 2016, .[year == 2016] - GtCO2_cmltv2016, NA_real_),
                .names = "{.col}_rcbyearend"))
  
rcb_paths_terr_2023 %>% 
  select(iso3c, type, year, matches("rcb")) %>%
  write_csv(here("Data", "processed", tolower(paste0("rcb_", rcbsource, "_", rcb, "_ALLCOUNTRY_gt_co2ffi_terr_yearend", ".csv"))))

