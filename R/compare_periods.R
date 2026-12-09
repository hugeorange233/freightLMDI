#' Observational period comparisons with effect sizes and uncertainty
#'
#' Includes a pooled two-proportion z-test with an unpooled Wald interval,
#' Welch's two-sample t-test, and a Wilcoxon rank-sum sensitivity check.
#' These are not randomized A/B tests and do not establish causality.
#' @export
compare_periods <- function(data, compare, group = NULL, columns = NULL,
                            unit = c("month", "quarter", "year"), min_teu = 0,
                            not_cancelled = TRUE, container_present = TRUE) {
  unit <- match.arg(unit)
  if (length(compare) != 2L) stop("compare must contain exactly two period labels.")
  d <- freight_prepare(data, columns, group, unit = unit, require_profit = TRUE,
                       min_teu = min_teu, not_cancelled = not_cancelled,
                       container_present = container_present)
  d <- d[d$.period %in% compare, , drop = FALSE]
  groups <- attr(d, "groups")
  key <- interaction(d[groups], drop = TRUE, lex.order = TRUE)
  results <- list()

  for (idx in split(seq_len(nrow(d)), key)) {
    x <- d[idx, , drop = FALSE]
    label <- x[1, groups, drop = FALSE]
    rownames(label) <- NULL
    x0 <- x$.profit[x$.period == compare[1]]
    x1 <- x$.profit[x$.period == compare[2]]
    n0 <- length(x0)
    n1 <- length(x1)
    if (!n0 || !n1) next
    neg0 <- sum(x0 < 0)
    neg1 <- sum(x1 < 0)
    p0 <- neg0 / n0
    p1 <- neg1 / n1

    effect <- p1 - p0
    pooled_p <- (neg0 + neg1) / (n0 + n1)
    pooled_se <- sqrt(pooled_p * (1 - pooled_p) * (1 / n0 + 1 / n1))
    unpooled_se <- sqrt(p0 * (1 - p0) / n0 + p1 * (1 - p1) / n1)
    critical <- stats::qnorm(0.975)
    if (pooled_se == 0) {
      z_value <- 0
      z_p <- 1
    } else {
      z_value <- effect / pooled_se
      z_p <- 2 * stats::pnorm(-abs(z_value))
    }
    results[[length(results) + 1L]] <- cbind(label, data.frame(
      method = "negative_profit_rate_two_proportion_z",
      period_0 = compare[1], period_1 = compare[2], n_0 = n0, n_1 = n1,
      estimate_0 = p0, estimate_1 = p1, effect = effect,
      conf_low = effect - critical * unpooled_se,
      conf_high = effect + critical * unpooled_se,
      statistic = z_value, p_value = z_p, row.names = NULL
    ))

    tfit <- tryCatch(stats::t.test(x1, x0, var.equal = FALSE), error = function(e) NULL)
    if (!is.null(tfit)) {
      results[[length(results) + 1L]] <- cbind(label, data.frame(
        method = "job_profit_welch_two_sample_t",
        period_0 = compare[1], period_1 = compare[2], n_0 = n0, n_1 = n1,
        estimate_0 = mean(x0), estimate_1 = mean(x1), effect = mean(x1) - mean(x0),
        conf_low = tfit$conf.int[1], conf_high = tfit$conf.int[2],
        statistic = unname(tfit$statistic), p_value = tfit$p.value, row.names = NULL
      ))
    }

    wfit <- tryCatch(suppressWarnings(stats::wilcox.test(x1, x0, exact = FALSE)), error = function(e) NULL)
    if (!is.null(wfit)) {
      results[[length(results) + 1L]] <- cbind(label, data.frame(
        method = "job_profit_wilcoxon_sensitivity",
        period_0 = compare[1], period_1 = compare[2], n_0 = n0, n_1 = n1,
        estimate_0 = stats::median(x0), estimate_1 = stats::median(x1),
        effect = stats::median(x1) - stats::median(x0),
        conf_low = NA_real_, conf_high = NA_real_,
        statistic = unname(wfit$statistic), p_value = wfit$p.value, row.names = NULL
      ))
    }
  }

  out <- if (length(results)) do.call(rbind, results) else data.frame()
  if (nrow(out)) {
    out$p_adjust_bh <- ave(out$p_value, out$method, FUN = function(p) stats::p.adjust(p, "BH"))
    out$significant_05 <- out$p_adjust_bh < 0.05
  }
  list(tests = out, exclusions = attr(d, "exclusions"),
       metadata = list(compare = compare, group = group,
                       interpretation = "Observational before/after comparison, not a randomized experiment; association is not causation."))
}
