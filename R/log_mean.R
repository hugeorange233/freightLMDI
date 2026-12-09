#' Logarithmic mean
#'
#' Computes L(a,b)=(b-a)/(ln(b)-ln(a)) for positive values. Values that are
#' equal or numerically close use the limiting arithmetic approximation.
#' @export
log_mean <- function(a, b) {
  if (!is.numeric(a) || !is.numeric(b)) stop("a and b must be numeric.")
  n <- max(length(a), length(b))
  if (n < 1L) stop("a and b must not be empty.")
  a <- rep_len(a, n)
  b <- rep_len(b, n)
  if (any(!is.finite(a)) || any(!is.finite(b))) stop("a and b must be finite.")
  if (any(a <= 0) || any(b <= 0)) stop("The logarithmic mean requires positive values.")

  out <- numeric(n)
  near <- abs(b - a) <= 1e-10 * pmax(1, abs(a), abs(b))
  out[near] <- (a[near] + b[near]) / 2
  if (any(!near)) {
    aa <- a[!near]
    bb <- b[!near]
    out[!near] <- (bb - aa) / log(bb / aa)
  }
  out
}
