#' Decompose changes in profit per TEU into mix and within-group effects
#'
#' The grouping variable can represent customers, lanes, departments, or other
#' freight portfolio segments. Effects are expressed in profit per TEU units.
#' @export
freight_mix <- function(data, compare, group, columns = NULL,
                        unit = c("month", "quarter", "year"), min_teu = 0,
                        not_cancelled = TRUE, container_present = TRUE,
                        tol = 1e-8) {
  unit <- match.arg(unit)
  if (missing(group) || length(group) != 1L || is.na(group)) {
    stop("group must be one column name, such as a customer or lane field.")
  }
  if (length(compare) != 2L) stop("compare must contain exactly two period labels.")
  if (length(tol) != 1L || !is.finite(tol) || tol <= 0) stop("tol must be positive.")

  agg <- freight_aggregate(
    data, group = group, columns = columns, unit = unit,
    require_profit = TRUE, min_teu = min_teu,
    not_cancelled = not_cancelled, container_present = container_present
  )
  exclusions <- attr(agg, "exclusions")
  agg <- agg[agg$period %in% compare, , drop = FALSE]
  if (!all(compare %in% agg$period)) stop("Both comparison periods must contain valid rows.")

  total_teu0 <- sum(agg$teu[agg$period == compare[1]])
  total_teu1 <- sum(agg$teu[agg$period == compare[2]])
  total_profit0 <- sum(agg$profit[agg$period == compare[1]])
  total_profit1 <- sum(agg$profit[agg$period == compare[2]])
  overall0 <- total_profit0 / total_teu0
  overall1 <- total_profit1 / total_teu1

  key <- interaction(agg[group], drop = TRUE, lex.order = TRUE)
  rows <- list()
  for (idx in split(seq_len(nrow(agg)), key)) {
    x <- agg[idx, , drop = FALSE]
    label <- x[1, group, drop = FALSE]
    rownames(label) <- NULL
    p0 <- x[x$period == compare[1], , drop = FALSE]
    p1 <- x[x$period == compare[2L], , drop = FALSE]
    observed0 <- nrow(p0) == 1L
    observed1 <- nrow(p1) == 1L
    teu0 <- if (observed0) p0$teu[1] else 0
    teu1 <- if (observed1) p1$teu[1] else 0
    profit0 <- if (observed0) p0$profit[1] else 0
    profit1 <- if (observed1) p1$profit[1] else 0
    share0 <- teu0 / total_teu0
    share1 <- teu1 / total_teu1
    yield0 <- if (observed0) profit0 / teu0 else 0
    yield1 <- if (observed1) profit1 / teu1 else 0
    mix_effect <- (share1 - share0) * (yield0 + yield1) / 2
    within_effect <- (yield1 - yield0) * (share0 + share1) / 2
    status <- if (!observed0) "new_group" else if (!observed1) "exited_group" else "ok"
    rows[[length(rows) + 1L]] <- cbind(label, data.frame(
      period_0 = compare[1], period_1 = compare[2],
      teu_0 = teu0, teu_1 = teu1, profit_0 = profit0, profit_1 = profit1,
      teu_share_0 = share0, teu_share_1 = share1,
      profit_per_teu_0 = yield0, profit_per_teu_1 = yield1,
      mix_effect = mix_effect, within_group_yield_effect = within_effect,
      total_effect = mix_effect + within_effect, status = status,
      row.names = NULL, check.names = FALSE
    ))
  }

  effects <- do.call(rbind, rows)
  effects <- effects[order(-abs(effects$total_effect)), , drop = FALSE]
  rownames(effects) <- NULL
  delta <- overall1 - overall0
  residual <- sum(effects$total_effect) - delta
  scale <- max(1, abs(overall0), abs(overall1), abs(delta))
  relative_error <- abs(residual) / scale
  out <- list(
    groups = effects,
    summary = data.frame(
      period_0 = compare[1], period_1 = compare[2],
      profit_per_teu_0 = overall0, profit_per_teu_1 = overall1,
      delta = delta, mix_effect = sum(effects$mix_effect),
      within_group_yield_effect = sum(effects$within_group_yield_effect),
      residual = residual, relative_error = relative_error,
      passed = relative_error < tol, row.names = NULL
    ),
    exclusions = exclusions,
    metadata = list(
      compare = compare, group = group, unit = unit,
      formula = paste(
        "mix = (share1 - share0) * (yield0 + yield1) / 2;",
        "within = (yield1 - yield0) * (share0 + share1) / 2"
      )
    )
  )
  class(out) <- "freight_mix_result"
  if (relative_error >= tol) warning("Freight mix residual check failed.")
  out
}

#' @export
print.freight_mix_result <- function(x, ...) {
  print(x$summary, ...)
  print(x$groups, ...)
  invisible(x)
}
