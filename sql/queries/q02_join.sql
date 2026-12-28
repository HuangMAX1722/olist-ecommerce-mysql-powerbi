-- ============================================================
-- Day2 多表查询练习（MySQL 8.4 / Olist 电商库）
-- 用法：Workbench / 命令行中选中单题执行
-- ============================================================

USE olist_ecommerce;

-- ------------------------------------------------------------
-- 【任务 1.1】三表内连接（orders + customers + order_items）
-- 业务需求：查询 2018 年已送达（delivered）的订单明细，
--           展示 order_id、客户所在州 customer_state、商品 product_id、商品金额 price，
--           按订单下单时间从新到旧排序，取前 10 条。
-- 提示：三张表都要起别名；连接条件：
--       o.customer_id = c.customer_id，oi.order_id = o.order_id
-- 请在下方写出你的 SQL：
SELECT
    o.order_id,
    c.customer_state,
    oi.product_id,
    oi.price
FROM orders o
JOIN customers c
    ON o.customer_id = c.customer_id
JOIN order_items oi
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2018-01-01'
  AND o.order_purchase_timestamp <  '2019-01-01'
ORDER BY o.order_purchase_timestamp DESC
LIMIT 10;

-- ------------------------------------------------------------
-- 【思考题 1.1】如果把上面 SQL 的 LIMIT 去掉，返回行数会接近 99,441 还是 112,650？为什么？
-- 请在注释里写下你的答案：
-- 答：接近 112,650 行
--这是订单明细粒度（一对多会膨胀），有 2018 + delivered 筛选时是 60,324 行；
--不筛选时上限是 order_items 全表 112,650 行。
-- ------------------------------------------------------------

-- ------------------------------------------------------------
-- 【任务 1.2】多表 JOIN + LEFT JOIN 兜底（orders + order_items + products + translation）
-- 业务需求：统计每个品类在已送达（delivered）订单中的销售额 gmv（SUM(oi.price)）
--           和商品件数 item_count（COUNT(*)），品类显示英文名，没有翻译就用葡语原名兜底；
--           按销售额从高到低取前 10 个品类。
-- 提示：
--   - 从 order_items oi 出发，JOIN orders o 筛 order_status = 'delivered'
--   - JOIN products p ON oi.product_id = p.product_id
--   - LEFT JOIN product_category_translation t ON p.product_category_name = t.product_category_name
--   - 品类列：COALESCE(t.product_category_name_english, p.product_category_name) AS category
--   - GROUP BY category，ORDER BY gmv DESC，LIMIT 10
-- 请在下方写出你的 SQL：
SELECT
    COALESCE(t.product_category_name_english, p.product_category_name, 'uncategorized') AS category,
    SUM(oi.price)                                                       AS gmv,
    COUNT(*)                                                            AS item_count
FROM order_items oi
JOIN orders o
    ON oi.order_id = o.order_id
JOIN products p
    ON oi.product_id = p.product_id
LEFT JOIN product_category_translation t
    ON p.product_category_name = t.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY category
ORDER BY gmv DESC
LIMIT 10;

-- ============================================================
-- 【任务 1.3】JOIN 陷阱：一对多 × 一对多 重复累加
-- ============================================================
-- （a）正确口径：只连 orders + order_payments，统计 delivered 订单的支付总额
--     预期结果：correct_total = 15422461.77
-- 请写你的 SQL：
SELECT ROUND(SUM(pa.payment_value), 2) AS correct_total
FROM orders o
JOIN order_payments pa
  ON o.order_id = pa.order_id
WHERE o.order_status = 'delivered';


-- （b）错误示范：在上面基础上多 JOIN order_items oi ON oi.order_id = o.order_id
--     同样 SUM(pa.payment_value)，观察结果虚高到多少
-- 请写你的 SQL：
SELECT ROUND(SUM(pa.payment_value), 2) AS incorrect_total
FROM orders o
JOIN order_payments pa ON pa.order_id = o.order_id
JOIN order_items oi    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered';


-- （c）思考：多出来的钱是真实收入吗？为什么？
-- 答：
-- 不是真实收入，和商品是否重复无关，哪怕订单买了 3 件完全不同的商品，3 笔不同的支付也会被各加 3 遍。

--用派生表修好 (b)
SELECT COUNT(*) AS orders_cnt,
       ROUND(SUM(i.item_total), 2) AS item_gmv,
       ROUND(SUM(p.pay_total), 2)  AS pay_total
FROM orders o
JOIN (
    SELECT order_id, SUM(oi.price) AS item_total
    FROM order_items oi
    GROUP BY order_id
) i ON i.order_id = o.order_id
JOIN (
    SELECT order_id, SUM(pa.payment_value) AS pay_total
    FROM order_payments pa
    GROUP BY order_id
) p ON p.order_id = o.order_id
WHERE o.order_status = 'delivered';
