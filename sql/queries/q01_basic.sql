-- ============================================================
-- Day1 基础查询练习（MySQL 8.4 / Olist 电商库）
-- 覆盖：WHERE、DISTINCT、GROUP BY、HAVING、聚合函数、ORDER BY、LIMIT、
--       简单 JOIN、日期函数
-- 用法：在 MySQL Workbench 或命令行中整体执行，或选中单题执行
-- ============================================================

USE olist_ecommerce;

-- ------------------------------------------------------------
-- 第 1 题｜WHERE 条件过滤 + LIMIT + ORDER BY
-- 业务需求：查询 2017 年下单、状态为 delivered（已送达）的订单，
--           按下单时间倒序取前 20 条，展示订单号、客户号、下单时间、状态
-- 知识点：WHERE 多条件用 AND；字符串用单引号；LIMIT 限制返回行数
-- 返回：20 行
-- ------------------------------------------------------------
SELECT order_id, customer_id, order_purchase_timestamp, order_status
FROM orders
WHERE order_status = 'delivered'
  AND YEAR(order_purchase_timestamp) = 2017
ORDER BY order_purchase_timestamp DESC
LIMIT 20;

-- ------------------------------------------------------------
-- 第 2 题｜DISTINCT 去重
-- 业务需求：一共有多少种订单状态？分别是什么？
-- 知识点：DISTINCT 对结果去重；想同时知道有几种可以用 COUNT(DISTINCT ...)
-- 返回：8 种状态（approved、canceled、created、delivered、invoiced、
--       processing、shipped、unavailable）
-- ------------------------------------------------------------
SELECT DISTINCT order_status
FROM orders
ORDER BY order_status;

-- ------------------------------------------------------------
-- 第 3 题｜GROUP BY + COUNT 聚合
-- 业务需求：统计每种订单状态对应的订单数量，按数量从高到低排序
-- 知识点：GROUP BY 分组后每组算一个聚合值；SELECT 里只能出现分组列和聚合函数
-- 返回：delivered 96478、shipped 1107、canceled 625、unavailable 609、
--       invoiced 314、processing 301、created 5、approved 2
-- ------------------------------------------------------------
SELECT order_status,
       COUNT(*) AS order_count
FROM orders
GROUP BY order_status
ORDER BY order_count DESC;

-- ------------------------------------------------------------
-- 第 4 题｜GROUP BY + HAVING 分组后过滤
-- 业务需求：统计每个州的客户数量，只保留客户数 >= 3000 的州，按客户数降序
-- 知识点：WHERE 在分组前过滤行，HAVING 在分组后过滤组；
--         HAVING 里可以用聚合函数 COUNT(*)
-- 返回：7 行（SP 41746、RJ 12852、MG 11635、RS 5466、PR 5045、SC 3637、BA 3380）
-- ------------------------------------------------------------
SELECT customer_state,
       COUNT(*) AS customer_count
FROM customers
GROUP BY customer_state
HAVING COUNT(*) >= 3000
ORDER BY customer_count DESC;

-- ------------------------------------------------------------
-- 第 5 题｜简单 INNER JOIN（两表关联）
-- 业务需求：取最近下单的 15 条订单，附带客户所在城市和州
-- 知识点：JOIN 用 ON 写关联条件；表起别名（o、c）让 SQL 更简洁；
--         SELECT 里同名字段要加表前缀
-- 返回：15 行
-- ------------------------------------------------------------
SELECT o.order_id,
       c.customer_city,
       c.customer_state,
       o.order_purchase_timestamp
FROM orders o
INNER JOIN customers c
  ON o.customer_id = c.customer_id
ORDER BY o.order_purchase_timestamp DESC
LIMIT 15;

-- ------------------------------------------------------------
-- 第 6 题｜日期函数 + 按月聚合
-- 业务需求：统计 2018 年每个月的订单量，按月份升序
-- 知识点：DATE_FORMAT(时间, '%Y-%m') 把时间截断到月；
--         对日期范围过滤用 >= / < 边界，比 YEAR() 更利于走索引
-- 返回：2018-01 ~ 2018-08 每月 6000~7000 单左右；
--       2018-09 只有 16 单、2018-10 只有 4 单（数据截止到 2018-10-17，不完整月份）
-- ------------------------------------------------------------
SELECT DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS order_month,
       COUNT(*) AS total_orders
FROM orders
WHERE order_purchase_timestamp >= '2018-01-01'
  AND order_purchase_timestamp <  '2019-01-01'
GROUP BY order_month
ORDER BY order_month;

-- ------------------------------------------------------------
-- 第 7 题｜支付方式分布（GROUP BY + 聚合）
-- 业务需求：统计每种支付方式的支付笔数，按笔数降序
-- 知识点：order_payments 一个订单可能有多笔支付，所以这里统计的是支付记录数
-- 返回：credit_card 76795、boleto 19784、voucher 5775、debit_card 1529、not_defined 3
-- ------------------------------------------------------------
SELECT payment_type,
       COUNT(*) AS payment_records
FROM order_payments
GROUP BY payment_type
ORDER BY payment_records DESC;

-- ------------------------------------------------------------
-- 第 8 题｜附加题：复购客户数（JOIN + 子查询 + HAVING）
-- 业务需求：下单次数 >= 2 的自然客户有多少个？
-- 知识点：customers.customer_id 是“订单粒度”的编号（一单一个，不会重复），
--         判断同一个人要 Group By customer_unique_id；
--         先按人分组 + HAVING 筛出复购客户，再在外层 COUNT(*) 统计人数
-- 返回：2997 人
-- ------------------------------------------------------------
SELECT COUNT(*) AS repeat_customers
FROM (
    SELECT c.customer_unique_id
    FROM customers c
    INNER JOIN orders o
      ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
    HAVING COUNT(*) >= 2
) AS repeat_list;