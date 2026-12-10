# Helper functions for the allocation pipeline, sourced by steps 01 and 02.
# Reads and writes nothing itself.

# Custom functions -------------------------------------------------------------

# Set up possible penalty functions to apply
penaltyfunc2 <- function(x) {1 / sqrt(x)}

# Function to generate different kinds of remaining carbon budgets
generate_country_budgets <- function(country_code) {
  
  # Determine remaining budgets in GtCO2-FFI
  country_rcbyearstart2020_gtco2ffi <- rcb_paths %>% 
    filter(iso3c == country_code, year == 2019) %>% 
    select(iso3c, type, matches("rcb")) %>% 
    transmute(iso3c = iso3c, type = type,
              epc_pp1990_rcb = epc_pp1990_share_gtco2_nobunkers_rcbyearend,
              pc_pp1990_atp_mer_pf2_rcb = pc_pp1990_atp_mer_pf2_share_gtco2_nobunkers_rcbyearend,
              pc_pp1990_atp_ppp_pf2_rcb = pc_pp1990_atp_ppp_pf2_share_gtco2_nobunkers_rcbyearend,
              epc_pp2015_rcb = epc_pp2015_share_gtco2_nobunkers_rcbyearend,
              pc_pp2015_atp_mer_pf2_rcb = pc_pp2015_atp_mer_pf2_share_gtco2_nobunkers_rcbyearend,
              pc_pp2015_atp_ppp_pf2_rcb = pc_pp2015_atp_ppp_pf2_share_gtco2_nobunkers_rcbyearend,
              epc_pp2016_rcb = epc_pp2016_share_gtco2_nobunkers_rcbyearend,
              pc_pp2016_atp_mer_pf2_rcb = pc_pp2016_atp_mer_pf2_share_gtco2_nobunkers_rcbyearend,
              pc_pp2016_atp_ppp_pf2_rcb = pc_pp2016_atp_ppp_pf2_share_gtco2_nobunkers_rcbyearend)
  
  # Determine remaining budgets in GtCO2e (no LULUCF)
  country_rcbyearstart2020_gtco2e_nolulucf <- country_rcbyearstart2020_gtco2ffi %>% 
    mutate(across(matches("pc_"), ~ . + nonco2_2020tonz$nonCO2GHGs[nonco2_2020tonz$iso3c == country_code]))
  
  # Determine remaining budgets in GtCO2e (with LULUCF)
  country_rcbyearstart2020_gtco2e_withlulucf <- country_rcbyearstart2020_gtco2ffi %>% 
    mutate(across(matches("pc_"), ~ . + nonco2_2020tonz$nonCO2GHGs[nonco2_2020tonz$iso3c == country_code] +
                    lulucf_2020tonz$CO2LULUCF[lulucf_2020tonz$iso3c == country_code]))
  
  return(list(
    gtco2ffi = country_rcbyearstart2020_gtco2ffi,
    gtco2e_nolulucf = country_rcbyearstart2020_gtco2e_nolulucf,
    gtco2e_withlulucf = country_rcbyearstart2020_gtco2e_withlulucf
  ))
}


# Function that considers the introduction of targets
calculate_rcb_paths <- function(rcb_type, target_baseyear, target_years, targets) {
  if(length(target_years) != length(targets)) {
    stop("The length of target_years and targets must be the same.")
  }
  
  rcbdata <-  case_when(
    rcb_type == "ffi" ~ budgets$gtco2ffi,
    rcb_type == "ghg_nolulucf" ~ budgets$gtco2e_nolulucf,
    rcb_type == "ghg_withlulucf" ~ budgets$gtco2e_withlulucf,
  )

  histdata <- case_when(
    rcb_type == "ffi" ~ emiss_gtco2ffi_allyear,
    rcb_type == 'ghg_nolulucf' ~ emiss_gtco2e_allyear_nolulucf,
    rcb_type == 'ghg_withlulucf' ~ emiss_gtco2e_allyear_withlulucf
  )
  
  rcb_paths_country <- histdata %>%
    filter(iso3c == country, year >= 1990) %>%
    arrange(iso3c, year) %>%
    group_by(iso3c) %>%
    complete(year = 1990:2090) %>%
    mutate(emiss = case_when(
      year %in% target_years ~ emiss[year == target_baseyear] * (1 - targets[match(year, target_years)]),
      year == 2090 ~ 0,
      TRUE ~ emiss
    )) %>%
    mutate(
      emiss = na.approx(emiss, na.rm = TRUE),
      emisscmltv2020 = cumsum(ifelse(year >= 2020, emiss, 0))
    ) %>%
    left_join(rcbdata, by = join_by(iso3c)) %>% 
    mutate(epc_pp1990_rcb = 
             ifelse(year >= 2020, epc_pp1990_rcb[year == 2020] - lag(emisscmltv2020, default = 0), NA_real_),
           pc_pp1990_atp_mer_pf2_rcb = 
             ifelse(year >= 2020, pc_pp1990_atp_mer_pf2_rcb[year == 2020] - lag(emisscmltv2020, default = 0), NA_real_),
           pc_pp1990_atp_ppp_pf2_rcb = 
             ifelse(year >= 2020, pc_pp1990_atp_ppp_pf2_rcb[year == 2020] - lag(emisscmltv2020, default = 0), NA_real_),
           epc_pp2015_rcb = 
             ifelse(year >= 2020, epc_pp2015_rcb[year == 2020] - lag(emisscmltv2020, default = 0), NA_real_),
           pc_pp2015_atp_mer_pf2_rcb =
             ifelse(year >= 2020, pc_pp2015_atp_mer_pf2_rcb[year == 2020] - lag(emisscmltv2020, default = 0), NA_real_),
           pc_pp2015_atp_ppp_pf2_rcb =
             ifelse(year >= 2020, pc_pp2015_atp_ppp_pf2_rcb[year == 2020] - lag(emisscmltv2020, default = 0), NA_real_),
           epc_pp2016_rcb = 
             ifelse(year >= 2020, epc_pp2016_rcb[year == 2020] - lag(emisscmltv2020, default = 0), NA_real_),
           pc_pp2016_atp_mer_pf2_rcb = 
             ifelse(year >= 2020, pc_pp2016_atp_mer_pf2_rcb[year == 2020] - lag(emisscmltv2020, default = 0), NA_real_),
           pc_pp2016_atp_ppp_pf2_rcb = 
             ifelse(year >= 2020, pc_pp2016_atp_ppp_pf2_rcb[year == 2020] - lag(emisscmltv2020, default = 0), NA_real_)) %>% 
    filter(year >= 2020)
  
  return(rcb_paths_country)
}

calculate_rcb_dist <- function(data, method, start_year) {
  # Validate budget distribution method
  if (!method %in% c("flat", "proportional")) {
    stop("Invalid budget distribution method. Choose either 'flat' or 'proportional'.")
  }
  # Validate start year
  if (start_year < 2020) {
    stop("Start year cannot be earlier than 2020.")
  }
  # Select the appropriate budget distribution function
  budget_dist_function <- ifelse(method == "flat", budget_dist_flat, budget_dist_proportional)
  # Filter and prepare the initial dataset
  start_year_data <- data %>%
    filter(year == start_year) %>%
    rename_at(vars(matches("rcb")), ~ paste0(.x, "_", start_year)) %>%
    select(iso3c, matches("pp"))
  # Join the start year data and calculate the new columns
  result <- data %>%
    ungroup() %>%
    select(iso3c, year, emiss) %>%
    left_join(start_year_data, by = join_by(iso3c)) %>%
    filter(year >= start_year) %>%
    ungroup() %>%
    mutate(
      across(-c(iso3c, year, emiss), ~ budget_dist_function(
        budget = unique(get(paste0(cur_column()))),
        start_year = unique(start_year),
        years = year,
        emissionpath = emiss), .names = "fairbgt_{.col}")
    ) %>%
    select(iso3c, year, matches("fairbgt"))
  return(result)
}

# Function to determine budget distribution
budget_dist_flat <- function(budget, start_year, years, emissionpath) {
  n <- length(years)
  
  if (budget < 0) {
    # Distribute negative budget as a flat line from start_year to 2049
    range <- start_year:2049
    n_neg <- length(range)
    
    flat_value <- budget / n_neg
    distributed_values <- rep(flat_value, n_neg)
    distributed_values <- c(distributed_values, rep(0, n - n_neg))
    
    return(distributed_values)
    
  } else {
    
    # Binary search for the correct flat value
    low <- 0
    high <- budget
    tolerance <- 1e-9
    
    while (high - low > tolerance) {
      mid <- (low + high) / 2
      trial_distribution <- pmin(rep(mid, n), emissionpath)
      trial_sum <- sum(trial_distribution)
      
      if (trial_sum > budget) {
        high <- mid
      } else {
        low <- mid
      }
    }
    
    # Calculate the final distribution with the found uniform value
    flat_value <- (low + high) / 2
    final_distribution <- pmin(rep(flat_value, n), emissionpath)
    
    # Adjust the last value to exactly meet the budget
    cumulative_sum <- cumsum(final_distribution)
    if (cumulative_sum[n] < budget) {
      final_distribution[n] <- final_distribution[n] + (budget - cumulative_sum[n])
    }
    
    return(final_distribution)
  }
}

# Function to determine budget distribution
budget_dist_proportional <- function(budget, start_year, years, emissionpath) {
  n <- length(years)
  
  if (budget < 0) {
    # Distribute negative budget as a flat line from start_year to 2049
    range <- start_year:2049
    n_neg <- length(range)
    
    flat_value <- budget / n_neg
    distributed_values <- rep(flat_value, n_neg)
    distributed_values <- c(distributed_values, rep(0, n - n_neg))
    
    return(distributed_values)
    
  } else {
    
    # Calculate the equal share value
    equal_share <- budget / sum(emissionpath)
    
    # Distribute the budget within the bounds of the emission path
    distributed_values <- equal_share * emissionpath
    
    return(distributed_values)
  }
}