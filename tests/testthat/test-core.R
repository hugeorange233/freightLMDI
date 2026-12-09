test_that("log mean handles equal and unequal values", {
  expect_equal(log_mean(2000, 2000), 2000)
  expect_equal(log_mean(2000, 2160), 2078.973954068438, tolerance = 1e-10)
  expect_error(log_mean(0, 1), "positive")
})

test_that("two-factor LMDI is exact", {
  fit <- lmdi_decompose(c(x = 100, y = 20), c(x = 120, y = 18))
  expect_equal(sum(fit$contributions$contribution), 160, tolerance = 1e-10)
  expect_equal(fit$contributions$contribution[1], 379.0417678398411, tolerance = 1e-10)
  expect_true(fit$diagnostics$passed)
})

test_that("zero and negative inputs are explicit errors", {
  expect_error(lmdi_decompose(c(x = 0), c(x = 1)), "positive")
  expect_error(lmdi_decompose(c(x = -1), c(x = 1)), "positive")
})

test_that("zero-rate proportion comparisons remain defined", {
  d <- data.frame(
    JOB_NO = paste0("J", 1:8),
    ETD = as.Date(rep(c("2025-10-01", "2025-11-01"), each = 4)),
    TEU = 1, 利润 = 100, 箱号 = "C", 退关 = "NO", check.names = FALSE
  )
  out <- compare_periods(d, c("2025-10", "2025-11"))$tests
  z <- out[out$method == "negative_profit_rate_two_proportion_z", ]
  expect_equal(z$effect, 0)
  expect_equal(z$p_value, 1)
  expect_true(is.finite(z$statistic))
})
