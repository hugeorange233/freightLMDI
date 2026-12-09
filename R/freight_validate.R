#' Validate common freight-report fields without modifying the input
#' @export
freight_validate <- function(data, columns = NULL) {
  columns <- resolve_columns(columns)
  require_columns(data, columns)
  job <- data[[columns$job]]
  date <- suppressWarnings(as.Date(data[[columns$date]]))
  teu <- suppressWarnings(as.numeric(data[[columns$teu]]))
  profit <- suppressWarnings(as.numeric(data[[columns$profit]]))
  container <- if (columns$container %in% names(data)) data[[columns$container]] else rep(NA_character_, nrow(data))
  cancelled <- if (columns$cancelled %in% names(data)) data[[columns$cancelled]] else rep(NA_character_, nrow(data))

  checks <- list(
    list("rows", nrow(data), "info", "Input rows."),
    list("duplicate_job_rows", sum(duplicated(job)), if (anyDuplicated(job)) "review" else "ok", "Review the intended grain before aggregating duplicate JOB_NO values."),
    list("missing_job", sum(is.na(job) | trimws(as.character(job)) == ""), "review", "Missing job identifiers."),
    list("missing_date", sum(is.na(date)), "review", "Missing or invalid analysis dates."),
    list("missing_teu", sum(!is.finite(teu)), "review", "TEU is missing or non-numeric; do not silently convert it to zero."),
    list("nonpositive_teu", sum(is.finite(teu) & teu <= 0), "review", "Zero/negative TEU rows require an explicit business rule."),
    list("missing_profit", sum(!is.finite(profit)), "review", "Profit is missing or non-numeric."),
    list("negative_profit_rows", sum(is.finite(profit) & profit < 0), "info", "Negative-profit jobs are retained for aggregate analysis."),
    list("missing_container", sum(is.na(container) | trimws(as.character(container)) == ""), "review", "Missing container references under the default validity rule."),
    list("cancelled_rows", sum(!is.na(cancelled) & toupper(trimws(as.character(cancelled))) == "YES"), "review", "Rows explicitly marked as cancelled.")
  )
  data.frame(
    check = vapply(checks, `[[`, character(1), 1),
    count = vapply(checks, `[[`, numeric(1), 2),
    status = vapply(checks, `[[`, character(1), 3),
    message = vapply(checks, `[[`, character(1), 4),
    row.names = NULL
  )
}
