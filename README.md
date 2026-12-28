# Olist 电商数据分析：MySQL + Power BI

基于 Kaggle 公开数据集 **Brazilian E-Commerce Public Dataset by Olist**，完成从 MySQL 建库建表、多表业务查询到 Power BI 销售分析看板的完整流程。

> 数据性质：公开示例数据（Olist 巴西电商平台 2016–2018 年订单），仅用于分析方法与技能验证，不作为真实企业业务系统。

## 项目目标

- 用可复现的 SQL 脚本完成库表设计、数据导入与业务指标查询
- 以多表 JOIN、CTE、窗口函数支撑「熟练使用 MySQL」的技能证明
- 用 Power BI 连接 MySQL，搭建星型模型并产出交互式销售看板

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

## 目录结构

```
data/raw/                   原始 CSV（不入库）
data/processed/             去表头后的 CSV（不入库，由 scripts/prepare_csv.py 生成）
sql/
  schema.sql                建库建表、主键、外键、索引、字段注释
  import.sql                CSV 导入脚本 + 行数校验
  queries/
    q00_crud_warmup.sql     建表与增删改查热身（临时练习表）
    q01_basic.sql           Day1 基础查询练习（WHERE / GROUP BY / HAVING / JOIN / 日期函数）
docs/
  data_dictionary.md        数据字典（字段、表关系、数据质量）
devlog/
  day1.md                   Day1 学习日志
dashboard/
  screenshots/              Power BI 看板截图（Day3）
scripts/
  prepare_csv.py            去表头预处理脚本
README.md
```

## 进度

- [x] **Day1**：环境搭建（MySQL 8.4）+ 建库建表 + 导入数据 + CRUD 与基础查询 + 数据字典
- [ ] **Day2**：多表 JOIN + CTE/子查询 + 窗口函数 + 业务分析查询（月度销售、品类排行、复购、RFM）
- [ ] **Day3**：Power BI 建模 + DAX 度量值 + 销售看板 + 截图归档

## 关键发现（Day1）

- 数据时间范围 2016-09-04 至 2018-10-17；2016 年、2018-09（16 单）、2018-10（4 单）为不完整周期，做月度趋势时需排除或标注
- 订单状态以 `delivered` 为主（96,478 单，约 97%）；分析 GMV / 销量时需明确口径
- `customers.customer_id` 是订单粒度编号，复购 / 客户数统计必须用 `customer_unique_id`（下单 ≥ 2 次的自然客户 2,997 人）
- 客户主要集中在 SP（41,746）、RJ（12,852）、MG（11,635）三个州；支付方式以 credit_card（76,795 笔）为主
- 商品品类有 610 行为空，另有 2 个品类在翻译表缺失，与翻译表关联需用 `LEFT JOIN` 兜底

## 复现步骤

环境要求：MySQL 8.0+（本项目在 MySQL 8.4.9 / Windows 实测），Python 3（仅用于运行预处理脚本，无第三方依赖）。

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
4. 依次执行 `sql/queries/` 下的练习脚本：
   ```powershell
   mysql -u root -p --default-character-set=utf8mb4 --table -e "source sql/queries/q01_basic.sql"
   ```

> 注意：`sql/import.sql` 中没有使用 `IGNORE 1 ROWS`。在 MySQL 8.4.9 / Windows 上实测该选项会多跳过 1 行数据，所以表头统一由 `scripts/prepare_csv.py` 去掉。