# Run the freightLMDI prototype against a UTF-8 CSV with the original column names.
# Example:
#   source("demo/run_demo.R")
#   run_demo("freight_input.csv", "demo_results")
run_demo <- function(input, output_dir = "demo_results") {
  if (!exists("freight_contribution")) {
    for (f in list.files("R", pattern = "\\.R$", full.names = TRUE)) source(f, encoding = "UTF-8")
  }
  dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)
  d <- utils::read.csv(input, check.names = FALSE, stringsAsFactors = FALSE,
                       na.strings = c("", "NA"), fileEncoding = "UTF-8")
  compare <- c("2025-10", "2025-11")

  validation <- freight_validate(d)
  profit_all <- freight_contribution(d, compare, metric = "profit")
  profit_dept <- freight_contribution(d, compare, metric = "profit", group = "销售部门")
  teu_all <- freight_contribution(d, compare, metric = "teu")
  teu_dept <- freight_contribution(d, compare, metric = "teu", group = "销售部门")
  profit_yield_all <- freight_lmdi(d, compare, model = "profit")
  profit_yield_dept <- freight_lmdi(d, compare, model = "profit", group = "销售部门")
  teu_lmdi_all <- freight_lmdi(d, compare, model = "teu")
  teu_lmdi_dept <- freight_lmdi(d, compare, model = "teu", group = "销售部门")
  tests_all <- compare_periods(d, compare)
  tests_dept <- compare_periods(d, compare, group = "销售部门")
  svip <- freight_svip(d, customer = "代理简称", start = "2025-01-01", end = "2025-12-31", top_n = 100)
  mix_dept <- freight_mix(d, compare, group = "销售部门")
  customer_concentration <- freight_concentration(
    d, group = "代理简称", metric = "teu", unit = "all",
    start = "2025-01-01", end = "2025-12-31", top_n = 10
  )

  write_one <- function(x, name) {
    utils::write.csv(x, file.path(output_dir, name), row.names = FALSE, na = "", fileEncoding = "UTF-8")
  }
  bind_rows_base <- function(xs) {
    all_names <- unique(unlist(lapply(xs, names)))
    xs <- lapply(xs, function(x) {
      missing <- setdiff(all_names, names(x))
      for (nm in missing) x[[nm]] <- NA
      x[all_names]
    })
    do.call(rbind, xs)
  }

  write_one(validation, "01_data_validation.csv")
  write_one(profit_all$contributions, "02_profit_overall_contribution.csv")
  write_one(profit_dept$contributions, "03_profit_department_contribution.csv")
  write_one(teu_all$contributions, "04_teu_overall_contribution.csv")
  write_one(teu_dept$contributions, "05_teu_department_contribution.csv")
  write_one(profit_yield_all$contributions, "06_profit_overall_scale_yield_lmdi.csv")
  write_one(profit_yield_dept$contributions, "07_profit_department_scale_yield_lmdi.csv")
  write_one(teu_lmdi_all$contributions, "08_teu_overall_lmdi.csv")
  write_one(teu_lmdi_dept$contributions, "09_teu_department_lmdi.csv")
  write_one(bind_rows_base(list(
    profit_yield_all$totals, profit_yield_dept$totals,
    teu_lmdi_all$totals, teu_lmdi_dept$totals
  )), "10_lmdi_totals_and_status.csv")
  write_one(tests_all$tests, "11_overall_statistical_tests.csv")
  write_one(tests_dept$tests, "12_department_statistical_tests.csv")
  write_one(svip, "13_svip_business_candidates_top100.csv")
  write_one(profit_all$exclusions, "14_exclusion_diagnostics.csv")
  write_one(data.frame(
    item = c("input_rows", "comparison", "primary_method", "optional_method", "svip_window", "causal_interpretation"),
    value = c(nrow(d), paste(compare, collapse = " vs "),
              "Additive group contribution", "Two-factor scale-yield LMDI",
              "2025 full year", "Observational accounting analysis; no causal claim")
  ), "15_run_metadata.csv")
  write_one(mix_dept$groups, "16_department_mix_effects.csv")
  write_one(mix_dept$summary, "17_department_mix_summary.csv")
  write_one(customer_concentration$groups, "18_customer_teu_concentration_groups.csv")
  write_one(customer_concentration$summary, "19_customer_teu_concentration_summary.csv")
  invisible(list(
    profit_all = profit_all, profit_dept = profit_dept,
    teu_all = teu_all, teu_dept = teu_dept,
    profit_yield_all = profit_yield_all, profit_yield_dept = profit_yield_dept,
    teu_lmdi_all = teu_lmdi_all, teu_lmdi_dept = teu_lmdi_dept,
    tests_all = tests_all, tests_dept = tests_dept, svip = svip,
    mix_dept = mix_dept, customer_concentration = customer_concentration
  ))
}
