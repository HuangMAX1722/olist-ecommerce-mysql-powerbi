# Olist 电商数据分析：MySQL + Power BI

基于 Kaggle 公开数据集 **Brazilian E-Commerce Public Dataset by Olist**，完成从 MySQL 建库建表、多表业务查询到 Power BI 销售分析看板的完整流程。

> 数据性质：公开示例数据（Olist 巴西电商平台 2016–2018 年订单），仅用于分析方法与技能验证，不作为真实企业业务系统。

## 项目目标

- 用可复现的 SQL 脚本完成库表设计、数据导入与业务指标查询
- 以多表 JOIN、CTE、窗口函数支撑「熟练使用 MySQL」的技能证明
- 用 Power BI 连接 MySQL，搭建星型模型并产出交互式销售看板

## 数据集

- 来源：[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
- 结构：9 个关联 CSV，核心表包括 customers / orders / order_items / products / sellers / order_payments / order_reviews / product_category_name_translation（geolocation 列为后续拓展）
- 规模：约 10 万笔订单（2016–2018）
- 原始数据放在 `data/raw/`（已 gitignore，不入库）

## 目录结构

```
data/raw/            原始 CSV（不入库）
sql/
  schema.sql         建库建表、主键、外键、索引
  import.sql         CSV 导入脚本
  queries/           业务分析 SQL（按主题分文件）
docs/                数据字典、表关系说明
devlog/              每日学习日志
dashboard/
  screenshots/       Power BI 看板截图
  dax_measures.md    DAX 度量值口径说明
README.md
```

## 进度

- [ ] Day1：建库建表 + 导入数据 + 基础查询 + 数据字典
- [ ] Day2：多表 JOIN + CTE/子查询 + 窗口函数 + 业务分析查询
- [ ] Day3：Power BI 建模 + DAX 度量值 + 销售看板 + 截图归档

## 复现步骤

（Day1 完成后补充：建库、导入、执行查询的具体命令）

## 数据说明

完整字段说明见 `docs/data_dictionary.md`。