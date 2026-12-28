-- ============================================================
-- Day2 视图定义（MySQL 8.4 / Olist 电商库）
-- 视图：不存数据，只保存一条 SELECT 的定义；每次查询视图时实时执行。
-- 用途：把常用的“月度销售汇总”口径固化下来，Day3 Power BI 可直接取数。
-- ============================================================

USE olist_ecommerce;

-- ------------------------------------------------------------
-- 【任务 4.3】创建视图 v_monthly_sales
-- 业务需求：把 2017-01 至 2018-08（完整月份）每个月的已送达商品销售额、订单数封装成视图。
CREATE OR REPLACE VIEW v_monthly_sales AS
SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS month,   
       ROUND(SUM(oi.price), 2) AS gmv,
       COUNT(DISTINCT o.order_id) AS order_cnt
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp < '2018-09-01'
GROUP BY month;

-- 验证：应返回 20 行；2017-01 gmv=111798.36 / order_cnt=750；2018-08 gmv=838576.64 / order_cnt=6351
SELECT * FROM v_monthly_sales ORDER BY month;

