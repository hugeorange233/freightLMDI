# freightLMDI

货代业务的**加法贡献分析、可选 LMDI、期间统计比较与 SVIP 候选评分**工具包。

当前版本：**0.2.0**。公开仓库仅包含源码和完全虚构的小型示例，不包含任何真实客户、订单、价格或经营结果。

## 这次为什么改成“加法优先”

把利润写成“票数 × 票均 TEU × 单 TEU 利润”在数学上成立，但**能写成乘积不等于天然存在三个独立的业务驱动**。如果只是为了使用 LMDI 而增加因子，模型容易显得牵强。

因此 v0.2.0 将分析顺序改为：

1. **主分析：加法贡献**，回答“总变化来自哪个部门、客户或航线”；
2. **可选核算：两因素 LMDI**，回答“规模与单位收益分别对应多少变化”；
3. **收入成本、客户结构和航线结构下钻**，作为后续业务解释层；
4. 统计检验与 SVIP 评分独立使用，不与分解模型捆绑。

## 主入口：加法贡献

对指标 `S`，按分组 `g` 直接计算：

```text
Delta S = S1 - S0 = sum_g(S_g1 - S_g0)
```

这种方法不需要构造乘法恒等式，并支持：

- 负利润和利润正负转换；
- 新增、退出分组；
- 总净变化为零、但分组正负变化互相抵消；
- 净变化占比与绝对变化占比。

```r
library(freightLMDI)

d <- read.csv(
  system.file("extdata", "freight_demo.csv", package = "freightLMDI"),
  check.names = FALSE
)

fc <- freight_contribution(
  d,
  compare = c("2025-10", "2025-11"),
  metric = "profit",
  group = "销售部门"
)

fc$summary
fc$contributions
```

`status` 区分 `ok`、`new_group` 和 `exited_group`。新增或退出分组以未观察期间为零参与加法核算，但保留观察状态，避免与真实零值混淆。

当总净变化接近零时，`share_of_net_change` 不稳定，应优先看 `delta` 和 `share_of_absolute_change`。

## 可选视角：两因素 LMDI

只有明确需要规模—收益核算时才使用：

```text
Profit = TEU * Profit per TEU
TEU    = Job count * TEU per job
```

```r
scale_yield <- freight_lmdi(
  d,
  compare = c("2025-10", "2025-11"),
  model = "profit",
  group = "销售部门"
)

scale_yield$contributions
scale_yield$totals
```

默认利润模型现在只有 `teu` 和 `profit_per_teu` 两个因素。旧三因素模型仅保留为显式方法示例：

```r
legacy_example <- freight_lmdi(
  d,
  compare = c("2025-10", "2025-11"),
  model = "profit_three_factor"
)
```

它不应被解释为三个独立因果驱动。

### LMDI 边界

普通对数平均分解要求两期因素和总量为正。遇到新增、退出、非正总量或利润正负转换时，函数保留总量并返回明确状态，不强行产生误导性贡献值。

残差接近零只说明数值核算闭合，**不证明因果**。

## 安装

```r
remotes::install_github("hugeorange233/freightLMDI")
```

包只依赖 Base R、`stats` 和 `utils`；测试使用 `testthat`。

## 默认字段与映射

| 逻辑字段 | 默认列名 | 说明 |
|---|---|---|
| 票号 | `JOB_NO` | 票数按唯一票号计算 |
| 日期 | `ETD` | 默认按月比较 |
| 箱量 | `TEU` | 先汇总，再计算比率 |
| 利润 | `利润` | 负利润保留 |
| 箱号 | `箱号` | 默认要求非空 |
| 退关 | `退关` | 默认排除明确的 `YES` |
| 部门 | `销售部门` | 可通过 `group` 修改 |
| 客户 | `代理简称` | SVIP 默认客户键 |

字段不同可使用 `columns`：

```r
columns <- list(
  job = "order_id",
  date = "departure_date",
  teu = "teu",
  profit = "gross_profit",
  container = "container_id",
  cancelled = "is_cancelled"
)
```

## 函数分工

| 函数 | 用途 |
|---|---|
| `freight_contribution()` | 默认主入口：整体或分组加法贡献 |
| `freight_lmdi()` | 可选两因素 LMDI；显式三因素示例 |
| `lmdi_decompose()` | 通用正数乘法恒等式 LMDI-I |
| `log_mean()` | 对数平均及近似相等情况的极限处理 |
| `freight_validate()` | 缺失、重复、非正 TEU、负利润等诊断 |
| `freight_aggregate()` | 先汇总原始量，再计算票均和单 TEU 比率 |
| `compare_periods()` | 两比例 Z、Welch、Wilcoxon 与 BH 校正 |
| `freight_svip()` | 可解释、允许缺维度的 SVIP 候选评分 |

## 统计比较

```r
tests <- compare_periods(
  d,
  compare = c("2025-10", "2025-11"),
  group = "销售部门"
)

tests$tests
```

- 负利润票率：合并两比例 Z 检验；比例差区间使用非合并 Wald 标准误；
- 单票利润均值：Welch 两样本 t 检验，不假设方差相等；
- 单票利润分布：Wilcoxon rank-sum 敏感性检查；
- 部门比较：按方法提供 BH 多重比较校正。

两期比例均为 0 或均为 1 时，合并标准误为零；实现将无差异情形定义为 `z = 0`、`p = 1`，避免产生 `NaN`。

这些是**观察性期间比较**，不是随机 A/B 实验。P 值不能替代效果量、置信区间和业务判断。

## SVIP 候选评分

默认权重：利润 40%、TEU 30%、付款 20%、毛利率 10%。缺少某个维度时，对可用权重重新归一化，而不是自动淘汰客户。

```r
candidates <- freight_svip(
  operations = d,
  customer = "代理简称",
  top_n = 100
)
```

输出包括分数覆盖率、风险标记、数据说明、财务复核和最终 SVIP 留空字段。系统输出是**人工复核清单**，不是自动授信或最终客户等级。

## 本地私有演示

```r
source("demo/run_demo.R")
run_demo("/secure/path/private_input.csv", "/secure/path/demo_results")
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
- 原生 `R CMD check` 尚未启用：工作流已准备在源码压缩包中，但当前发布凭据缺少 GitHub `workflow` 权限范围，因此不宣称原生检查已通过。

## License

MIT
