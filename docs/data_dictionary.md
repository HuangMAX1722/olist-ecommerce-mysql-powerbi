# 数据字典：Olist 电商数据集

- 数据来源：Kaggle — Brazilian E-Commerce Public Dataset by Olist
- 数据库：`olist_ecommerce`（MySQL 8.4，`utf8mb4`）
- 数据范围：2016-09-04 至 2018-10-17 的订单
- 说明：全部为公开示例数据，仅用于分析方法与 SQL / BI 技能验证

## 一、表总览

| 表名 | 中文名 | 行数 | 粒度 | 主键 |
|---|---|---:|---|---|
| customers | 客户表 | 99,441 | 一行一个订单客户 | customer_id |
| orders | 订单主表 | 99,441 | 一行一个订单 | order_id |
| order_items | 订单明细表 | 112,650 | 一行一个订单内的商品 | (order_id, order_item_id) |
| order_payments | 支付表 | 103,886 | 一行一次支付 | (order_id, payment_sequential) |
| order_reviews | 评价表 | 99,224 | 一行一条评价记录 | (review_id, order_id) |
| products | 商品表 | 32,951 | 一行一个商品 | product_id |
| sellers | 卖家表 | 3,095 | 一行一个卖家 | seller_id |
| product_category_translation | 品类翻译表 | 71 | 一行一个葡语品类 → 英语 | product_category_name |

> 未导入：`olist_geolocation_dataset.csv`（约 100 万行、61 MB），列为后续拓展（地理位置分析）。

## 二、表关系

```
customers (customer_id) 1 ──── N orders (order_id)
orders (order_id)       1 ──── N order_items (order_id, order_item_id)
orders (order_id)       1 ──── N order_payments (order_id, payment_sequential)
orders (order_id)       1 ──── N order_reviews (review_id, order_id)

order_items.product_id  N ──── 1 products (product_id)
order_items.seller_id   N ──── 1 sellers (seller_id)

products.product_category_name ── 翻译表（逻辑关联，未建外键，见下方说明）
```

核心分析路径：`orders` 是中心表，通过 `order_id` 关联明细 / 支付 / 评价，通过 `customer_id` 关联客户；销售额来自 `order_items.price + freight_value`。

## 三、字段说明

### 1. customers 客户表

| 字段 | 类型 | 含义 | 备注 |
|---|---|---|---|
| customer_id | CHAR(32) | 客户编号（订单粒度） | 主键；**一单一个，不能用来做复购统计** |
| customer_unique_id | CHAR(32) | 自然客户唯一编号 | 同一个人跨订单不变，复购 / RFM 用它 |
| customer_zip_code_prefix | VARCHAR(10) | 邮编前 5 位 | 原始数据为文本 |
| customer_city | VARCHAR(64) | 客户所在城市 | 小写葡语拼写 |
| customer_state | CHAR(2) | 客户所在州代码 | 巴西两字母州代码，如 SP、RJ、MG |

### 2. orders 订单主表

| 字段 | 类型 | 含义 | 备注 |
|---|---|---|---|
| order_id | CHAR(32) | 订单编号 | 主键 |
| customer_id | CHAR(32) | 客户编号 | 外键 → customers.customer_id |
| order_status | VARCHAR(20) | 订单状态 | delivered / shipped / canceled / unavailable / invoiced / processing / created / approved |
| order_purchase_timestamp | DATETIME | 下单时间 | 所有分析的时间基准 |
| order_approved_at | DATETIME | 支付审核通过时间 | 160 行为空 |
| order_delivered_carrier_date | DATETIME | 交付承运商时间 | 1,783 行为空 |
| order_delivered_customer_date | DATETIME | 送达客户时间 | 2,965 行为空（未送达 / 取消等） |
| order_estimated_delivery_date | DATETIME | 预计送达时间 | 用于和实际送达时间对比是否延迟 |

### 3. order_items 订单明细表

| 字段 | 类型 | 含义 | 备注 |
|---|---|---|---|
| order_id | CHAR(32) | 订单编号 | 复合主键之一，外键 → orders.order_id |
| order_item_id | INT | 订单内明细序号 | 从 1 开始，和 order_id 一起唯一 |
| product_id | CHAR(32) | 商品编号 | 外键 → products.product_id |
| seller_id | CHAR(32) | 卖家编号 | 外键 → sellers.seller_id |
| shipping_limit_date | DATETIME | 卖家发货截止时间 | |
| price | DECIMAL(10,2) | 商品金额（不含运费） | 销售额本体 |
| freight_value | DECIMAL(10,2) | 运费金额 | 部分分析口径下需说明是否含运费 |

### 4. order_payments 支付表

| 字段 | 类型 | 含义 | 备注 |
|---|---|---|---|
| order_id | CHAR(32) | 订单编号 | 复合主键之一，外键 → orders.order_id |
| payment_sequential | INT | 同一订单内的支付序号 | 从 1 开始；2,961 个订单有多笔支付 |
| payment_type | VARCHAR(20) | 支付方式 | credit_card / boleto / voucher / debit_card / not_defined |
| payment_installments | INT | 分期数 | |
| payment_value | DECIMAL(10,2) | 支付金额 | |

### 5. order_reviews 评价表

| 字段 | 类型 | 含义 | 备注 |
|---|---|---|---|
| review_id | CHAR(32) | 评价编号 | **单独不唯一**，同一 review_id 可对应多个订单 |
| order_id | CHAR(32) | 订单编号 | 外键 → orders.order_id；和 review_id 组成复合主键 |
| review_score | TINYINT | 评分 | 1–5 分，全表均值 4.09 |
| review_comment_title | VARCHAR(255) | 评价标题 | 约 8.77 万行为空字符串 ''（表示未填写） |
| review_comment_message | VARCHAR(1000) | 评价内容 | 约 5.83 万行为空字符串 ''；可能含换行、双引号 |
| review_creation_date | DATETIME | 评价问卷发送时间 | |
| review_answer_timestamp | DATETIME | 评价提交时间 | |

### 6. products 商品表

| 字段 | 类型 | 含义 | 备注 |
|---|---|---|---|
| product_id | CHAR(32) | 商品编号 | 主键 |
| product_category_name | VARCHAR(64) | 商品品类（葡语） | 610 行为空；13 个商品所属品类在翻译表里缺失 |
| product_name_lenght | INT | 商品名称字符数 | 原文拼写是 `lenght`，保留原名；610 行为空 |
| product_description_lenght | INT | 商品描述字符数 | 原文拼写如此；610 行为空 |
| product_photos_qty | INT | 商品图片数量 | 610 行为空 |
| product_weight_g | DECIMAL(10,2) | 重量（克） | 2 行为空 |
| product_length_cm | DECIMAL(10,2) | 长度（厘米） | 2 行为空 |
| product_height_cm | DECIMAL(10,2) | 高度（厘米） | 2 行为空 |
| product_width_cm | DECIMAL(10,2) | 宽度（厘米） | 2 行为空 |

### 7. sellers 卖家表

| 字段 | 类型 | 含义 | 备注 |
|---|---|---|---|
| seller_id | CHAR(32) | 卖家编号 | 主键 |
| seller_zip_code_prefix | VARCHAR(10) | 卖家邮编前 5 位 | |
| seller_city | VARCHAR(64) | 卖家所在城市 | |
| seller_state | CHAR(2) | 卖家所在州 | |

### 8. product_category_translation 品类翻译表

| 字段 | 类型 | 含义 | 备注 |
|---|---|---|---|
| product_category_name | VARCHAR(64) | 品类（葡语） | 主键 |
| product_category_name_english | VARCHAR(64) | 品类（英语） | 展示和看板用英文名更清晰 |

## 四、数据质量与使用注意

1. **customer_id 不是人**：一单一个，复购、客户数、RFM 必须用 `customer_unique_id`。
2. **翻译表不建外键**：`pc_gamer`（3 个商品）、`portateis_cozinha_e_preparadores_de_alimentos`（10 个商品）两个品类在翻译表缺失；查询统一用 `LEFT JOIN` + `COALESCE(英文名, 葡语名)`，不丢商品。
3. **时间边界不完整**：数据从 2016-09 开始、到 2018-10-17 结束；2016 年、2018-09（仅 16 单）、2018-10（仅 4 单）都是不完整周期，做月度趋势时需排除或标注。
4. **空值口径**：订单时间字段的空值存为 `NULL`；评价标题 / 内容的“未填”存为空字符串 `''`，统计非空评价时用 `<> ''` 或 `NULLIF`。
5. **订单状态**：`delivered` 占 96,478 单（约 97%）；做 GMV、销量统计时通常只保留 `delivered`（或在口径里说明包含哪些状态）。
6. **金额字段**：`price`、`freight_value`、`payment_value` 均为 `DECIMAL(10,2)`，避免浮点误差；`order_items` 与 `order_payments` 是一对多关系，直接 JOIN 会把金额重复累加，必须先在子查询里各自聚合到订单粒度再关联。