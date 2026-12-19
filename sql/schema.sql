-- ============================================================
-- Olist 电商数据集：建库建表脚本（MySQL 8.0）
-- 数据集：Brazilian E-Commerce Public Dataset by Olist
-- 说明：8 张核心表；geolocation 表体积大，列为后续拓展，不在本脚本中
-- 用法：在 MySQL 8 中整体执行本文件（会重建以下 8 张表）
-- ============================================================

CREATE DATABASE IF NOT EXISTS olist_ecommerce
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_unicode_ci;

USE olist_ecommerce;

-- 重建表：先删子表（有外键的表），再删父表
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS order_reviews;
DROP TABLE IF EXISTS order_payments;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS product_category_translation;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS sellers;
DROP TABLE IF EXISTS customers;
SET FOREIGN_KEY_CHECKS = 1;

-- ------------------------------------------------------------
-- 1. 客户表 customers（别名：cu）
--    customer_id 是订单粒度的客户编号（一单一个），
--    customer_unique_id 才是自然人维度（用于复购分析）
-- ------------------------------------------------------------
CREATE TABLE customers (
  customer_id              CHAR(32)    NOT NULL COMMENT '客户编号（订单粒度，与 orders.customer_id 对应）',
  customer_unique_id       CHAR(32)    NOT NULL COMMENT '自然客户唯一编号（跨订单，用于复购统计）',
  customer_zip_code_prefix VARCHAR(10) NULL     COMMENT '邮编前 5 位',
  customer_city            VARCHAR(64) NULL     COMMENT '客户所在城市',
  customer_state           CHAR(2)     NULL     COMMENT '客户所在州（巴西两字母州代码）',
  PRIMARY KEY (customer_id),
  KEY idx_customers_unique_id (customer_unique_id),
  KEY idx_customers_state (customer_state)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='客户表';

-- ------------------------------------------------------------
-- 2. 商品表 products（别名：pr）
--    注意：product_name_lenght / product_description_lenght
--    是原始数据集自带的拼写（lenght），保留原名避免导入时映射出错
-- ------------------------------------------------------------
CREATE TABLE products (
  product_id                 CHAR(32)     NOT NULL COMMENT '商品编号',
  product_category_name      VARCHAR(64)  NULL     COMMENT '商品品类（葡语名称，与翻译表关联；有缺失）',
  product_name_lenght        INT          NULL     COMMENT '商品名称字符数（原文拼写如此；约 340 行缺失）',
  product_description_lenght INT          NULL     COMMENT '商品描述字符数（原文拼写如此；约 340 行缺失）',
  product_photos_qty         INT          NULL     COMMENT '商品图片数量（约 340 行缺失）',
  product_weight_g           DECIMAL(10,2) NULL    COMMENT '商品重量（克）',
  product_length_cm          DECIMAL(10,2) NULL    COMMENT '商品长度（厘米）',
  product_height_cm          DECIMAL(10,2) NULL    COMMENT '商品高度（厘米）',
  product_width_cm           DECIMAL(10,2) NULL    COMMENT '商品宽度（厘米）',
  PRIMARY KEY (product_id),
  KEY idx_products_category (product_category_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='商品表';

-- ------------------------------------------------------------
-- 3. 卖家表 sellers（别名：se）
-- ------------------------------------------------------------
CREATE TABLE sellers (
  seller_id              CHAR(32)    NOT NULL COMMENT '卖家编号',
  seller_zip_code_prefix VARCHAR(10) NULL     COMMENT '卖家邮编前 5 位',
  seller_city            VARCHAR(64) NULL     COMMENT '卖家所在城市',
  seller_state           CHAR(2)     NULL     COMMENT '卖家所在州',
  PRIMARY KEY (seller_id),
  KEY idx_sellers_state (seller_state)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='卖家表';

-- ------------------------------------------------------------
-- 4. 品类翻译表 product_category_translation
--    葡语品类名 -> 英语品类名；注意有 2 个品类在翻译表中缺失，
--    因此这里不建外键，查询时用 LEFT JOIN 并 COALESCE 兜底
-- ------------------------------------------------------------
CREATE TABLE product_category_translation (
  product_category_name         VARCHAR(64) NOT NULL COMMENT '商品品类（葡语）',
  product_category_name_english VARCHAR(64) NOT NULL COMMENT '商品品类（英语）',
  PRIMARY KEY (product_category_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='商品品类翻译表';

-- ------------------------------------------------------------
-- 5. 订单主表 orders（别名：od）
--    时间字段中 approve / carrier / delivered 存在缺失（未发货或未送达）
-- ------------------------------------------------------------
CREATE TABLE orders (
  order_id                     CHAR(32)    NOT NULL COMMENT '订单编号',
  customer_id                  CHAR(32)    NOT NULL COMMENT '客户编号（关联 customers）',
  order_status                 VARCHAR(20) NOT NULL COMMENT '订单状态：delivered/shipped/canceled 等',
  order_purchase_timestamp     DATETIME    NOT NULL COMMENT '下单时间',
  order_approved_at            DATETIME    NULL     COMMENT '支付审核通过时间',
  order_delivered_carrier_date DATETIME    NULL     COMMENT '订单交付承运商时间',
  order_delivered_customer_date DATETIME   NULL     COMMENT '订单送达客户时间',
  order_estimated_delivery_date DATETIME   NOT NULL COMMENT '预计送达时间',
  PRIMARY KEY (order_id),
  KEY idx_orders_customer (customer_id),
  KEY idx_orders_purchase_time (order_purchase_timestamp),
  KEY idx_orders_status (order_status),
  CONSTRAINT fk_orders_customer
    FOREIGN KEY (customer_id) REFERENCES customers (customer_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='订单主表';

-- ------------------------------------------------------------
-- 6. 订单明细表 order_items（别名：oi）
--    一个订单多行（每个商品一行），主键为 (order_id, order_item_id) 复合主键
--    金额字段含 price（商品金额）和 freight_value（运费）
-- ------------------------------------------------------------
CREATE TABLE order_items (
  order_id            CHAR(32)     NOT NULL COMMENT '订单编号（关联 orders）',
  order_item_id       INT          NOT NULL COMMENT '同一订单内的明细序号，从 1 开始',
  product_id          CHAR(32)     NOT NULL COMMENT '商品编号（关联 products）',
  seller_id           CHAR(32)     NOT NULL COMMENT '卖家编号（关联 sellers）',
  shipping_limit_date DATETIME     NULL     COMMENT '卖家发货截止时间',
  price               DECIMAL(10,2) NOT NULL COMMENT '商品金额（不含运费）',
  freight_value       DECIMAL(10,2) NOT NULL COMMENT '运费金额',
  PRIMARY KEY (order_id, order_item_id),
  KEY idx_items_product (product_id),
  KEY idx_items_seller (seller_id),
  CONSTRAINT fk_items_order   FOREIGN KEY (order_id)   REFERENCES orders (order_id),
  CONSTRAINT fk_items_product FOREIGN KEY (product_id) REFERENCES products (product_id),
  CONSTRAINT fk_items_seller  FOREIGN KEY (seller_id)  REFERENCES sellers (seller_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='订单明细表';

-- ------------------------------------------------------------
-- 7. 支付表 order_payments（别名：pa）
--    一个订单可能多次支付，主键为 (order_id, payment_sequential) 复合主键
-- ------------------------------------------------------------
CREATE TABLE order_payments (
  order_id             CHAR(32)     NOT NULL COMMENT '订单编号（关联 orders）',
  payment_sequential   INT          NOT NULL COMMENT '同一订单内的支付序号，从 1 开始',
  payment_type         VARCHAR(20)  NOT NULL COMMENT '支付方式：credit_card/boleto/voucher/debit_card/not_defined',
  payment_installments INT          NOT NULL COMMENT '分期数',
  payment_value        DECIMAL(10,2) NOT NULL COMMENT '支付金额',
  PRIMARY KEY (order_id, payment_sequential),
  KEY idx_payments_type (payment_type),
  CONSTRAINT fk_payments_order FOREIGN KEY (order_id) REFERENCES orders (order_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='订单支付表';

-- ------------------------------------------------------------
-- 8. 评价表 order_reviews（别名：re）
--    注意：review_id 不唯一（同一 review_id 可对应多个订单），
--    因此用 (review_id, order_id) 作为复合主键
-- ------------------------------------------------------------
CREATE TABLE order_reviews (
  review_id              CHAR(32)    NOT NULL COMMENT '评价编号',
  order_id               CHAR(32)    NOT NULL COMMENT '订单编号（关联 orders）',
  review_score           TINYINT     NOT NULL COMMENT '评分 1-5 分',
  review_comment_title   VARCHAR(255) NULL    COMMENT '评价标题（空字符串代表未填）',
  review_comment_message VARCHAR(1000) NULL   COMMENT '评价内容（空字符串代表未填）',
  review_creation_date   DATETIME    NOT NULL COMMENT '评价问卷发送时间',
  review_answer_timestamp DATETIME   NOT NULL COMMENT '评价提交时间',
  PRIMARY KEY (review_id, order_id),
  KEY idx_reviews_order (order_id),
  KEY idx_reviews_score (review_score),
  CONSTRAINT fk_reviews_order FOREIGN KEY (order_id) REFERENCES orders (order_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='订单评价表';