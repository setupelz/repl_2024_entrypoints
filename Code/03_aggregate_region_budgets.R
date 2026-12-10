# Step 03: runs step 02 and sums the country allocations to the EU27.
# Reads:  as Code/02_allocate_country_budgets.R.
# Writes: Data/processed/region_rcb_eu27_1.5p50_lamboll_ffi.csv (and the two step 02 tables).
# Paper:  Table 2, EU27 values (77.5, -35.7, 27.1, -86.1 GtCO2-FFI).

# CLN fair-share estimates tool ------------------------------------------------

library(here)

# SET PARAMETERS ---------------------------------------------------------------

# Define RCB peak temperature and likelihood
# Can be "1.5p66", "1.5p50", "2p83", "2p66"
rcb <- "1.5p50"

# Define RCB source 
# Can be "Lamboll", "Forster", "AR6"
rcbsource <- "Lamboll"

# Define desired output sector / gasses to be calculated
# Can be 'ffi', 'ghg_nolulucf' and 'ghg_withlulucf'
rcbtype <-  "ffi"

# Set region ISO3 codes
iso3cs <- c("AUT", "BEL", "BGR", "CYP", "CZE", "DEU", "DNK", "ESP", "EST", "FIN", 
            "FRA", "GRC", "HRV", "HUN", "IRL", "ITA", "LTU", "LUX", "LVA", "MLT", 
            "NLD", "POL", "PRT", "ROU", "SVK", "SVN", "SWE")
region <- "EU27"

# RUN THE CODE -----------------------------------------------------------------

# Run the code (suppress everything except messages)
suppressWarnings(source(here("Code", "02_allocate_country_budgets.R"), echo = FALSE, print.eval = FALSE))

# Determine region emissions and RCB
region_rcb <- rcb_paths_terr_2023 %>% 
  filter(iso3c %in% iso3cs) %>% 
  mutate(region = region) %>% 
  group_by(region, year) %>% 
  summarise(
    n_iso3c = n(),
    across(matches("GtCO2", ignore.case = FALSE), ~sum(.)),
    across(matches("rcb"), ~sum(.)))

# SAVE RESULTS -----------------------------------------------------------------

region_rcb %>% 
  write_csv(here("Data", "processed", tolower(paste0("region_rcb_", region, "_", rcb, "_", 
                                  rcbsource, "_", rcbtype, ".csv"))))


