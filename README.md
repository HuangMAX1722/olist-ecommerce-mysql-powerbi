# Olist 电商数据分析：MySQL + Power BI

基于 Kaggle 公开数据集 **Brazilian E-Commerce Public Dataset by Olist**，完成从 MySQL 建库建表、多表业务查询到 Power BI 销售分析看板的完整流程。

> 数据性质：公开示例数据（Olist 巴西电商平台 2016–2018 年订单），仅用于分析方法与技能验证，不作为真实企业业务系统。

## 项目目标

- 用可复现的 SQL 脚本完成库表设计、数据导入与业务指标查询
- 以多表 JOIN、CTE、窗口函数支撑「熟练使用 MySQL」的技能证明
- 用 Power BI 连接 MySQL，搭建星型模型并产出交互式销售看板

## Power BI 看板预览

![Power BI 销售总览看板](dashboard/screenshots/01_sales_overview.png)

**销售总览页**：日期切片器（2017-01-01 ~ 2018-08-31）+ 4 个 KPI 卡片 + 月度销售额与环比增长率组合图 + 品类销售额 Top 10 + 各州订单量 Top 10 + 支付方式占比环形图。

- 模型与 DAX 说明：[`docs/dax_measures.md`](docs/dax_measures.md)
- Power BI 文件：`dashboard/olist_sales_dashboard.pbix`（本地保存，已 gitignore 不入库）

## 数据集

- 来源：[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
- 结构：9 个关联 CSV，本仓库导入 8 张核心表（`olist_geolocation_dataset.csv` 约 100 万行，列为后续拓展）
- 规模：约 10 万笔订单（2016-09 至 2018-10），订单明细 112,650 行
- 原始数据放在 `data/raw/`（已 gitignore，按下方步骤下载后可复现）

## 数据导入结果（Day1）

| 表名 | 中文名 | 行数 |
|---|---|---:|
| customers | 客户表 | 99,441 |
| orders | 订单主表 | 99,441 |
| order_items | 订单明细表 | 112,650 |
| order_payments | 支付表 | 103,886 |
| order_reviews | 评价表 | 99,224 |
| products | 商品表 | 32,951 |
| sellers | 卖家表 | 3,095 |
| product_category_translation | 品类翻译表 | 71 |

字段含义、表关系和空值口径见 [`docs/data_dictionary.md`](docs/data_dictionary.md)。

## SQL 查询清单

| 文件 | 主题 | 关键知识点 |
|---|---|---|
| `sql/queries/q00_crud_warmup.sql` | 建表与增删改查热身 | CREATE TABLE / INSERT / UPDATE / DELETE / DROP |
| `sql/queries/q01_basic.sql` | Day1 基础查询 8 题 | WHERE、DISTINCT、GROUP BY + HAVING、简单 JOIN、日期函数 |
| `sql/queries/q02_join.sql` | Day2 多表 JOIN 与 JOIN 陷阱 | 三表以上 JOIN、LEFT JOIN + COALESCE、一对多重复累加、派生表先聚合再关联 |
| `sql/queries/q03_cte_window.sql` | Day2 CTE、子查询与窗口函数 | WITH 多 CTE、标量子查询、ROW_NUMBER / RANK / DENSE_RANK、PARTITION BY Top-N、SUM OVER 累计、LAG 环比、NTILE |
| `sql/queries/q04_business_analysis.sql` | Day2 业务分析 | 月度销售额、品类排行、RFM 客户分层 |
| `sql/views.sql` | 视图 | `v_monthly_sales`：2017-01 ~ 2018-08 月度销售额与订单数 |

## Power BI 模型与 DAX（Day3）

- **数据导入**：Power BI Desktop → MySQL 数据库连接器（依赖 MySQL Connector/NET）→ 导入 7 张表
- **星型模型**：
  - 维度表：`customers`、`products`、`sellers`、`product_category_translation`、`日期表`（DAX 计算表，2016-01-01~2018-12-31）
  - 事实表：`orders`、`order_items`、`order_payments`
  - 关系：`customers 1→1 orders`；`orders 1→* order_items`；`orders 1→* order_payments`；`products 1→* order_items`；`sellers 1→* order_items`；`product_category_translation 1→* products`；`日期表 1→* orders`（经计算列 `下单日期` 关联，单向）
- **核心 DAX 度量值**：总销售额、订单量、商品件数、客单价、支付总额、上月销售额、环比增长率%、累计销售额
- **可视化**：KPI 卡片、日期范围切片器、折线和簇状柱形图、簇状条形图（Top N 筛选）、环形图
- **口径校验**：DAX 看板与 SQL 逐项对账（详见 [`docs/dax_measures.md`](docs/dax_measures.md)）

## 关键结果（Day1–Day3）

**数据口径与质量**
- 数据时间范围 2016-09-04 至 2018-10-17；2016 年、2018-09（16 单）、2018-10（4 单）为不完整周期，月度趋势统一取 **2017-01 ~ 2018-08**（20 个完整月）
- 订单状态以 `delivered` 为主（96,478 单，约 97%）；其中 1 单有商品无支付记录，关联支付表后为 96,477 单
- `customers.customer_id` 是订单粒度编号，复购 / 客户数 / RFM 必须用 `customer_unique_id`（有消费的自然客户 93,358 人）
- 商品品类 610 行为空、2 个品类翻译缺失，用 `LEFT JOIN` + `COALESCE(英文名, 葡语名, 'uncategorized')` 兜底

**业务分析结果**
- **品类销售额 Top3（delivered，不含运费）**：health_beauty 1,233,131.72、watches_gifts 1,116,176.98、bed_bath_table 1,023,434.76
- **州订单量 Top3**：SP 40,501、RJ 12,350、MG 11,354（共 27 个州）
- **月度销售**：2017-01 111,798.36 → 2017-11 峰值 987,765.37 → 2018-08 838,576.64；2017-01 ~ 2018-08 累计 13,181,027.13；2018 年 1–8 月基本稳定在 82–98 万/月
- **支付方式占比（按支付金额）**：credit_card 78.45%、boleto 17.97%、voucher 2.23%、debit_card 1.34%（2017-01 ~ 2018-08 筛选周期）
- **RFM 客户分层**（观察日 2018-11-01，93,358 人）：

| 分层 | 客户数 | 平均消费 | 总消费 |
|---|---:|---:|---:|
| 高价值客户 | 23,599 | 235.43 | 5,555,931.68 |
| 一般客户 | 35,237 | 108.52 | 3,824,008.22 |
| 流失预警客户 | 11,443 | 240.58 | 2,752,998.02 |
| 活跃客户 | 23,079 | 47.17 | 1,088,560.19 |

- **JOIN 防错示例**：delivered 订单支付总额正确值 15,422,461.77；`orders × order_items × order_payments` 三表直连会虚高到 19,776,160.44（+28%），原因是明细行 × 支付行重复累加；先在 CTE 里聚合到订单粒度再关联即可还原正确金额

**Power BI 看板与 SQL 对账**
- KPI（全量 delivered）：总销售额 13,221,498.11｜订单量 96,478｜商品件数 110,197｜客单价 137.04｜支付总额 15,422,461.77
- KPI（日期切片 2017-01-01 ~ 2018-08-31）：总销售额 13,181,027.13（显示 13.18 百万）｜订单量 96,211（显示 96 千）｜商品件数 109,880（显示 110 千）｜客单价 137.00｜支付总额 15,375,875.44（显示 15.38 百万）
- 看板中的月度趋势、品类 Top10、州订单量 Top10、支付方式占比与 SQL 结果一致；关键建模踩坑（时间戳不能直连日期表、单向关系不回传、Top N 筛选等）见 [`docs/dax_measures.md`](docs/dax_measures.md)

## 目录结构

```
data/raw/                   原始 CSV（不入库）
data/processed/             去表头后的 CSV（不入库，由 scripts/prepare_csv.py 生成）
sql/
  schema.sql                建库建表、主键、外键、索引、字段注释
  import.sql                CSV 导入脚本 + 行数校验
  views.sql                 视图 v_monthly_sales
  queries/
    q00_crud_warmup.sql     建表与增删改查热身（临时练习表）
    q01_basic.sql           Day1 基础查询练习
    q02_join.sql            Day2 多表 JOIN 与 JOIN 陷阱
    q03_cte_window.sql      Day2 CTE、子查询与窗口函数
    q04_business_analysis.sql  Day2 RFM 与综合业务分析
docs/
  data_dictionary.md        数据字典（字段、表关系、数据质量）
  dax_measures.md           Power BI 模型、DAX 度量值与看板说明
devlog/
  day1.md                   Day1 学习日志
  day2.md                   Day2 学习日志
  day3.md                   Day3 学习日志
dashboard/
  olist_sales_dashboard.pbix  Power BI 文件（本地，gitignore）
  screenshots/01_sales_overview.png  销售总览看板截图
scripts/
  prepare_csv.py            去表头预处理脚本
README.md
```

## 进度

- [x] **Day1**：环境搭建（MySQL 8.4）+ 建库建表 + 导入数据 + CRUD 与基础查询 + 数据字典
- [x] **Day2**：多表 JOIN + CTE/子查询 + 窗口函数 + 业务分析（月度销售、品类排行、RFM）+ 视图
- [x] **Day3**：Power BI 连接 MySQL + 星型模型 + DAX 度量值 + 销售看板 + 截图归档

## 复现步骤

环境要求：MySQL 8.0+（本项目在 MySQL 8.4.9 / Windows 实测），Python 3（仅用于运行预处理脚本，无第三方依赖），Power BI Desktop + MySQL Connector/NET（Day3 看板）。

1. 从 Kaggle 下载 Olist 数据集，把 9 个 CSV 放到 `data/raw/`
2. 生成去表头 CSV：
   ```powershell
   python scripts/prepare_csv.py
   ```
3. 确认 MySQL 服务端已开启 `local_infile=1`（本项目 `my.ini` 已配置），在命令行导入：
   ```powershell
   mysql -u root -p --default-character-set=utf8mb4 --local-infile=1 -e "source sql/schema.sql"
   mysql -u root -p --default-character-set=utf8mb4 --local-infile=1 -e "source sql/import.sql"
   ```
   或把 `sql/import.sql` 里的文件路径改成自己的本地路径后在 MySQL Workbench 中执行。
4. 执行 SQL 练习与视图：
   ```powershell
   mysql -u root -p --default-character-set=utf8mb4 --table -e "source sql/queries/q01_basic.sql"
   mysql -u root -p --default-character-set=utf8mb4 --table -e "source sql/views.sql"
   ```
   其余查询文件（`q02_join.sql`、`q03_cte_window.sql`、`q04_business_analysis.sql`）含多道练习，建议在 MySQL Workbench / VS Code Database Client 中选中单题执行。
5. Power BI 看板：
   - 安装 MySQL Connector/NET（MSI），重启 Power BI Desktop
   - 获取数据 → MySQL 数据库 → 服务器 `127.0.0.1`，数据库 `olist_ecommerce`，导入 `orders`、`order_items`、`order_payments`、`customers`、`products`、`sellers`、`product_category_translation`
   - 或直接打开本地保存的 `dashboard/olist_sales_dashboard.pbix`，在本机 MySQL 服务运行时点击“刷新”即可更新数据
   - 模型关系、计算列、日期表、DAX 度量值与看板设置见 [`docs/dax_measures.md`](docs/dax_measures.md)

> 注意：`sql/import.sql` 中没有使用 `IGNORE 1 ROWS`。在 MySQL 8.4.9 / Windows 上实测该选项会多跳过 1 行数据，所以表头统一由 `scripts/prepare_csv.py` 去掉。