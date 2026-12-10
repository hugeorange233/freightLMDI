\name{freightLMDI}
\encoding{UTF-8}
\alias{freightLMDI}
\alias{freightLMDI-package}
\alias{log_mean}
\alias{lmdi_decompose}
\alias{freight_validate}
\alias{freight_aggregate}
\alias{freight_contribution}
\alias{freight_mix}
\alias{freight_concentration}
\alias{freight_lmdi}
\alias{compare_periods}
\alias{freight_svip}
\title{Freight Forwarding Performance and Portfolio Analytics}
\description{
Base-R tools for freight shipment, TEU and profitability KPIs, period
contribution, customer or lane portfolio mix, concentration, LMDI,
statistical period comparisons, data diagnostics, and SVIP candidate scoring.
}
\usage{
log_mean(a, b)

lmdi_decompose(x0, x1, tol = 1e-8)

freight_validate(data, columns = NULL)

freight_aggregate(
  data, group = NULL, columns = NULL, start = NULL, end = NULL,
  unit = c("month", "quarter", "year", "all"), require_profit = TRUE,
  min_teu = 0, not_cancelled = TRUE, container_present = TRUE
)

freight_contribution(
  data, compare, group = NULL, metric = c("profit", "teu", "job_count"),
  columns = NULL, unit = c("month", "quarter", "year"), min_teu = 0,
  not_cancelled = TRUE, container_present = TRUE, tol = 1e-8
)

freight_mix(
  data, compare, group, columns = NULL,
  unit = c("month", "quarter", "year"), min_teu = 0,
  not_cancelled = TRUE, container_present = TRUE, tol = 1e-8
)

freight_concentration(
  data, group, metric = c("teu", "job_count", "profit"),
  period = NULL, columns = NULL, start = NULL, end = NULL,
  unit = c("month", "quarter", "year", "all"), top_n = 5, min_teu = 0,
  not_cancelled = TRUE, container_present = TRUE
)

freight_lmdi(
  data, compare, model = c("profit", "teu", "profit_three_factor"),
  group = NULL, columns = NULL, unit = c("month", "quarter", "year"),
  min_teu = 0, not_cancelled = TRUE, container_present = TRUE
)

compare_periods(
  data, compare, group = NULL, columns = NULL,
  unit = c("month", "quarter", "year"), min_teu = 0,
  not_cancelled = TRUE, container_present = TRUE
)

freight_svip(
  operations, financial = NULL, customer = "代理简称",
  financial_customer = "集团代码", columns = NULL, start = NULL, end = NULL,
  weights = c(profit = 0.40, teu = 0.30, payment = 0.20, margin = 0.10),
  candidate_score = 80, develop_score = 65, observe_score = 50,
  min_active_months = 6, top_n = NULL
)
}
\arguments{
  \item{a, b}{Positive numeric inputs to the logarithmic mean.}
  \item{x0, x1}{Named, finite, strictly positive factor vectors for the baseline and reporting periods.}
  \item{tol}{Positive numerical tolerance for residual checks.}
  \item{data, operations}{A data frame containing freight operation records.}
  \item{columns}{Optional named list overriding default field mappings for job, date, TEU, profit, container, and cancelled fields.}
  \item{group}{A business grouping column such as customer, lane, or department; \code{NULL} requests overall analysis where supported.}
  \item{start, end}{Optional inclusive analysis-window dates.}
  \item{unit}{Period aggregation unit.}
  \item{require_profit}{Whether rows with missing or non-numeric profit are excluded.}
  \item{min_teu}{Minimum TEU threshold; values less than or equal to it are excluded.}
  \item{not_cancelled}{Whether rows explicitly marked as cancelled are excluded.}
  \item{container_present}{Whether rows without container references are excluded.}
  \item{compare}{Character vector of exactly two period labels: baseline and reporting period.}
  \item{metric}{Business measure used for contribution or concentration analysis.}
  \item{period}{Optional period labels used to filter concentration results.}
  \item{top_n}{For concentration, the number of leading groups in top-N share. For SVIP, an optional maximum number of customers.}
  \item{model}{Freight LMDI identity: profit, TEU, or three-factor profit.}
  \item{financial}{Optional financial reference data for SVIP scoring.}
  \item{customer, financial_customer}{Customer keys in operations and financial data.}
  \item{weights}{Non-negative SVIP dimension weights with a positive sum.}
  \item{candidate_score, develop_score, observe_score}{Score thresholds for SVIP candidate labels.}
  \item{min_active_months}{Minimum active months used for the new-customer flag.}
}
\value{
\code{freight_aggregate} returns one row per period and business group with
shipment, TEU, profitability, and negative-profit KPIs.

\code{freight_contribution} returns group changes and a reconciliation summary.
\code{freight_mix} returns group mix and within-group yield effects plus an
overall profit-per-TEU reconciliation. \code{freight_concentration} returns
group shares and a summary with top-N share, HHI, and effective group count.

\code{freight_lmdi} and \code{lmdi_decompose} return factor contributions,
totals, and diagnostics. \code{compare_periods} returns statistical tests.
\code{freight_svip} returns customer-level scores and review fields.
\code{freight_validate} returns data-quality checks. \code{log_mean} returns a
numeric vector.
}
\examples{
operations <- read.csv(
  system.file("extdata", "freight_demo.csv", package = "freightLMDI"),
  check.names = FALSE
)
compare <- c("2025-10", "2025-11")

kpi <- freight_aggregate(operations, group = "销售部门", unit = "month")

contribution <- freight_contribution(
  operations, compare, metric = "profit", group = "销售部门"
)
contribution$summary
contribution$contributions

mix <- freight_mix(operations, compare, group = "销售部门")
mix$summary
mix$groups

concentration <- freight_concentration(
  operations, group = "代理简称", metric = "teu", unit = "all"
)
concentration$summary

scale_yield <- freight_lmdi(
  operations, compare, model = "profit", group = "销售部门"
)
scale_yield$contributions

freight_validate(operations)
compare_periods(operations, compare)$tests
}
\keyword{package}
\keyword{models}
