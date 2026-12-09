#' Exact LMDI decomposition for a multiplicative identity
#'
#' x0 and x1 are named positive numeric vectors. The identity is
#' S=prod(x). Contributions sum exactly to S1-S0 up to floating-point error.
#' @export
lmdi_decompose <- function(x0, x1, tol = 1e-8) {
  if (!is.numeric(x0) || !is.numeric(x1)) stop("x0 and x1 must be numeric.")
  if (length(x0) != length(x1) || length(x0) < 1L) {
    stop("x0 and x1 must have the same non-zero length.")
  }
  if (is.null(names(x0)) || any(names(x0) == "")) {
    stop("x0 and x1 must have informative factor names.")
  }
  if (!identical(names(x0), names(x1))) {
    stop("Factor names and order must be identical in x0 and x1.")
  }
  if (any(!is.finite(x0)) || any(!is.finite(x1))) stop("Factors must be finite.")
  if (any(x0 <= 0) || any(x1 <= 0)) {
    stop("Standard LMDI requires strictly positive factors; zero/negative cases must be handled explicitly.")
  }

  S0 <- unname(prod(x0))
  S1 <- unname(prod(x1))
  delta <- S1 - S0
  L <- log_mean(S0, S1)
  log_change <- log(x1 / x0)
  contribution <- L * log_change
  residual <- unname(sum(contribution) - delta)
  scale <- max(1, abs(S0), abs(S1), abs(delta))
  relative_error <- abs(residual) / scale
  near_zero_delta <- abs(delta) <= tol * scale

  result <- data.frame(
    factor = names(x0),
    value_0 = as.numeric(x0),
    value_1 = as.numeric(x1),
    log_change = as.numeric(log_change),
    contribution = as.numeric(contribution),
    contribution_pct = if (near_zero_delta) NA_real_ else as.numeric(100 * contribution / delta),
    row.names = NULL,
    check.names = FALSE
  )

  out <- list(
    contributions = result,
    totals = data.frame(value_0 = S0, value_1 = S1, delta = delta),
    diagnostics = data.frame(
      log_mean_weight = L,
      residual = residual,
      relative_error = relative_error,
      passed = relative_error < tol,
      contribution_rate_available = !near_zero_delta
    ),
    metadata = list(method = "LMDI-I", identity = "S = prod(x)", tolerance = tol)
  )
  class(out) <- "lmdi_result"
  if (relative_error >= tol) warning("LMDI residual check failed.")
  out
}

#' @export
print.lmdi_result <- function(x, ...) {
  print(x$contributions, ...)
  invisible(x)
}
