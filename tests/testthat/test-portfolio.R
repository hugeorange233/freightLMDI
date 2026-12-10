portfolio_test_data <- function() {
  data.frame(
    JOB_NO = paste0("J", 1:8),
    ETD = as.Date(rep(c("2025-10-01", "2025-11-01"), each = 4)),
    TEU = c(1, 2, 1, 2, 2, 1, 2, 1),
    利润 = c(100, 20, 30, 40, 80, 90, 100, 110),
    箱号 = "C", 退关 = "NO",
    销售部门 = rep(c("D1", "D1", "D2", "D2"), 2),
    check.names = FALSE
  )
}

test_that("freight mix exactly reconciles the overall yield change", {
  d <- portfolio_test_data()
  out <- freight_mix(d, c("2025-10", "2025-11"), group = "销售部门")
  expect_equal(out$summary$profit_per_teu_0, 190 / 6)
  expect_equal(out$summary$profit_per_teu_1, 380 / 6)
  expect_equal(sum(out$groups$total_effect), out$summary$delta, tolerance = 1e-12)
  expect_equal(out$summary$residual, 0, tolerance = 1e-12)
  expect_equal(sum(out$groups$teu_share_0), 1)
  expect_equal(sum(out$groups$teu_share_1), 1)
})

test_that("freight mix supports entering and exiting portfolio groups", {
  d <- portfolio_test_data()
  d$销售部门[d$销售部门 == "D2" & format(d$ETD, "%Y-%m") == "2025-11"] <- "D3"
  out <- freight_mix(d, c("2025-10", "2025-11"), group = "销售部门")
  expect_true(any(out$groups$status == "new_group"))
  expect_true(any(out$groups$status == "exited_group"))
  expect_equal(out$summary$residual, 0, tolerance = 1e-12)
})

test_that("concentration returns shares HHI and effective groups", {
  d <- portfolio_test_data()
  out <- freight_concentration(d, group = "销售部门", unit = "all")
  expect_equal(sum(out$groups$share), 1)
  expect_equal(out$summary$hhi, 0.5)
  expect_equal(out$summary$effective_group_count, 2)
  expect_equal(out$summary$top_n_share, 1)
  expect_true(all(out$groups$rank %in% 1:2))
})
