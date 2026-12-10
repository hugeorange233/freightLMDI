#' Measure customer, lane, or department concentration
#'
#' Returns group shares, ranks, top-N share, Herfindahl-Hirschman Index (HHI),
#' and effective group count for each period.
#' @export
freight_concentration <- function(data, group,
                                  metric = c("teu", "job_count", "profit"),
                                  period = NULL, columns = NULL,
                                  start = NULL, end = NULL,
                                  unit = c("month", "quarter", "year", "all"),
                                  top_n = 5, min_teu = 0,
                                  not_cancelled = TRUE,
                                  container_present = TRUE) {
  metric <- match.arg(metric)
  unit <- match.arg(unit)
  if (missing(group) || length(group) != 1L || is.na(group)) {
    stop("group must be one column name, such as a customer or lane field.")
  }
  if (length(top_n) != 1L || !is.finite(top_n) || top_n < 1) {
    stop("top_n must be a positive integer.")
  }
  top_n <- as.integer(top_n)

  agg <- freight_aggregate(
    data, group = group, columns = columns, start = start, end = end,
    unit = unit, require_profit = metric == "profit", min_teu = min_teu,
    not_cancelled = not_cancelled, container_present = container_present
  )
  exclusions <- attr(agg, "exclusions")
  if (!is.null(period)) agg <- agg[agg$period %in% period, , drop = FALSE]
  if (!nrow(agg)) stop("No rows match the requested concentration analysis.")

  group_rows <- list()
  summaries <- list()
  for (idx in split(seq_len(nrow(agg)), agg$period)) {
    x <- agg[idx, , drop = FALSE]
    x <- x[order(-x[[metric]], na.last = TRUE), , drop = FALSE]
    values <- x[[metric]]
    total <- sum(values, na.rm = TRUE)
    shares <- if (is.finite(total) && total != 0) values / total else rep(NA_real_, nrow(x))
    valid <- length(values) > 0 && all(is.finite(values)) && all(values >= 0) && total > 0
    n <- min(top_n, nrow(x))
    hhi <- if (valid) sum(shares^2) else NA_real_
    top_share <- if (valid) sum(shares[seq_len(n)]) else NA_real_
    status <- if (valid) "ok" else "share_metrics_require_nonnegative_values_and_positive_total"
    label <- x[, group, drop = FALSE]
    label$period <- x$period
    label$metric <- metric
    label$value <- values
    label$total <- total
    label$share <- shares
    label$rank <- seq_len(nrow(x))
    label$cumulative_share <- if (valid) cumsum(shares) else rep(NA_real_, nrow(x))
    group_rows[[length(group_rows) + 1L]] <- label[, c(
      "period", group, "metric", "value", "total", "share", "rank", "cumulative_share"
    ), drop = FALSE]
    summaries[[length(summaries) + 1L]] <- data.frame(
      period = x$period[1], metric = metric, total = total,
      group_count = nrow(x), top_n = n, top_n_share = top_share,
      hhi = hhi, effective_group_count = if (is.finite(hhi) && hhi > 0) 1 / hhi else NA_real_,
      status = status, row.names = NULL
    )
  }

  out <- list(
    groups = do.call(rbind, group_rows),
    summary = do.call(rbind, summaries),
    exclusions = exclusions,
    metadata = list(
      group = group, metric = metric, unit = unit,
      formulas = c(top_n_share = "sum of the largest N group shares",
                   hhi = "sum(group shares squared)",
                   effective_group_count = "1 / HHI")
    )
  )
  rownames(out$groups) <- NULL
  rownames(out$summary) <- NULL
  class(out) <- "freight_concentration_result"
  out
}

#' @export
print.freight_concentration_result <- function(x, ...) {
  print(x$summary, ...)
  print(x$groups, ...)
  invisible(x)
}
