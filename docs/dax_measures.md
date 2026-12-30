# Power BI 数据模型与 DAX 度量值说明

对应文件：`dashboard/olist_sales_dashboard.pbix`（本地文件，已 gitignore，不入库）
看板截图：`dashboard/screenshots/01_sales_overview.png`

## 1. 数据连接与导入

- 连接器：MySQL 数据库（Power BI 内置连接器）
- 前置依赖：MySQL Connector/NET（本项目实测 26.10.0，MSI 安装）
- 服务器：`127.0.0.1:3306`，数据库：`olist_ecommerce`
- 导入模式：导入（Import），选择 7 张表：
  `orders`、`order_items`、`order_payments`、`customers`、`products`、`sellers`、`product_category_translation`

## 2. 数据模型（星型模型）

```
customers (1) ── (1) orders (1) ── (*) order_items
                      │                  ▲    ▲
                      │                  │    │
                      │             products  sellers
                      │                  ▲
                      │                  │
                      │     product_category_translation (1)
                      │
                      └── (*) order_payments

日期表 (1) ── (*) orders  （关联字段：日期表[Date] → orders[下单日期]）
```

| 一端（1） | 多端（*） | 关联字段 | 说明 |
|---|---|---|---|
| `customers` | `orders` | `customer_id` | 实际为 1:1：Olist 的 `customer_id` 是订单级编号，两表都唯一；客户分析用 `customer_unique_id` |
| `orders` | `order_items` | `order_id` | 订单明细事实 |
| `orders` | `order_payments` | `order_id` | 支付事实 |
| `products` | `order_items` | `product_id` | 商品维度 |
| `sellers` | `order_items` | `seller_id` | 卖家维度 |
| `product_category_translation` | `products` | `product_category_name` | 自动检测未生成，手动新建；因 products 有 610 个空品类与 2 个未匹配品类 |
| `日期表` | `orders` | `Date` → `下单日期` | 必须用纯日期列关联，不能直接关联带时分秒的 `order_purchase_timestamp` |

所有关系均为**单向交叉筛选**。

## 3. 计算表与计算列

### 日期表（计算表）

```dax
日期表 = 
ADDCOLUMNS(
    CALENDAR(DATE(2016,1,1), DATE(2018,12,31)),
    "年", YEAR([Date]),
    "月份", FORMAT([Date], "YYYY-MM"),
    "月", MONTH([Date])
)
```

- 共 1096 行；在模型视图中选中 `日期表` → 表工具 → 标记为日期表 → `Date`

### 下单日期（orders 计算列）

```dax
下单日期 = DATE(YEAR([order_purchase_timestamp]), MONTH([order_purchase_timestamp]), DAY([order_purchase_timestamp]))
```

- 作用：把时间戳截断为 0 点纯日期，供 `日期表[Date]` 做 1 → * 关联

## 4. DAX 度量值（主表：`orders`）

| 度量值 | DAX | 全量口径校验（delivered） |
|---|---|---:|
| 总销售额 | `CALCULATE(SUM(order_items[price]), orders[order_status] = "delivered")` | 13,221,498.11 |
| 订单量 | `CALCULATE(DISTINCTCOUNT(order_items[order_id]), orders[order_status] = "delivered")` | 96,478 |
| 商品件数 | `CALCULATE(COUNTROWS(order_items), orders[order_status] = "delivered")` | 110,197 |
| 客单价 | `DIVIDE([总销售额], [订单量])` | 137.04 |
| 支付总额 | `CALCULATE(SUM(order_payments[payment_value]), orders[order_status] = "delivered")` | 15,422,461.77 |
| 上月销售额 | 见下 | — |
| 环比增长率% | `DIVIDE([总销售额] - [上月销售额], [上月销售额]) * 100` | 2017-02：109.51 |
| 累计销售额 | 见下 | 2018-08：13,181,027.13 |

```dax
上月销售额 = 
VAR PrevMonth = EDATE(MAX('日期表'[Date]), -1)
RETURN
IF(
    PrevMonth < DATE(2017,1,1),
    BLANK(),
    CALCULATE([总销售额], DATEADD('日期表'[Date], -1, MONTH))
)
```

```dax
累计销售额 = CALCULATE([总销售额], FILTER(ALLSELECTED('日期表'[Date]), '日期表'[Date] <= MAX('日期表'[Date]) && '日期表'[Date] >= DATE(2017,1,1)))
```

> `订单量` 使用 `order_items[order_id]` 而不是 `orders[order_id]`：关系为单向 `orders → order_items`，品类等明细表上的筛选无法逆流回 `orders`；用明细表的订单号去重，交叉筛选才能让 KPI 与客单价同步变化。全量去重结果仍为 96,478（delivered 订单都有明细）。

## 5. 看板视觉对象（销售总览页）

| 视觉对象 | 字段 | 筛选/设置 |
|---|---|---|
| 标题文本框 | `Olist 电商销售分析看板` + 副标题口径说明 | 字号 24–28 加粗，副标题 10–11 灰色 |
| 日期切片器 | `日期表[Date]` | 介于 `2017-01-01` ~ `2018-08-31` |
| KPI 卡片（新） | 总销售额、订单量、客单价、商品件数 | 4 个值横排 |
| 月度销售额与环比增长率 | X 轴 `日期表[月份]`；列 Y 轴 `总销售额`；行 Y 轴 `环比增长率%` | 排序轴：`月份` 升序 |
| 品类销售额 Top 10 | Y 轴 `product_category_name_english`；X 轴 `总销售额` | 视觉级筛选：前 N 个，Top 10，按 `总销售额`；降序 |
| 各州订单量 Top 10 | Y 轴 `customers[customer_state]`；X 轴 `订单量` | 前 N 个 Top 10，按 `订单量`；降序 |
| 支付方式占比（按支付金额） | 图例 `order_payments[payment_type]`；值 `支付总额` | 环形图，显示数据标签 |

另有第 1 页 `数据校验`：用表格和卡片逐项核对 SQL 与 DAX 口径（月度销售额、累计销售额、环比、RFM 校验结果）。

## 6. 看板筛选周期（2017-01-01 ~ 2018-08-31）KPI 校验

| 指标 | 看板/筛选周期 | SQL 校验值 |
|---|---:|---:|
| 总销售额 | 13.18 百万 | 13,181,027.13 |
| 订单量 | 96 千（显示取整） | 96,211 |
| 商品件数 | 110 千（显示取整） | 109,880 |
| 客单价 | 137.00 | 137.00（13,181,027.13 / 96,211） |
| 支付总额 | 15.38 百万 | 15,375,875.44 |

> 卡片默认“显示单位”会缩写为 百万/千（如 96 千），精确值以校验页或 SQL 结果为准。

## 7. 踩坑记录

1. **缺少 MySQL Connector/NET**：Power BI 报“此连接器需要安装一个或多个其他组件才能使用”，安装官方 Connector/NET 后重启 Power BI 即可。
2. **选错 SQL Server 连接器**：报 `Microsoft SQL ... Named Pipes Provider, error: 40`，说明点的是 SQL Server；应搜索并选择 **MySQL 数据库**。
3. **日期表关联时间戳**：`Date`（0 点）直接连 `order_purchase_timestamp` 只能匹配 0 点整订单，月度值只剩 28.58；必须新增纯日期列 `下单日期` 再建关系。
4. **颜色/月份轴乱序**：组合图默认按数值排序，需 `… → 排序轴 → 月份 → 升序`。
5. **Top N 筛选未应用**：筛选器卡片里“显示项”数量与“按值”都要填并点击“应用筛选器”。
6. **单向关系筛选不回传**：订单量改用 `order_items[order_id]` 后，点击品类/州等图表可让全部 KPI 同步。
7. **累计起点**：`累计销售额` 写死 `>= DATE(2017,1,1)`，与 SQL 的 2017-01~2018-08 口径一致；2016 年累计显示空白属正常。