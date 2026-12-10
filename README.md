# freightLMDI

面向国际货代经营数据的 R 工具包，提供票量、TEU、利润、客户／航线结构、集中度、期间比较和 SVIP 候选评分。

包名为兼容既有安装保持 `freightLMDI`，当前版本 **0.3.0**。核心接口使用 Base R 数据框，仅依赖 `stats` 和 `utils`。

## 功能总览

| 业务任务 | 函数 | 主要输出 |
|---|---|---|
| 数据质量检查 | `freight_validate()` | 缺失、重复、非正 TEU、负利润票、退关和箱号检查 |
| 经营 KPI 汇总 | `freight_aggregate()` | 票数、TEU、利润、票均 TEU、单票利润、单 TEU 利润、负利润票率 |
| 两期变化贡献 | `freight_contribution()` | 部门／客户／航线变化额、净变化占比、绝对变化占比、新增和退出状态 |
| 客户／航线结构分析 | `freight_mix()` | TEU 结构效应、组内单位收益效应、整体单 TEU 利润变化 |
| 业务集中度 | `freight_concentration()` | 客户／航线份额、Top N 份额、HHI、有效分组数 |
| LMDI 分解 | `freight_lmdi()` | 票数、票均 TEU、单 TEU 利润等因素贡献 |
| 两期统计比较 | `compare_periods()` | 两比例 Z、Welch、Wilcoxon、置信区间和 BH 校正 |
| SVIP 候选评分 | `freight_svip()` | 利润、TEU、付款和毛利率评分，覆盖率与风险标记 |

## 安装

```r
remotes::install_github("hugeorange233/freightLMDI")
library(freightLMDI)
```

## 快速开始

```r
operations <- read.csv(
  system.file("extdata", "freight_demo.csv", package = "freightLMDI"),
  check.names = FALSE
)

compare <- c("2025-10", "2025-11")

# 月度部门经营指标
kpi <- freight_aggregate(
  operations,
  group = "销售部门",
  unit = "month"
)

# 哪个部门带来了利润变化？
profit_change <- freight_contribution(
  operations,
  compare = compare,
  metric = "profit",
  group = "销售部门"
)
profit_change$summary
profit_change$contributions

# 单 TEU 利润变化来自部门结构，还是各部门自身收益变化？
portfolio <- freight_mix(
  operations,
  compare = compare,
  group = "销售部门"
)
portfolio$summary
portfolio$groups

# 客户 TEU 集中度
concentration <- freight_concentration(
  operations,
  group = "代理简称",
  metric = "teu",
  unit = "all",
  top_n = 5
)
concentration$summary
```

将 `group` 换成数据中的客户、航线、船东、口岸或业务部门字段，即可使用同一套计算流程。

## 经营指标与公式

### 1. 票量、箱量与收益

记票数为 `J`、TEU 为 `Q`、利润为 `P`、负利润票数为 `J_loss`：

```text
票均 TEU     = Q / J
单票利润     = P / J
单 TEU 利润  = P / Q
负利润票率   = J_loss / J
```

`freight_aggregate()` 先汇总票数和原始量，再计算比率。输出字段包括：

- `job_count`、`teu`、`profit`；
- `teu_per_job`、`profit_per_job`、`profit_per_teu`；
- `negative_profit_jobs`、`negative_profit_rate`；
- `active_months`。

### 2. 两期变化贡献

对业务分组 `g`：

```text
group_delta_g = value_g1 - value_g0
total_delta   = sum_g(group_delta_g)
net_share_g   = group_delta_g / total_delta
abs_share_g   = abs(group_delta_g) / sum_g(abs(group_delta_g))
```

```r
result <- freight_contribution(
  operations,
  compare = c("2025-10", "2025-11"),
  metric = "teu",             # "profit"、"teu" 或 "job_count"
  group = "销售部门"
)
```

`status` 可取：

- `ok`：两期均有观察；
- `new_group`：仅报告期出现；
- `exited_group`：仅基期出现。

当总净变化接近零时，优先使用变化额和 `share_of_absolute_change`。

### 3. 客户／航线结构效应

令：

- `s_g0`、`s_g1`：分组在两期的 TEU 份额；
- `y_g0`、`y_g1`：分组在两期的单 TEU 利润；
- 整体单 TEU 利润为 `Y_t = sum_g(s_gt * y_gt)`。

每个分组的两项效应为：

```text
mix_effect_g = (s_g1 - s_g0) * (y_g0 + y_g1) / 2

within_group_yield_effect_g
             = (y_g1 - y_g0) * (s_g0 + s_g1) / 2

total_effect_g = mix_effect_g + within_group_yield_effect_g
```

所有分组效应之和等于整体单 TEU 利润变化：

```text
Y_1 - Y_0 = sum_g(total_effect_g)
```

```r
# 客户结构
customer_mix <- freight_mix(
  operations,
  compare = c("2025-10", "2025-11"),
  group = "代理简称"
)

# 如果表中有航线字段，可直接替换 group
# lane_mix <- freight_mix(operations, compare, group = "航线")
```

输出中的效应单位与 `profit_per_teu` 一致。`mix_effect` 衡量 TEU 份额变化对应的部分，`within_group_yield_effect` 衡量组内单 TEU 收益变化对应的部分。

### 4. 客户／航线集中度

对非负业务指标份额 `s_g`：

```text
Top N Share          = sum of the largest N group shares
HHI                  = sum_g(s_g^2)
Effective Group Count = 1 / HHI
```

```r
customer_concentration <- freight_concentration(
  operations,
  group = "代理简称",
  metric = "teu",            # 也可使用 "job_count" 或 "profit"
  period = c("2025-10", "2025-11"),
  unit = "month",
  top_n = 10
)
```

返回：

- `groups`：各分组值、份额、排名和累计份额；
- `summary`：总分组数、Top N 份额、HHI、有效分组数和状态。

HHI 与 Top N 份额要求分组值非负且总量为正。含负利润分组的利润数据会保留明细，并返回状态提示；箱量和票数集中度可直接计算。

### 5. LMDI 分解

内置三种货代指标恒等式：

```text
profit = TEU * profit_per_teu
TEU    = job_count * teu_per_job
profit = job_count * teu_per_job * profit_per_teu
```

对总量 `S = prod_i(x_i)`，因素贡献为：

```text
L = (S_1 - S_0) / (log(S_1) - log(S_0))
contribution_i = L * log(x_i1 / x_i0)
```

```r
profit_lmdi <- freight_lmdi(
  operations,
  compare = c("2025-10", "2025-11"),
  model = "profit",
  group = "销售部门"
)

teu_lmdi <- freight_lmdi(
  operations,
  compare = c("2025-10", "2025-11"),
  model = "teu",
  group = "销售部门"
)
```

普通 LMDI 要求两期因素及总量为正。其他情况在 `totals$status` 中返回 `new_group`、`exited_group`、`nonpositive_aggregate` 或 `profit_sign_change`。

通用接口：

```r
fit <- lmdi_decompose(
  x0 = c(price = 100, volume = 20),
  x1 = c(price = 120, volume = 18)
)
fit$contributions
fit$diagnostics
```

## 期间统计比较

```r
tests <- compare_periods(
  operations,
  compare = c("2025-10", "2025-11"),
  group = "销售部门"
)
tests$tests
```

| 指标 | 方法 | 效果量 |
|---|---|---|
| 负利润票率 | 合并两比例 Z 检验 | 报告期比例－基期比例 |
| 单票利润均值 | Welch 两样本 t 检验 | 报告期均值－基期均值 |
| 单票利润分布 | Wilcoxon rank-sum 敏感性检查 | 同时输出两期中位数 |

比例差使用非合并 Wald 区间，均值差使用 Welch 置信区间。部门比较按方法提供 BH 校正 P 值。

## SVIP 候选评分

默认权重：

```text
利润 40% + TEU 30% + 付款 20% + 毛利率 10%
```

```r
candidates <- freight_svip(
  operations = operations,
  customer = "代理简称",
  top_n = 100
)
```

如有财务参考表：

```r
finance <- read.csv(
  system.file("extdata", "finance_demo.csv", package = "freightLMDI"),
  check.names = FALSE
)

candidates <- freight_svip(
  operations = operations,
  financial = finance,
  customer = "代理简称",
  financial_customer = "集团代码"
)
```

缺少付款或毛利率时，程序对可用权重重新归一化。输出包括：

- 各维度分数、综合分数和候选标签；
- `score_coverage` 分数覆盖率；
- 负利润、负毛利率、新客户和维度缺失等风险标记；
- `finance_review` 和 `final_svip` 人工复核字段。

## 字段映射

默认字段：

| 逻辑字段 | 默认列名 |
|---|---|
| 票号 | `JOB_NO` |
| 日期 | `ETD` |
| TEU | `TEU` |
| 利润 | `利润` |
| 箱号 | `箱号` |
| 退关 | `退关` |

其他报表可通过 `columns` 映射：

```r
columns <- list(
  job = "order_id",
  date = "departure_date",
  teu = "teu",
  profit = "gross_profit",
  container = "container_id",
  cancelled = "is_cancelled"
)

result <- freight_contribution(
  operations,
  compare = c("2025-10", "2025-11"),
  group = "customer",
  columns = columns
)
```

所有主要函数支持 `min_teu`、`not_cancelled` 和 `container_present` 参数，并返回排除原因。

## 本地完整演示

```r
source("demo/run_demo.R")
run_demo("/secure/path/private_input.csv", "/secure/path/demo_results")
```

演示输出 19 份 CSV，覆盖数据诊断、经营贡献、LMDI、统计检验、SVIP、部门结构效应和客户集中度。

## 数据安全

`inst/extdata/` 中的 CSV 完全虚构。`.gitignore` 排除 Excel、普通 CSV、原始数据目录和演示结果，仅保留包内虚构示例。

请勿公开上传真实订单、客户名称、价格、合约、候选名单、结果工作簿或包含上述信息的日志与 Git 历史。

## 测试

```r
# 无第三方依赖的测试
source("tests/base_tests.R")

# 标准包测试
testthat::test_dir("tests/testthat")

# 原生包检查
# R CMD check .
```

测试覆盖对数平均、LMDI 残差、两期贡献、新增与退出分组、利润正负转换、结构效应、集中度、零比例检验和 SVIP 评分。

## License

MIT
