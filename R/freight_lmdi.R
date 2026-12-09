#' Optional LMDI templates for freight operations
#'
#' model="profit": profit = TEU * profit per TEU (the default business view).
#' model="teu": TEU = jobs * TEU per job.
#' model="profit_three_factor": a method demonstration using jobs, TEU per job,
#' and profit per TEU. The three-factor identity is definitional and should not
#' be interpreted as three independent causal drivers.
#' @export
freight_lmdi <- function(data, compare,
                         model = c("profit", "teu", "profit_three_factor"),
                         group = NULL, columns = NULL,
                         unit = c("month", "quarter", "year"),
                         min_teu = 0, not_cancelled = TRUE,
                         container_present = TRUE) {
  model <- match.arg(model)
  unit <- match.arg(unit)
  if (length(compare) != 2L) stop("compare must contain exactly two period labels.")
  agg <- freight_aggregate(
    data, group = group, columns = columns, unit = unit,
    require_profit = model != "teu", min_teu = min_teu,
    not_cancelled = not_cancelled, container_present = container_present
  )
  groups <- attr(agg, "groups")
  agg <- agg[agg$period %in% compare, , drop = FALSE]
  if (!nrow(agg)) stop("No rows match the requested comparison periods.")

  key <- interaction(agg[groups], drop = TRUE, lex.order = TRUE)
  contributions <- list()
  totals <- list()
  diagnostics <- list()

  for (idx in split(seq_len(nrow(agg)), key)) {
    x <- agg[idx, , drop = FALSE]
    label <- x[1, groups, drop = FALSE]
    rownames(label) <- NULL
    p0 <- x[x$period == compare[1], , drop = FALSE]
    p1 <- x[x$period == compare[2], , drop = FALSE]
    status <- if (!nrow(p0)) "new_group" else if (!nrow(p1)) "exited_group" else "ok"
    target <- if (model == "teu") "teu" else "profit"

    make_total <- function(status, delta = NA_real_, residual = NA_real_,
                           relative_error = NA_real_) {
      cbind(label, data.frame(
        period_0 = compare[1], period_1 = compare[2], model = model,
        value_0 = if (nrow(p0)) p0[[target]][1] else NA_real_,
        value_1 = if (nrow(p1)) p1[[target]][1] else NA_real_,
        delta = delta, residual = residual, relative_error = relative_error,
        status = status, row.names = NULL, check.names = FALSE
      ))
    }

    if (status != "ok") {
      totals[[length(totals) + 1L]] <- make_total(status)
      next
    }

    target0 <- p0[[target]][1]
    target1 <- p1[[target]][1]
    if (model == "teu") {
      x0 <- c(job_count = p0$job_count[1], teu_per_job = p0$teu_per_job[1])
      x1 <- c(job_count = p1$job_count[1], teu_per_job = p1$teu_per_job[1])
      identity <- "TEU = job_count * TEU_per_job"
    } else if (model == "profit") {
      x0 <- c(teu = p0$teu[1], profit_per_teu = p0$profit_per_teu[1])
      x1 <- c(teu = p1$teu[1], profit_per_teu = p1$profit_per_teu[1])
      identity <- "profit = TEU * profit_per_TEU"
    } else {
      x0 <- c(job_count = p0$job_count[1], teu_per_job = p0$teu_per_job[1],
              profit_per_teu = p0$profit_per_teu[1])
      x1 <- c(job_count = p1$job_count[1], teu_per_job = p1$teu_per_job[1],
              profit_per_teu = p1$profit_per_teu[1])
      identity <- "profit = job_count * TEU_per_job * profit_per_TEU"
    }

    if (any(!is.finite(c(x0, x1))) || any(c(x0, x1) <= 0) ||
        !is.finite(target0) || !is.finite(target1) || target0 <= 0 || target1 <= 0) {
      status <- if (model != "teu" && sign(target0) != sign(target1)) {
        "profit_sign_change"
      } else {
        "nonpositive_aggregate"
      }
      totals[[length(totals) + 1L]] <- make_total(status, target1 - target0)
      next
    }

    fit <- lmdi_decompose(x0, x1)
    contributions[[length(contributions) + 1L]] <- cbind(
      label,
      data.frame(period_0 = compare[1], period_1 = compare[2], model = model,
                 fit$contributions, row.names = NULL, check.names = FALSE)
    )
    totals[[length(totals) + 1L]] <- make_total(
      status, target1 - target0, fit$diagnostics$residual,
      fit$diagnostics$relative_error
    )
    diagnostics[[length(diagnostics) + 1L]] <- cbind(
      label, data.frame(model = model, identity = identity), fit$diagnostics
    )
  }

  out <- list(
    contributions = if (length(contributions)) do.call(rbind, contributions) else data.frame(),
    totals = do.call(rbind, totals),
    diagnostics = if (length(diagnostics)) do.call(rbind, diagnostics) else data.frame(),
    exclusions = attr(agg, "exclusions"),
    metadata = list(
      compare = compare, model = model, group = group, unit = unit,
      interpretation = paste(
        "Optional accounting decomposition under a selected multiplicative identity.",
        "Factors are not independent causal drivers; use additive contribution first."
      )
    )
  )
  class(out) <- "freight_lmdi_result"
  out
}

#' @export
print.freight_lmdi_result <- function(x, ...) {
  print(x$totals, ...)
  if (nrow(x$contributions)) print(x$contributions, ...)
  invisible(x)
}
