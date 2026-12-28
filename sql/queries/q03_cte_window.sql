-- ============================================================
-- Day2 子查询与 CTE 练习（MySQL 8.4 / Olist 电商库）
-- ============================================================

USE olist_ecommerce;

-- ------------------------------------------------------------
-- 【任务 2.1】用 CTE（WITH）重写任务 1.4
-- 业务需求：统计 delivered 订单的订单数、商品金额合计、支付金额合计
-- 要求：把「每单商品金额」和「每单支付金额」各自写成一个 CTE，
--       主查询里 JOIN 两个 CTE 和 orders，结果应与 1.4 完全一致：
--       orders_cnt = 96477, item_gmv = 13221363.14, pay_total = 15422461.77
-- 请在下方写出你的 SQL：
WITH item_agg AS (
    SELECT order_id, SUM(price) AS item_total
    FROM order_items
    GROUP BY order_id
),
pay_agg AS (
    SELECT order_id, SUM(payment_value) AS pay_total
    FROM order_payments
    GROUP BY order_id
)
SELECT COUNT(*) AS orders_cnt,
       ROUND(SUM(i.item_total), 2) AS item_gmv,
       ROUND(SUM(p.pay_total), 2)  AS pay_total
FROM orders o
JOIN item_agg i ON i.order_id = o.order_id
JOIN pay_agg  p ON p.order_id = o.order_id
WHERE o.order_status = 'delivered';

-- ------------------------------------------------------------
-- 【任务 2.2】CTE + 标量子查询（WHERE / SELECT 里放子查询）
-- 业务需求：在 delivered 订单中，找出「单笔支付总额高于已送达订单平均支付额」的订单，
--           展示 order_id、pay_total、以及比平均值高多少 gap_to_avg，
--           按 pay_total 从高到低取前 10。
-- 思考：上面的 CTE pay_agg 被引用了 3 次，这正是 CTE 相比派生表的优势之一。
-- 请在下方写出你的 SQL：
-- TODO: 2.2 写在这里
WITH pay_agg AS (
    SELECT o.order_id, SUM(p.payment_value) AS pay_total
    FROM orders o
    JOIN order_payments p ON p.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.order_id
)
SELECT order_id,
       ROUND(pay_total, 2) AS pay_total,
       ROUND(pay_total - (SELECT AVG(pay_total) FROM pay_agg), 2) AS gap_to_avg
FROM pay_agg
WHERE pay_total > (SELECT AVG(pay_total) FROM pay_agg)
ORDER BY pay_total DESC
LIMIT 10;

-- ============================================================
-- 窗口函数部分
-- 【任务 3.1】ROW_NUMBER / RANK / DENSE_RANK 三种排名
-- 业务需求：统计每个州的 delivered 订单量，并给出订单量从高到低的排名，
--           同时输出连续序号 rn、并列跳号排名 rk、并列不跳号排名 drk。
-- 要求：先用 CTE state_orders 算出 (state, order_cnt)，
--       主查询用窗口函数计算三列排名，按 rk 升序取前 12 个州。

-- TODO: 3.1 写在这里
WITH state_orders AS (
    SELECT c.customer_state AS state, COUNT(*) AS order_cnt
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_state
)
SELECT state, order_cnt,
       ROW_NUMBER() OVER (ORDER BY order_cnt DESC) AS rn,
       RANK() OVER (ORDER BY order_cnt DESC) AS rk,
       DENSE_RANK() OVER (ORDER BY order_cnt DESC) AS drk
FROM state_orders
ORDER BY rk
LIMIT 12;

-- 思考 3.1 答案（请自己补充）：
-- 答：这 12 个州的订单量互不相同（没有并列），所以三种排名结果一样；当出现相同 `order_cnt` 时：`ROW_NUMBER` 仍给连续序号（1,2），`RANK` 并列同名次但后面跳号（1,1,3），`DENSE_RANK` 并列同名次且不跳号（1,1,2）.

-- ------------------------------------------------------------
-- 【任务 3.2】PARTITION BY：每个品类内部商品销售额 Top 3
-- 业务需求：统计每个品类内销售额排名前 3 的商品，输出 category、product_id、gmv、rn，
--           按 category、rn 升序排列。
-- 要求分两步：
--   ① CTE product_gmv：按 category + product_id 汇总已送达订单的销售额 gmv
--      （品类英文名兜底写法照 1.2：COALESCE(t.product_category_name_english,
--        p.product_category_name, 'uncategorized')）
--   ② CTE ranked：在 product_gmv 基础上用
--      ROW_NUMBER() OVER (PARTITION BY category ORDER BY gmv DESC) AS rn
--   ③ 主查询从 ranked 里筛 WHERE rn <= 3，ORDER BY category, rn
-- 请自己手打完整 SQL（不要复制粘贴）：
WITH product_gmv AS (
    SELECT COALESCE(t.product_category_name_english, p.product_category_name, 'uncategorized') AS category,
           oi.product_id,
           SUM(oi.price) AS gmv
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    JOIN products p ON oi.product_id = p.product_id
    LEFT JOIN product_category_translation t ON p.product_category_name = t.product_category_name
    WHERE o.order_status = 'delivered'
    GROUP BY category, oi.product_id
),
ranked AS (
    SELECT category, product_id, gmv,
           ROW_NUMBER() OVER (PARTITION BY category ORDER BY gmv DESC) AS rn
    FROM product_gmv
)
SELECT category, product_id, gmv, rn
FROM ranked
WHERE rn <= 3
ORDER BY category, rn
LIMIT 218;

-- ------------------------------------------------------------
-- 【任务 3.3】SUM() OVER 累计 + LAG() 环比
-- 业务需求：统计 2017-01 至 2018-08（完整月份）每个月的已送达商品销售额 gmv，
--           同时计算：累计销售额 running_gmv、上月销售额 prev_month_gmv、环比增长率 mom_pct(%)。
-- 思考：为什么 LAG 第一行是 NULL？如果要算“环比增长额”怎么改？
-- 答：因为 LAG 第一行是 NULL，所以环比增长率 mom_pct 第一行是 NULL。
--如果要算环比增长额，只需要把 mom_pct 的公式改成 gmv - LAG(gmv) OVER (ORDER BY month) AS mom_diff 即可。
-- 请自己手打完整 SQL（不要复制粘贴）：
WITH monthly_sales AS (
    SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS month,
           ROUND(SUM(oi.price), 2) AS gmv
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp < '2018-09-01'
    GROUP BY month
)
SELECT month, gmv,
       ROUND(SUM(gmv) OVER (ORDER BY month), 2) AS running_gmv,
       ROUND(LAG(gmv) OVER (ORDER BY month), 2) AS prev_month_gmv,
       ROUND((gmv - LAG(gmv) OVER (ORDER BY month)) / LAG(gmv) OVER (ORDER BY month) * 100, 2) AS mom_pct
FROM monthly_sales
ORDER BY month
LIMIT 20;