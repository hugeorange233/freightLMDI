#' Additive contribution analysis for freight operations
#'
#' This is the default business diagnostic: total change equals the sum of
#' group changes. It does not require a multiplicative identity and remains
#' valid for losses, sign changes, new groups, and exited groups.
#' @export
freight_contribution <- function(data, compare, group = NULL,
                                 metric = c("profit", "teu", "job_count"),
                                 columns = NULL, unit = c("month", "quarter", "year"),
                                 min_teu = 0, not_cancelled = TRUE,
                                 container_present = TRUE, tol = 1e-8) {
  metric <- match.arg(metric)
  unit <- match.arg(unit)
  if (length(compare) != 2L) stop("compare must contain exactly two period labels.")
  if (length(tol) != 1L || !is.finite(tol) || tol <= 0) stop("tol must be positive.")

  agg <- freight_aggregate(
    data, group = group, columns = columns, unit = unit,
    require_profit = metric == "profit", min_teu = min_teu,
    not_cancelled = not_cancelled, container_present = container_present
  )
  groups <- attr(agg, "groups")
  agg <- agg[agg$period %in% compare, , drop = FALSE]
  if (!nrow(agg)) stop("No rows match the requested comparison periods.")

  total0 <- sum(agg[[metric]][agg$period == compare[1]], na.rm = TRUE)
  total1 <- sum(agg[[metric]][agg$period == compare[2]], na.rm = TRUE)
  total_delta <- total1 - total0
  key <- interaction(agg[groups], drop = TRUE, lex.order = TRUE)
  rows <- list()

  for (idx in split(seq_len(nrow(agg)), key)) {
    x <- agg[idx, , drop = FALSE]
    label <- x[1, groups, drop = FALSE]
    rownames(label) <- NULL
    p0 <- x[x$period == compare[1], , drop = FALSE]
    p1 <- x[x$period == compare[2], , drop = FALSE]
    observed0 <- nrow(p0) == 1L
    observed1 <- nrow(p1) == 1L
    value0 <- if (observed0) p0[[metric]][1] else 0
    value1 <- if (observed1) p1[[metric]][1] else 0
    status <- if (!observed0) "new_group" else if (!observed1) "exited_group" else "ok"
    rows[[length(rows) + 1L]] <- cbind(label, data.frame(
      period_0 = compare[1], period_1 = compare[2], metric = metric,
      observed_0 = observed0, observed_1 = observed1,
      value_0 = value0, value_1 = value1, delta = value1 - value0,
      status = status, row.names = NULL, check.names = FALSE
    ))
  }

  contributions <- do.call(rbind, rows)
  rownames(contributions) <- NULL
  absolute_change <- sum(abs(contributions$delta))
  contributions$share_of_net_change <- if (abs(total_delta) > .Machine$double.eps) {
    contributions$delta / total_delta
  } else {
    rep(NA_real_, nrow(contributions))
  }
  contributions$share_of_absolute_change <- if (absolute_change > 0) {
    abs(contributions$delta) / absolute_change
  } else {
    rep(NA_real_, nrow(contributions))
  }
  contributions$direction <- ifelse(contributions$delta > 0, "increase",
                                    ifelse(contributions$delta < 0, "decrease", "flat"))
  contributions <- contributions[order(-abs(contributions$delta)), , drop = FALSE]
  rownames(contributions) <- NULL

  residual <- sum(contributions$delta) - total_delta
  scale <- max(1, abs(total0), abs(total1), abs(total_delta))
  relative_error <- abs(residual) / scale
  out <- list(
    contributions = contributions,
    summary = data.frame(
      metric = metric, period_0 = compare[1], period_1 = compare[2],
      value_0 = total0, value_1 = total1, delta = total_delta,
      residual = residual, relative_error = relative_error,
      passed = relative_error < tol, row.names = NULL
    ),
    exclusions = attr(agg, "exclusions"),
    metadata = list(
      compare = compare, metric = metric, group = group, unit = unit,
      identity = "Total change = sum of group changes",
      interpretation = paste(
        "Additive accounting contribution, not causal attribution.",
        "New and exited groups use zero for the unobserved period;"
      )
    )
  )
  class(out) <- "freight_contribution_result"
  if (relative_error >= tol) warning("Additive contribution residual check failed.")
  out
}

#' @export
print.freight_contribution_result <- function(x, ...) {
  print(x$summary, ...)
  print(x$contributions, ...)
  invisible(x)
}
