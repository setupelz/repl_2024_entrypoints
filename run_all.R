# Regenerates the allocation tables, Table 2 and Supplementary Figure 1, as published and updated.
# Usage, from the repository root: Rscript run_all.R
# Reads Data/raw/; writes Data/processed/, Manuscript/Tables/ and Manuscript/Figures/.
# See README.md for the script-to-output table. Each step runs in its own process and writes a
# log to logs/ (not tracked).

dir.create("logs", showWarnings = FALSE)
for (d in c(file.path("Data", "processed"), file.path("Manuscript", "Figures"),
            file.path("Manuscript", "Tables"))) {
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
}
cat("R:", R.version.string, "\n")

run_step <- function(label, cmd, args) {
  log_file <- file.path("logs", paste0(label, ".log"))
  cat("==>", label, "(log:", log_file, ")\n")
  t0 <- Sys.time()
  status <- system2(cmd, args, stdout = log_file, stderr = log_file)
  if (!identical(status, 0L)) stop(label, " failed with status ", status, "; see ", log_file)
  cat("   done in", format(round(Sys.time() - t0, 1)), "\n")
}
rscript <- file.path(R.home("bin"), "Rscript")

# 00. Historical population (Our World in Data, 2023-03-31 release), not redistributed here.
#     Downloaded once; needs uv (https://docs.astral.sh/uv/).
if (!file.exists(file.path("Data", "raw", "population.csv"))) {
  run_step("00_download_inputs", "uv",
           c("run", "--no-project", "--with", "pandas==3.1.2", "--with", "pyarrow==26.0.1",
             "python", file.path("Code", "00_download_inputs.py")))
}

# 01 to 03. Allocation pipeline: 01 builds the 1990-2019 country panel and shares; 03 runs 02
#     (country allocations) and aggregates to the EU27. Paths resolve from the root (.here).
run_step("01_03_allocation", rscript, c("-e", shQuote(paste(
  'source("Code/01_prepare_allocation_data.R", echo = FALSE);',
  'rm(list = ls());',
  'source("Code/03_aggregate_region_budgets.R", echo = FALSE)'))))

# 04. Supplementary Figure 1 from the country allocation table.
run_step("04_make_figS1", rscript, file.path("Code", "04_make_figS1.R"))

# 05. Table 2 and Supplementary Figure 1 with population 1990-2019 (as published) and with
#     SSP2 population to 2050 (updated; see REPLICATION.md).
run_step("05_make_population_window_versions", rscript,
         file.path("Code", "05_make_population_window_versions.R"))

cat("All outputs written. Package versions are pinned in renv.lock.\n")
