-- ============================================================
-- Olist 电商数据集：CSV 导入脚本（MySQL 8.0+ / 8.4 实测）
-- 前置条件：
--   1) 已执行 sql/schema.sql 建好 olist_ecommerce 库和 8 张表
--   2) 已生成去表头的 CSV 到 data/processed/：
--        python scripts/prepare_csv.py
--   3) 开启 LOCAL INFILE：
--        - 服务端已配置 local_infile=1（my.ini）
--        - 命令行客户端：mysql --local-infile=1 -u root -p
--        - MySQL Workbench：编辑连接 → Advanced → Others 填 OPT_LOCAL_INFILE=1
-- 说明：
--   - 本脚本不含 IGNORE 1 ROWS：在 MySQL 8.4.9 / Windows 上实测
--     LOAD DATA LOCAL INFILE + IGNORE 1 ROWS 会多跳一行（首行数据丢失），
--     因此统一在 scripts/prepare_csv.py 里去掉表头，再直接全量导入
--   - 各文件均为 CSV，用 ESCAPED BY '"' 处理 "" 形式的引号转义
--   - 空字符串统一用 NULLIF 转成 NULL
--   - reviews 文件是 CRLF 换行且评论内容可能跨行，单独指定 \r\n
-- ============================================================

USE olist_ecommerce;

-- ---------- 1. customers（99,441 行） ----------
LOAD DATA LOCAL INFILE 'E:/projects/olist-bi/olist-ecommerce-mysql-powerbi/data/processed/olist_customers_dataset.csv'
INTO TABLE customers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
(customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state);

-- ---------- 2. products（32,951 行） ----------
-- 品类名称、名称/描述长度、图片数、重量/长/高/宽存在空值，用 @变量 + NULLIF 转 NULL
LOAD DATA LOCAL INFILE 'E:/projects/olist-bi/olist-ecommerce-mysql-powerbi/data/processed/olist_products_dataset.csv'
INTO TABLE products
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
(product_id, @category, @name_len, @desc_len, @photos_qty,
 @weight_g, @length_cm, @height_cm, @width_cm)
SET product_category_name      = NULLIF(@category, ''),
    product_name_lenght        = NULLIF(@name_len, ''),
    product_description_lenght = NULLIF(@desc_len, ''),
    product_photos_qty         = NULLIF(@photos_qty, ''),
    product_weight_g           = NULLIF(@weight_g, ''),
    product_length_cm          = NULLIF(@length_cm, ''),
    product_height_cm          = NULLIF(@height_cm, ''),
    product_width_cm           = NULLIF(@width_cm, '');

-- ---------- 3. sellers（3,095 行） ----------
LOAD DATA LOCAL INFILE 'E:/projects/olist-bi/olist-ecommerce-mysql-powerbi/data/processed/olist_sellers_dataset.csv'
INTO TABLE sellers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
(seller_id, seller_zip_code_prefix, seller_city, seller_state);

-- ---------- 4. product_category_translation（71 行；CRLF；无引号；带 BOM） ----------
LOAD DATA LOCAL INFILE 'E:/projects/olist-bi/olist-ecommerce-mysql-powerbi/data/processed/product_category_name_translation.csv'
INTO TABLE product_category_translation
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
(product_category_name, product_category_name_english);

-- ---------- 5. orders（99,441 行） ----------
-- 5 个时间字段中 3 个可为空，用 @变量 + NULLIF 转 NULL
LOAD DATA LOCAL INFILE 'E:/projects/olist-bi/olist-ecommerce-mysql-powerbi/data/processed/olist_orders_dataset.csv'
INTO TABLE orders
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
(order_id, customer_id, order_status,
 @purchase_at, @approved_at, @carrier_date, @delivered_date, @estimated_date)
SET order_purchase_timestamp      = NULLIF(@purchase_at, ''),
    order_approved_at             = NULLIF(@approved_at, ''),
    order_delivered_carrier_date  = NULLIF(@carrier_date, ''),
    order_delivered_customer_date = NULLIF(@delivered_date, ''),
    order_estimated_delivery_date = NULLIF(@estimated_date, '');

-- ---------- 6. order_items（112,650 行） ----------
LOAD DATA LOCAL INFILE 'E:/projects/olist-bi/olist-ecommerce-mysql-powerbi/data/processed/olist_order_items_dataset.csv'
INTO TABLE order_items
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
(order_id, order_item_id, product_id, seller_id, @shipping_limit, price, freight_value)
SET shipping_limit_date = NULLIF(@shipping_limit, '');

-- ---------- 7. order_payments（103,886 行） ----------
LOAD DATA LOCAL INFILE 'E:/projects/olist-bi/olist-ecommerce-mysql-powerbi/data/processed/olist_order_payments_dataset.csv'
INTO TABLE order_payments
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
(order_id, payment_sequential, payment_type, payment_installments, payment_value);

-- ---------- 8. order_reviews（99,224 行；CRLF；"" 转义；评论可能跨行） ----------
LOAD DATA LOCAL INFILE 'E:/projects/olist-bi/olist-ecommerce-mysql-powerbi/data/processed/olist_order_reviews_dataset.csv'
INTO TABLE order_reviews
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
(review_id, order_id, review_score, review_comment_title, review_comment_message,
 review_creation_date, review_answer_timestamp);

-- ============================================================
-- 导入后校验：每张表的行数应与下面注释一致
-- ============================================================
SELECT 'customers'                 AS table_name, COUNT(*) AS row_cnt FROM customers                 -- 99441
UNION ALL SELECT 'products',                 COUNT(*) FROM products                 -- 32951
UNION ALL SELECT 'sellers',                  COUNT(*) FROM sellers                  -- 3095
UNION ALL SELECT 'category_translation',     COUNT(*) FROM product_category_translation -- 71
UNION ALL SELECT 'orders',                   COUNT(*) FROM orders                   -- 99441
UNION ALL SELECT 'order_items',              COUNT(*) FROM order_items              -- 112650
UNION ALL SELECT 'order_payments',           COUNT(*) FROM order_payments           -- 103886
UNION ALL SELECT 'order_reviews',            COUNT(*) FROM order_reviews;           -- 99224