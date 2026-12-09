# freightLMDI

面向货代经营明细的 Base R 分析原型：**先用加法贡献定位变化来源，再按实际管理问题选择规模—单位收益分解、期间统计检验和 SVIP 业务初筛。**

> v0.2.0 已调整方法主线：LMDI 是可选工具，不再要求先把业务硬写成多因素连乘。所有贡献均为核算分解，期间比较为观察性分析，不证明因果。

## 为什么先做加法贡献

设票数为 `N`、TEU 为 `Q`、利润为 `P`。下面的恒等式在数学上总成立：

```text
Q = N × Q/N
P = N × Q/N × P/Q
```

但能写成乘积不代表这些因素是相互独立的业务机制。因此，本包默认先回答一个更直接的问题：**哪个部门、客户或航线带来了总量变化？**

```text
Total change = sum of group changes
```

`freight_contribution()` 不需要乘法恒等式，可以处理：

- 正利润、负利润和利润正负转换；
- 新增分组与退出分组；
- 净变化接近零但分组增减相互抵消的情况；
- 利润、TEU 和票数三类指标。

只有管理者确实需要区分“规模”和“单位收益”时，才使用可选 LMDI：

```text
profit = TEU × profit per TEU
```

## 核心功能

- **加法贡献分析**：按部门、客户或其他分组计算两期值、增减、净变化占比和绝对变化占比。
- **可选两因素 LMDI**：`profit = TEU × profit per TEU`，用于明确的规模—单位收益问题。
- **TEU 两因素分解**：`TEU = jobs × TEU per job`，用于票量—票均货量视角。
- **三因素方法示例**：原 `jobs × TEU per job × profit per TEU` 仅保留为显式示例，不作为默认业务模型。
- **期间统计比较**：负利润票率的合并两比例 Z 检验、单票利润 Welch 检验、Wilcoxon 敏感性检查及 BH 校正。
- **SVIP 业务初筛**：利润、TEU、付款和毛利率加权；缺资料时重新归一化可用权重并标记覆盖率。
- **诊断先行**：重复票号、日期、TEU、利润、箱号、退关和排除原因均有独立输出。

## 安装

```r
install.packages("remotes")
remotes::install_github("hugeorange233/freightLMDI")
library(freightLMDI)
```

核心计算仅依赖 Base R、`stats` 和 `utils`。

## 三分钟示例

```r
library(freightLMDI)

operations <- read.csv(
  system.file("extdata", "freight_demo.csv", package = "freightLMDI"),
  check.names = FALSE
)
financial <- read.csv(
  system.file("extdata", "finance_demo.csv", package = "freightLMDI"),
  check.names = FALSE
)

# 1. 数据诊断
freight_validate(operations)

# 2. 默认主分析：哪个部门带来利润增减？
contribution <- freight_contribution(
  operations,
  compare = c("2025-10", "2025-11"),
  metric = "profit",
  group = "销售部门"
)
contribution$summary
contribution$contributions

# 3. 可选视角：规模与单位收益
scale_yield <- freight_lmdi(
  operations,
  compare = c("2025-10", "2025-11"),
  model = "profit",
  group = "销售部门"
)
scale_yield$contributions
scale_yield$totals

# 4. 独立统计检验
period_tests <- compare_periods(
  operations,
  compare = c("2025-10", "2025-11"),
  group = "销售部门"
)
period_tests$tests

# 5. 独立 SVIP 业务初筛
svip <- freight_svip(
  operations,
  financial = financial,
  customer = "代理简称"
)
```

## 默认字段与有效票规则

| 用途 | 默认字段 | 说明 |
|---|---|---|
| 票号 | `JOB_NO` | 使用前检查唯一性；演示真实报表为一行一票，换表后需重新确认 |
| 日期 | `ETD` | 转为日期后按月、季度或年度比较 |
| 箱量 | `TEU` | 缺失和非正值不静默改为零 |
| 利润 | `利润` | 负值保留；缺失值不进入利润模型 |
| 有效票 | `退关`、`箱号` | 默认排除退关 YES 和箱号缺失 |
| 部门 | `销售部门` | 可通过 `group` 修改 |
| 客户 | `代理简称` | SVIP 默认客户键，可通过 `customer` 修改 |

默认规则按顺序应用：排除无效票号和日期、TEU 缺失及非正 TEU、退关和箱号缺失；利润模型额外排除利润缺失。原始数据诊断与顺序排除诊断分别输出。

## 函数分工

| 函数 | 用途 |
|---|---|
| `freight_contribution()` | **默认主入口**：加法贡献、增减方向、净变化及绝对变化占比 |
| `freight_lmdi()` | 可选的两因素规模—收益分解及 TEU 分解 |
| `lmdi_decompose()` | 通用正数乘法恒等式 LMDI-I 引擎 |
| `log_mean()` | 对数平均权重及相等值极限处理 |
| `freight_validate()` | 原始数据质量诊断 |
| `freight_aggregate()` | 先汇总原始量，再计算比率和负利润票率 |
| `compare_periods()` | Z 检验、Welch、Wilcoxon 和 BH 校正 |
| `freight_svip()` | 客户评分、覆盖率、风险和人工复核字段 |

## 加法贡献输出

`freight_contribution()` 返回：

- `summary`：两期总量、总变化、残差及校验状态；
- `contributions`：分组两期值、增减、方向、状态、净变化占比和绝对变化占比；
- `exclusions`：有效样本形成过程；
- `metadata`：比较期间、指标、分组及非因果解释。

新增或退出分组以未观察期间为零参与加法核算，同时保留 `observed_0`、`observed_1` 和 `status`，避免把“未出现”与“真实零值”混为一谈。

当总净变化为零时，净变化占比没有稳定意义，因此返回缺失值；绝对变化占比仍可用于观察各分组波动。贡献率超过 100% 或小于零通常代表分组方向相互抵消。

## LMDI 的适用边界

普通 LMDI 要求两期连乘因素和总量均为正数。以下情况不会强行返回贡献：

- 新增或退出分组；
- 总利润为负；
- 利润发生正负转换；
- 票量或 TEU 总量非正；
- 关键输入缺失。

单票负利润不等于分组不适用；只要分组两期汇总利润及相关因素均为正，仍可进行聚合 LMDI。无论是否适用，加法贡献都可以先用于定位总量变化。

## 统计解释

- LMDI 与加法贡献都是核算分解，不识别因果机制；
- 两比例 Z 检验比较负利润票率，使用合并标准误计算 Z，使用非合并 Wald 区间估计比例差；
- Welch 检验比较单票利润均值，不要求方差相等，但仍可能受极端值影响；
- Wilcoxon 是分布位置的敏感性检查，不直接检验均值；
- 部门多重比较提供 BH 校正结果，但统计显著不等于业务重要。

## 完整演示

```r
source("demo/run_demo.R")
run_demo("freight_input.csv", "demo_results")
```

演示输出包括：数据诊断、整体及部门加法贡献、可选 LMDI、总量与残差、统计检验、SVIP Top 100、排除诊断和运行元数据。真实输入文件由使用者本地提供，仓库不附带。

## 数据安全

`inst/extdata/` 中的 CSV 完全虚构。`.gitignore` 默认排除原始数据目录、演示结果、Excel 文件和普通 CSV，仅保留包内虚构示例。

请勿公开上传：

- 真实原始报表或真实结果工作簿；
- 客户名称、订单、价格和合约信息；
- 真实 SVIP 候选名单；
- 含上述信息的截图、日志、缓存或 Git 历史。

## 验证

- `tests/base_tests.R`：无第三方依赖的冒烟与边界测试；
- `tests/testthat/`：标准包测试；
- 测试覆盖新增、退出、亏损、利润正负转换、零比例和 LMDI 正数边界；
- 真实数据已在本地私有环境执行并用第二实现复算，真实数据本身不进入仓库；
- GitHub Actions 在推送后运行原生 `R CMD check`。

## License

MIT
