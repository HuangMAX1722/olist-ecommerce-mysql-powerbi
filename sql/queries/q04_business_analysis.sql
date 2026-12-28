-- ============================================================
-- Day2 综合业务分析（MySQL 8.4 / Olist 电商库）
-- ============================================================

USE olist_ecommerce;
-- ------------------------------------------------------------
-- 【任务 4.1】客户 RFM 原始指标（R 近度 / F 频次 / M 消费金额）
-- 业务需求：以 2018-11-01 为观察日，统计每位自然客户（customer_unique_id）
--           在已送达（delivered）订单中的：
--             last_purchase  最近一次购买时间 = MAX(o.order_purchase_timestamp)
--             recency_days   近度（天）     = DATEDIFF('2018-11-01', 最近购买时间)
--             frequency      消费频次       = 去重订单数 COUNT(DISTINCT o.order_id)
--             monetary       消费金额       = ROUND(SUM(oi.price), 2)
--           按 monetary 从高到低取前 10 位客户。

-- 请自己手打完整 SQL（不要复制粘贴）：
WITH customer_orders AS (
    SELECT c.customer_unique_id,
           MAX(o.order_purchase_timestamp) AS last_purchase,
           DATEDIFF('2018-11-01', MAX(o.order_purchase_timestamp)) AS recency_days,
           COUNT(DISTINCT o.order_id) AS frequency,
           ROUND(SUM(oi.price), 2) AS monetary
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT *
FROM customer_orders
ORDER BY monetary DESC
LIMIT 10;

-- ------------------------------------------------------------
-- 【任务 4.2】RFM 打分与客户分层（NTILE 分位数 + CASE）
-- 业务需求：在 4.1 的 customer_orders 基础上，给每位客户打 R/F/M 分数（1-4 分），
--           划分客户层级，统计每个层级的客户数、平均消费金额、总消费金额。
-- 步骤：
--   ① customer_orders：照 4.1（可以去掉 last_purchase 列，保留 recency_days、frequency、monetary）
--   ② scored AS：从 customer_orders 选出客户 id、recency_days、frequency、monetary，并加三列：
--        r_score = NTILE(4) OVER (ORDER BY recency_days DESC)   -- 越近分数越高
--        f_score = CASE WHEN frequency >= 4 THEN 4
--                       WHEN frequency = 3 THEN 3
--                       WHEN frequency = 2 THEN 2
--                       ELSE 1 END
--        m_score = NTILE(4) OVER (ORDER BY monetary)            -- 花得越多分数越高
--   ③ segmented AS：从 scored 里 SELECT *，再加一列 segment：
--        CASE
--          WHEN r_score >= 3 AND m_score >= 3 THEN '高价值客户'
--          WHEN r_score = 1 AND m_score >= 3 THEN '流失预警客户'
--          WHEN r_score >= 3 THEN '活跃客户'
--          ELSE '一般客户'
--        END AS segment
--   ④ 主查询：按 segment 分组，输出
--        customer_cnt   = COUNT(*)
--        avg_monetary   = ROUND(AVG(monetary), 2)
--        total_monetary = ROUND(SUM(monetary), 2)
--      按 total_monetary 降序。
-- 预期（边界并列值可能让个别数字有±个位数浮动，总数应为 93,358）：
--   高价值客户     23599 | 235.43 | 5555931.68
--   一般客户       35237 | 108.52 | 3824008.22
--   流失预警客户   11443 | 240.58 | 2752998.02
--   活跃客户       23079 |  47.17 | 1088560.19
-- 请自己手打完整 SQL（不要复制粘贴）：
WITH customer_orders AS (          -- ← 把 4.1 的这段搬过来放最前面
    SELECT c.customer_unique_id,
           DATEDIFF('2018-11-01', MAX(o.order_purchase_timestamp)) AS recency_days,
           COUNT(DISTINCT o.order_id) AS frequency,
           ROUND(SUM(oi.price), 2) AS monetary
    FROM customers c
    JOIN orders o   ON c.customer_id = o.customer_id
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),
scored AS (
    SELECT customer_unique_id,
           recency_days,
           frequency,
           monetary,
           NTILE(4) OVER (ORDER BY recency_days DESC) AS r_score,
           CASE
               WHEN frequency >= 4 THEN 4
               WHEN frequency = 3 THEN 3
               WHEN frequency = 2 THEN 2
               ELSE 1
           END AS f_score,
           NTILE(4) OVER (ORDER BY monetary) AS m_score
    FROM customer_orders
),
segmented AS (
    SELECT *,
        CASE
            WHEN r_score >= 3 AND m_score >= 3 THEN '高价值客户'
            WHEN r_score = 1 AND m_score >= 3 THEN '流失预警客户'
            WHEN r_score >= 3 THEN '活跃客户'
            ELSE '一般客户'
        END AS segment
    FROM scored
)
SELECT
    segment,
    COUNT(*)                     AS customer_cnt,
    ROUND(AVG(monetary), 2)      AS avg_monetary,
    ROUND(SUM(monetary), 2)      AS total_monetary
FROM segmented
GROUP BY segment
ORDER BY total_monetary DESC;

