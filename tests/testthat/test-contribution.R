# Shared small freight fixture for contribution tests.
freight_test_data <- function() {
  data.frame(
    JOB_NO = paste0("J", 1:8),
    ETD = as.Date(rep(c("2025-10-01", "2025-11-01"), each = 4)),
    TEU = c(1, 2, 1, 2, 2, 1, 2, 1),
    利润 = c(-100, 20, 30, 40, 80, 90, 100, 110),
    箱号 = "C", 退关 = "NO",
    销售部门 = rep(c("D1", "D1", "D2", "D2"), 2),
    check.names = FALSE
  )
}

test_that("additive contribution handles losses and sign changes", {
  d <- freight_test_data()
  out <- freight_contribution(d, c("2025-10", "2025-11"), group = "销售部门")
  expect_equal(out$summary$delta, 390)
  expect_equal(out$summary$residual, 0, tolerance = 1e-12)
  expect_true(all(out$contributions$status == "ok"))
  expect_equal(sum(out$contributions$share_of_absolute_change), 1)
})

test_that("additive contribution supports entering and exiting groups", {
  d <- freight_test_data()
  d$销售部门[d$销售部门 == "D2" & format(d$ETD, "%Y-%m") == "2025-11"] <- "D3"
  out <- freight_contribution(d, c("2025-10", "2025-11"), group = "销售部门")
  expect_true(any(out$contributions$status == "new_group"))
  expect_true(any(out$contributions$status == "exited_group"))
  expect_equal(out$summary$residual, 0, tolerance = 1e-12)
})

test_that("default profit LMDI uses the two-factor scale-yield view", {
  d <- freight_test_data()
  d$利润[d$销售部门 == "D1"] <- abs(d$利润[d$销售部门 == "D1"])
  out <- freight_lmdi(d, c("2025-10", "2025-11"), model = "profit", group = "销售部门")
  expect_true(all(out$contributions$factor %in% c("teu", "profit_per_teu")))
  expect_equal(nrow(out$contributions), 4)
  expect_true(all(out$totals$status == "ok"))
})
