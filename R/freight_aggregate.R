freight_prepare <- function(data, columns = NULL, groups = NULL, start = NULL, end = NULL,
                            unit = c("month", "quarter", "year", "all"),
                            require_profit = TRUE, min_teu = 0,
                            not_cancelled = TRUE, container_present = TRUE) {
  columns <- resolve_columns(columns)
  unit <- match.arg(unit)
  require_columns(data, columns, groups)
  n <- nrow(data)
  if (!n) stop("data has no rows.")

  job <- as.character(data[[columns$job]])
  date <- suppressWarnings(as.Date(data[[columns$date]]))
  teu <- suppressWarnings(as.numeric(data[[columns$teu]]))
  profit <- suppressWarnings(as.numeric(data[[columns$profit]]))
  keep <- rep(TRUE, n)
  exclusions <- data.frame(reason = character(), excluded_rows = integer())

  drop_rows <- function(condition, reason) {
    drop <- keep & condition
    exclusions <<- rbind(exclusions, data.frame(reason = reason, excluded_rows = sum(drop)))
    keep <<- keep & !condition
  }

  drop_rows(is.na(job) | trimws(job) == "", "missing_job")
  drop_rows(is.na(date), "missing_or_invalid_date")
  if (!is.null(start)) drop_rows(date < as.Date(start), "before_analysis_window")
  if (!is.null(end)) drop_rows(date > as.Date(end), "after_analysis_window")
  drop_rows(!is.finite(teu), "missing_or_non_numeric_teu")
  if (!is.null(min_teu)) drop_rows(is.finite(teu) & teu <= min_teu, "teu_below_or_equal_to_minimum")
  if (require_profit) drop_rows(!is.finite(profit), "missing_or_non_numeric_profit")

  if (not_cancelled && columns$cancelled %in% names(data)) {
    cancelled <- toupper(trimws(as.character(data[[columns$cancelled]])))
    drop_rows(!is.na(cancelled) & cancelled == "YES", "cancelled")
  }
  if (container_present && columns$container %in% names(data)) {
    container <- trimws(as.character(data[[columns$container]]))
    drop_rows(is.na(container) | container == "", "missing_container")
  }

  d <- data[keep, , drop = FALSE]
  d$.job <- job[keep]
  d$.date <- date[keep]
  d$.teu <- teu[keep]
  d$.profit <- profit[keep]
  d$.period <- switch(unit,
    month = format(d$.date, "%Y-%m"),
    quarter = paste0(format(d$.date, "%Y"), "Q", ceiling(as.integer(format(d$.date, "%m")) / 3)),
    year = format(d$.date, "%Y"),
    all = rep("all", nrow(d))
  )
  if (is.null(groups) || !length(groups)) {
    d$.group <- "overall"
    groups <- ".group"
  }
  attr(d, "exclusions") <- exclusions
  attr(d, "groups") <- groups
  d
}

#' Aggregate freight activity before calculating ratios
#' @export
freight_aggregate <- function(data, group = NULL, columns = NULL, start = NULL, end = NULL,
                              unit = c("month", "quarter", "year", "all"),
                              require_profit = TRUE, min_teu = 0,
                              not_cancelled = TRUE, container_present = TRUE) {
  unit <- match.arg(unit)
  d <- freight_prepare(data, columns, group, start, end, unit, require_profit,
                       min_teu, not_cancelled, container_present)
  if (!nrow(d)) stop("No rows remain after applying the analysis rules.")
  groups <- attr(d, "groups")
  key <- interaction(c(list(d$.period), d[groups]), drop = TRUE, lex.order = TRUE)
  pieces <- split(seq_len(nrow(d)), key)

  rows <- lapply(pieces, function(idx) {
    x <- d[idx, , drop = FALSE]
    jobs <- length(unique(x$.job))
    teu_sum <- sum(x$.teu)
    profit_sum <- if (all(is.na(x$.profit))) NA_real_ else sum(x$.profit, na.rm = TRUE)
    out <- data.frame(period = x$.period[1], check.names = FALSE)
    for (g in groups) out[[g]] <- x[[g]][1]
    out$job_count <- jobs
    out$teu <- teu_sum
    out$profit <- profit_sum
    out$teu_per_job <- teu_sum / jobs
    out$profit_per_job <- profit_sum / jobs
    out$profit_per_teu <- profit_sum / teu_sum
    out$negative_profit_jobs <- sum(x$.profit < 0, na.rm = TRUE)
    out$negative_profit_rate <- sum(x$.profit < 0, na.rm = TRUE) / jobs
    out$active_months <- length(unique(format(x$.date, "%Y-%m")))
    out
  })
  result <- do.call(rbind, rows)
  rownames(result) <- NULL
  attr(result, "exclusions") <- attr(d, "exclusions")
  attr(result, "groups") <- groups
  result
}
