# Base-R smoke tests; also runnable without testthat.
stopifnot(abs(log_mean(2000, 2160) - 2078.973954068438) < 1e-8)
stopifnot(log_mean(2000, 2000) == 2000)

x0 <- c(x = 100, y = 20)
x1 <- c(x = 120, y = 18)
fit <- lmdi_decompose(x0, x1)
stopifnot(abs(sum(fit$contributions$contribution) - 160) < 1e-8)
stopifnot(abs(fit$contributions$contribution[1] - 379.0417678398411) < 1e-8)
stopifnot(inherits(try(lmdi_decompose(c(x = 0), c(x = 1)), silent = TRUE), "try-error"))

demo <- data.frame(
  JOB_NO = paste0("J", 1:16),
  ETD = as.Date(rep(c("2025-10-05", "2025-11-05"), each = 8)),
  TEU = c(1, 2, 2, 1, 2, 1, 1, 2, 2, 2, 3, 1, 2, 2, 1, 3),
  利润 = c(100, -20, 80, 60, 120, 50, 70, 90, 130, 40, 100, 80, 150, 60, 90, 110),
  箱号 = "CONTAINER",
  退关 = "NO",
  代理简称 = rep(c("A", "A", "B", "B"), 4),
  销售部门 = rep(c("D1", "D1", "D2", "D2"), 4),
  check.names = FALSE
)

v <- freight_validate(demo)
stopifnot(nrow(v) >= 8)
a <- freight_aggregate(demo, group = "销售部门", unit = "month")
stopifnot(nrow(a) == 4, all(a$job_count == 4), all(is.finite(a$profit_per_job)))

fc <- freight_contribution(demo, c("2025-10", "2025-11"), group = "销售部门")
stopifnot(nrow(fc$contributions) == 2, fc$summary$delta == 210,
          abs(fc$summary$residual) < 1e-10,
          all(fc$contributions$delta[match(c("D1", "D2"), fc$contributions$销售部门)] == c(130, 80)))

changed <- demo
changed$销售部门[changed$销售部门 == "D2" & format(changed$ETD, "%Y-%m") == "2025-11"] <- "D3"
fc_change <- freight_contribution(changed, c("2025-10", "2025-11"), group = "销售部门")
stopifnot(any(fc_change$contributions$status == "new_group"),
          any(fc_change$contributions$status == "exited_group"),
          abs(fc_change$summary$residual) < 1e-10)

sign_demo <- demo
sign_demo$利润[1:4] <- -100
sign_demo$利润[9:12] <- 100
fc_sign <- freight_contribution(sign_demo, c("2025-10", "2025-11"), group = "销售部门")
stopifnot(abs(fc_sign$summary$residual) < 1e-10,
          all(fc_sign$contributions$status == "ok"))
fl_sign <- freight_lmdi(sign_demo, c("2025-10", "2025-11"), model = "profit", group = "销售部门")
stopifnot(any(fl_sign$totals$status == "profit_sign_change"))

fl <- freight_lmdi(demo, c("2025-10", "2025-11"), model = "profit", group = "销售部门")
stopifnot(nrow(fl$contributions) == 4, all(fl$totals$status == "ok"),
          all(fl$contributions$factor %in% c("teu", "profit_per_teu")))
legacy <- freight_lmdi(demo, c("2025-10", "2025-11"), model = "profit_three_factor", group = "销售部门")
stopifnot(nrow(legacy$contributions) == 6)

mix <- freight_mix(demo, c("2025-10", "2025-11"), group = "销售部门")
stopifnot(nrow(mix$groups) == 2, abs(mix$summary$residual) < 1e-10,
          abs(sum(mix$groups$total_effect) - mix$summary$delta) < 1e-10)
mix_change <- freight_mix(changed, c("2025-10", "2025-11"), group = "销售部门")
stopifnot(any(mix_change$groups$status == "new_group"),
          any(mix_change$groups$status == "exited_group"),
          abs(mix_change$summary$residual) < 1e-10)

concentration <- freight_concentration(demo, group = "销售部门", unit = "all")
stopifnot(nrow(concentration$summary) == 1,
          abs(sum(concentration$groups$share) - 1) < 1e-10,
          abs(concentration$summary$hhi - 0.5) < 1e-10,
          abs(concentration$summary$top_n_share - 1) < 1e-10,
          abs(concentration$summary$effective_group_count - 2) < 1e-10)

sv <- freight_svip(demo, customer = "代理简称")
stopifnot(nrow(sv) == 2, all(is.finite(sv$composite_score)))
cp <- compare_periods(demo, c("2025-10", "2025-11"), group = "销售部门")
stopifnot(nrow(cp$tests) == 6, all(is.finite(cp$tests$p_value)),
          all(cp$tests$p_value >= 0 & cp$tests$p_value <= 1))
cat("ALL BASE TESTS PASSED\n")
