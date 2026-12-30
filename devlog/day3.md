# Day3｜Power BI 连接 MySQL、建模、DAX 与销售看板

日期：2026-12-30
今日目标：Power BI Desktop 连接本地 MySQL 8.4 → Power Query 清洗与日期表 → 星型模型 → DAX 度量值 → 交互式销售看板 → 截图归档与发布。

## 今日目标

1. 解决 Power BI 连接 MySQL 的驱动依赖，导入 Olist 7 张核心表
2. 建立 8 张表（7 业务表 + 日期表）的星型模型与单向关系
3. 编写 8 个 DAX 度量值：基础 KPI + 时间分析（上月、环比、累计）
4. 制作单页销售总览看板：KPI 卡片、日期切片器、月度趋势组合图、品类 Top10、州订单量 Top10、支付方式环形图
5. 用 SQL 结果逐项校验看板数字，导出截图并补充文档

## 完成事项与结果

### 1. 连接 MySQL 与导入

- 首次连接报“此连接器需要安装一个或多个其他组件才能使用” → 安装 **MySQL Connector/NET 26.10.0**（MSI）并重启 Power BI
- 误点 SQL Server 连接器报 `Microsoft SQL ... Named Pipes Provider, error: 40`，改用 **MySQL 数据库** 连接器后成功
- 连接参数：`127.0.0.1:3306` / `olist_ecommerce` / 导入模式
- 在导航器中选择 7 张表（不选 `order_reviews`、`v_monthly_sales`）并进入 Power Query

### 2. Power Query 清洗

- 7 张查询统一重命名：`orders`、`order_items`、`order_payments`、`customers`、`products`、`sellers`、`product_category_translation`
- 抽查字段类型：`orders` 5 个时间字段为日期/时间；`order_items.price`、`freight_value` 与 `order_payments.payment_value` 为小数；邮编前缀为文本；商品尺寸/重量为小数

### 3. 数据模型

- Power BI 自动检测出 5 条关系（其中 `orders(customer_id) ↔ customers(customer_id)` 为 1:1，符合 Olist 订单级 customer_id 特点）
- 手动新增 `product_category_translation(1) → products(*)`（`product_category_name`），补齐到 6 条关系
- 新建日期表 `日期表`（2016-01-01 ~ 2018-12-31，1096 行），含 `年`、`月份(YYYY-MM)`、`月` 字段
- 为 `orders` 新建计算列 `下单日期 = DATE(YEAR(...), MONTH(...), DAY(...))`
- 日期表通过 `日期表[Date] → orders[下单日期]` 建立 1:* 单向关系，并标记为日期表

| 一端（1） | 多端（*） | 字段 |
|---|---|---|
| customers | orders | customer_id（1:1） |
| orders | order_items | order_id |
| orders | order_payments | order_id |
| products | order_items | product_id |
| sellers | order_items | seller_id |
| product_category_translation | products | product_category_name |
| 日期表 | orders | Date → 下单日期 |

### 4. DAX 度量值

| 度量值 | 公式 |
|---|---|
| 总销售额 | `CALCULATE(SUM(order_items[price]), orders[order_status] = "delivered")` |
| 订单量 | `CALCULATE(DISTINCTCOUNT(order_items[order_id]), orders[order_status] = "delivered")` |
| 商品件数 | `CALCULATE(COUNTROWS(order_items), orders[order_status] = "delivered")` |
| 客单价 | `DIVIDE([总销售额], [订单量])` |
| 支付总额 | `CALCULATE(SUM(order_payments[payment_value]), orders[order_status] = "delivered")` |
| 上月销售额 | `VAR PrevMonth = EDATE(MAX('日期表'[Date]), -1) RETURN IF(PrevMonth < DATE(2017,1,1), BLANK(), CALCULATE([总销售额], DATEADD('日期表'[Date], -1, MONTH)))` |
| 环比增长率% | `DIVIDE([总销售额] - [上月销售额], [上月销售额]) * 100` |
| 累计销售额 | `CALCULATE([总销售额], FILTER(ALLSELECTED('日期表'[Date]), '日期表'[Date] <= MAX('日期表'[Date]) && '日期表'[Date] >= DATE(2017,1,1)))` |

全量 delivered 校验：
- 总销售额 13,221,498.11｜订单量 96,478｜商品件数 110,197｜客单价 137.04｜支付总额 15,422,461.77
- 2017-02 环比 109.51；2018-08 累计 13,181,027.13

### 5. 看板（`dashboard/olist_sales_dashboard.pbix`）

- 第 1 页 `数据校验`：用于 SQL 对账（月度销售额、累计、环比、RFM 等）
- 第 2 页 `销售总览`：
  - 标题：`Olist 电商销售分析看板` + 口径副标题
  - 日期切片器：`2017-01-01` ~ `2018-08-31`（介于滑块）
  - KPI 卡片：总销售额 13.18 百万、订单量 96 千、客单价 137.00、商品件数 110 千
  - 组合图：月度销售额（柱）+ 环比增长率%（折线），月份升序，20 个完整月
  - 横向条形图：品类销售额 Top 10（health_beauty / watches_gifts / bed_bath_table 前三）
  - 横向条形图：各州订单量 Top 10（SP / RJ / MG 前三，SP 40,501）
  - 环形图：支付方式占比（按支付金额）credit_card 78.45%、boleto 17.97%、voucher 2.23%、debit_card 1.34%
- 看板截图：`dashboard/screenshots/01_sales_overview.png`

### 6. 筛选周期 KPI 核对（2017-01-01 ~ 2018-08-31）

| 指标 | 看板显示 | SQL 校验 |
|---|---:|---:|
| 总销售额 | 13.18 百万 | 13,181,027.13 |
| 订单量 | 96 千 | 96,211 |
| 商品件数 | 110 千 | 109,880 |
| 客单价 | 137.00 | 137.00 |
| 支付总额 | 15.38 百万 | 15,375,875.44 |

## 今日踩坑

1. **Power BI 连接 MySQL 依赖缺失**：MySQL Server 自带服务端不等于 .NET 驱动；Power BI 需要 MySQL Connector/NET。安装 26.10.0 后重启即恢复。
2. **误用 SQL Server 连接器**：报 Named Pipes error 40；在“获取数据 → 更多”搜索 **MySQL** 选择“MySQL 数据库”。
3. **自动关系漏了品类翻译**：products 有 610 个空品类、2 个未匹配品类导致自动检测跳过；手动新建 `product_category_translation → products`，多对一、单向。
4. **日期表不能直接关联时间戳**：`Date`（0 点）与 `order_purchase_timestamp`（带时分秒）只能匹配 0 点整订单，月度值只剩 28.58、总额少 28.58；新增计算列 `下单日期` 后重连，2017-01 恢复 111,798.36，2017-02 环比 109.51。
5. **环比首月异常 1,025,573%**：`DATEADD` 往前取到了 2016-12（仅 10.90 元）；用 `IF(PrevMonth < DATE(2017,1,1), BLANK(), ...)` 屏蔽 2017-01 之前的环比。
6. **图表横轴按数值排序**：组合图默认按 总销售额 降序，月份轴乱序；通过 `… → 排序轴 → 月份 → 升序` 修正。
7. **条形图字段槽搞反**：簇状柱形图 X 轴需要分类字段；改选簇状条形图，Y 轴放品类、X 轴放度量值。
8. **Top N 筛选未应用**：筛选器卡片必须填“显示项 10”、按值选 `总销售额/订单量` 并点击“应用筛选器”。
9. **单向关系筛选不回传（关键建模点）**：点击品类横条时，`总销售额` 与 `商品件数` 被筛选但 `订单量` 不变，客单价算出 9.23；原因是 `orders → order_items` 单向，品类筛选无法逆流回 `orders`。把 `订单量` 改为 `DISTINCTCOUNT(order_items[order_id])` 后，全量仍为 96,478，交叉筛选时 KPI 同步变化。

## 思考与面试表达

- 为什么要单独建日期表？`CALENDAR` 生成连续日期、可做 `DATEADD/EDATE` 等时间智能，避免自动日期表零散、口径不统一。
- 为什么计算列 `下单日期` 而不是直接连 timestamp？关系是等值匹配，日期表里的 Date 是 0 点，带时分秒的时间戳只能匹配 0 点整的记录，会导致数据严重少算。
- 为什么 `订单量` 用 `order_items[order_id]`？单向关系中事实表间的筛选不能反向传播，度量值要落在被维度筛选的那张表上。
- SQL 与 BI 如何对账？先用 SQL 算出基准值，再用同样的筛选条件（delivered、2017-01~2018-08、商品 price 不含运费）核对 DAX，五个 KPI 与月度趋势逐项对平。
- 如果面试官问“你的看板有什么业务结论”：2017-11 达峰 98.8 万后 2018 年稳定在 82~97 万/月；health_beauty、watches_gifts、bed_bath_table 为销售额前三品类；SP 州订单量是 RJ 的 3.3 倍；信用卡支付占 78.45%；客单价约 137 元，提升空间可从品类结构与促销月份切入。

## 收尾

- 更新 `README.md`（进度 Day3 打勾、Power BI 章节、看板截图、复现步骤）
- 新增 `docs/dax_measures.md`（模型、DAX、视觉对象、踩坑）
- 截图存入 `dashboard/screenshots/01_sales_overview.png`
- `.pbix` 本地保存于 `dashboard/olist_sales_dashboard.pbix`（gitignore 不入库）
- 提交并打标签 `v1.0`