freight_default_columns <- function() {
  list(job = "JOB_NO", date = "ETD", teu = "TEU", profit = "利润",
       container = "箱号", cancelled = "退关")
}

resolve_columns <- function(columns = NULL) {
  out <- freight_default_columns()
  if (!is.null(columns)) {
    for (nm in names(columns)) out[[nm]] <- columns[[nm]]
  }
  out
}

require_columns <- function(data, columns, groups = NULL) {
  needed <- unique(c(unlist(columns[c("job", "date", "teu", "profit")]), groups))
  missing <- setdiff(needed, names(data))
  if (length(missing)) stop("Missing columns: ", paste(missing, collapse = ", "))
}

mode_text <- function(x) {
  x <- x[!is.na(x) & trimws(as.character(x)) != ""]
  if (!length(x)) return(NA_character_)
  tb <- table(as.character(x))
  names(tb)[which.max(tb)]
}

percentile_score <- function(x) {
  out <- rep(NA_real_, length(x))
  ok <- is.finite(x)
  n <- sum(ok)
  if (!n) return(out)
  if (n == 1L || length(unique(x[ok])) == 1) {
    out[ok] <- 100
  } else {
    out[ok] <- 100 * (rank(x[ok], ties.method = "average") - 1) / (n - 1)
  }
  out
}

weighted_available_score <- function(score_matrix, weights) {
  apply(score_matrix, 1L, function(s) {
    ok <- is.finite(s) & is.finite(weights) & weights > 0
    if (!any(ok)) return(NA_real_)
    sum(s[ok] * weights[ok]) / sum(weights[ok])
  })
}

coverage_available_score <- function(score_matrix, weights) {
  apply(score_matrix, 1L, function(s) {
    ok <- is.finite(s) & is.finite(weights) & weights > 0
    sum(weights[ok]) / sum(weights[is.finite(weights) & weights > 0])
  })
}

paste_unique <- function(x) {
  x <- unique(x[!is.na(x) & x != ""])
  if (!length(x)) "" else paste(x, collapse = ";")
}
