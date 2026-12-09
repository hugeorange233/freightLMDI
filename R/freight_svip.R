#' Broad, explainable SVIP candidate scoring
#'
#' Missing dimensions are re-weighted rather than treated as automatic failure.
#' The result is a candidate list for human review, not an automatic final SVIP.
#' @export
freight_svip <- function(operations, financial = NULL, customer = "代理简称",
                         financial_customer = "集团代码", columns = NULL,
                         start = NULL, end = NULL,
                         weights = c(profit = 0.40, teu = 0.30, payment = 0.20, margin = 0.10),
                         candidate_score = 80, develop_score = 65, observe_score = 50,
                         min_active_months = 6, top_n = NULL) {
  if (!customer %in% names(operations)) stop("Customer column not found: ", customer)
  if (any(weights < 0) || sum(weights) <= 0) stop("Weights must be non-negative and sum to more than zero.")

  agg <- freight_aggregate(operations, group = customer, columns = columns,
                           start = start, end = end, unit = "all",
                           require_profit = TRUE)
  names(agg)[names(agg) == customer] <- "customer"
  agg$profit_rank <- rank(-agg$profit, ties.method = "min")
  agg$teu_rank <- rank(-agg$teu, ties.method = "min")
  agg$profit_score <- percentile_score(agg$profit)
  agg$teu_score <- percentile_score(agg$teu)
  agg$payment_score <- NA_real_
  agg$margin_score <- NA_real_
  agg$margin <- NA_real_
  agg$payment_grade <- NA_character_

  if (!is.null(financial)) {
    if (!financial_customer %in% names(financial)) stop("Financial customer key not found.")
    f <- financial
    f$.customer <- as.character(f[[financial_customer]])
    payment_col <- if ("付款等级" %in% names(f)) "付款等级" else if ("payment_grade" %in% names(f)) "payment_grade" else NULL
    margin_col <- if ("毛利率" %in% names(f)) "毛利率" else if ("margin" %in% names(f)) "margin" else NULL
    if (!is.null(payment_col)) {
      grade_map <- c(A = 100, B = 80, C = 60, D = 30)
      f$.payment_grade <- toupper(trimws(as.character(f[[payment_col]])))
      f$.payment_score <- unname(grade_map[f$.payment_grade])
    }
    if (!is.null(margin_col)) f$.margin <- suppressWarnings(as.numeric(f[[margin_col]]))
    keep <- c(".customer", ".payment_grade", ".payment_score", ".margin")
    keep <- keep[keep %in% names(f)]
    f <- f[keep]
    agg <- merge(agg, f, by.x = "customer", by.y = ".customer", all.x = TRUE, sort = FALSE)
    if (".payment_grade" %in% names(agg)) agg$payment_grade <- agg$.payment_grade
    if (".payment_score" %in% names(agg)) agg$payment_score <- agg$.payment_score
    if (".margin" %in% names(agg)) agg$margin <- agg$.margin
    agg$margin_score <- percentile_score(agg$margin)
  }

  score_names <- c("profit", "teu", "payment", "margin")
  weights <- weights[score_names]
  weights[is.na(weights)] <- 0
  score_matrix <- as.matrix(agg[paste0(score_names, "_score")])
  colnames(score_matrix) <- score_names
  agg$composite_score <- weighted_available_score(score_matrix, weights)
  agg$score_coverage <- coverage_available_score(score_matrix, weights)
  agg$system_candidate <- ifelse(is.na(agg$composite_score), "insufficient_data",
    ifelse(agg$composite_score >= candidate_score, "候选SVIP",
      ifelse(agg$composite_score >= develop_score, "重点培育",
        ifelse(agg$composite_score >= observe_score, "持续观察", "普通客户"))))

  agg$new_customer_flag <- agg$active_months < min_active_months
  agg$risk_flag <- apply(agg, 1L, function(r) {
    flags <- c(
      if (is.finite(as.numeric(r["profit"])) && as.numeric(r["profit"]) < 0) "negative_profit",
      if (is.finite(as.numeric(r["margin"])) && as.numeric(r["margin"]) < 0) "negative_margin",
      if (isTRUE(as.logical(r["new_customer_flag"]))) "new_customer",
      if (as.numeric(r["score_coverage"]) < 1) "missing_dimensions"
    )
    paste_unique(flags)
  })
  agg$data_flag <- ifelse(agg$score_coverage >= 0.999, "完整", "部分维度缺失，结果供业务初筛")
  agg$finance_review <- "待复核"
  agg$final_svip <- NA_character_

  for (nm in c("代理英文名", "代理中文名", "代理国家", "销售部门")) {
    if (nm %in% names(operations)) {
      meta <- aggregate(operations[[nm]], list(customer = as.character(operations[[customer]])), mode_text)
      names(meta)[2] <- nm
      agg <- merge(agg, meta, by = "customer", all.x = TRUE, sort = FALSE)
    }
  }

  agg <- agg[order(-agg$composite_score, -agg$profit, na.last = TRUE), , drop = FALSE]
  if (!is.null(top_n)) agg <- utils::head(agg, top_n)
  keep <- c("customer", "代理英文名", "代理中文名", "代理国家", "销售部门",
            "job_count", "teu", "profit", "teu_per_job", "profit_per_teu",
            "negative_profit_jobs", "negative_profit_rate", "active_months",
            "profit_rank", "profit_score", "teu_rank", "teu_score", "margin", "margin_score",
            "payment_grade", "payment_score", "composite_score", "score_coverage",
            "new_customer_flag", "risk_flag", "data_flag", "system_candidate",
            "finance_review", "final_svip")
  agg[intersect(keep, names(agg))]
}
