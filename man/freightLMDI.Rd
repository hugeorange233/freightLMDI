\name{freightLMDI}
\encoding{UTF-8}
\alias{freightLMDI}
\alias{freightLMDI-package}
\alias{log_mean}
\alias{lmdi_decompose}
\alias{freight_validate}
\alias{freight_aggregate}
\alias{freight_contribution}
\alias{freight_lmdi}
\alias{compare_periods}
\alias{freight_svip}
\title{Freight Contribution Analysis with Optional LMDI}
\description{
Tools for additive freight contribution analysis, optional LMDI decomposition,
observational period comparisons, data diagnostics, and SVIP candidate scoring.
Additive contribution is the default business diagnostic. LMDI is optional and
only applies to explicit positive multiplicative identities. None of these
methods establishes causality.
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
  \item{x0, x1}{Named, finite, strictly positive numeric vectors of factors in the baseline and reporting periods.}
  \item{tol}{Positive numerical tolerance for residual checks.}
  \item{data, operations}{A data frame containing freight operation records.}
  \item{columns}{Optional named list overriding default field mappings for job, date, TEU, profit, container, and cancelled fields.}
  \item{group}{Optional grouping column name, or \code{NULL} for overall analysis.}
  \item{start, end}{Optional inclusive analysis-window dates.}
  \item{unit}{Period aggregation unit.}
  \item{require_profit}{Whether rows with missing or non-numeric profit are excluded.}
  \item{min_teu}{Minimum TEU threshold; values less than or equal to it are excluded.}
  \item{not_cancelled}{Whether rows explicitly marked as cancelled are excluded.}
  \item{container_present}{Whether rows without container references are excluded.}
  \item{compare}{Character vector of exactly two period labels: baseline and reporting period.}
  \item{metric}{Additive target: profit, TEU, or job count.}
  \item{model}{Optional LMDI template. The default profit model is TEU times profit per TEU; the three-factor model is a method demonstration.}
  \item{financial}{Optional financial reference data for SVIP scoring.}
  \item{customer, financial_customer}{Customer keys in operations and financial data.}
  \item{weights}{Non-negative SVIP dimension weights with a positive sum.}
  \item{candidate_score, develop_score, observe_score}{Score thresholds for candidate labels.}
  \item{min_active_months}{Minimum active months used for the new-customer flag.}
  \item{top_n}{Optional maximum number of scored customers to return.}
}
\value{
\code{log_mean} returns a numeric vector. \code{lmdi_decompose},
\code{freight_contribution}, and \code{freight_lmdi} return lists containing
contributions, totals or summaries, diagnostics, and metadata. Aggregation,
validation, period tests, and SVIP scoring return data frames or lists of data
frames as described in the package README.
}
\examples{
operations <- read.csv(
  system.file("extdata", "freight_demo.csv", package = "freightLMDI"),
  check.names = FALSE
)
compare <- c("2025-10", "2025-11")

# Default: additive contribution, with no multiplicative assumption.
contribution <- freight_contribution(
  operations, compare, metric = "profit", group = "销售部门"
)
contribution$summary
contribution$contributions

# Optional: explicit scale-and-yield perspective.
scale_yield <- freight_lmdi(
  operations, compare, model = "profit", group = "销售部门"
)
scale_yield$contributions

freight_validate(operations)
compare_periods(operations, compare)$tests
}
\keyword{package}
\keyword{models}
