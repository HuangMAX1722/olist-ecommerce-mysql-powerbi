# Day2｜多表 JOIN、CTE、窗口函数与 Olist 业务分析

日期：2026-12-28
今日目标：掌握多表 JOIN、子查询 / CTE、窗口函数（排名、累计、环比、分位数），完成 Olist 电商业务分析 SQL（品类排行、月度销售、RFM 客户分层）并用视图固化指标口径。

## 今日目标

1. 多表 JOIN：三表以上关联、LEFT JOIN 兜底、识别并避免一对多重复累加
2. 子查询与 CTE（WITH）：派生表、标量子查询、多 CTE 分步拆解
3. 窗口函数：ROW_NUMBER / RANK / DENSE_RANK、PARTITION BY Top-N、SUM OVER 累计、LAG 环比、NTILE 分位
4. 综合业务分析：月度销售额与环比、品类 / 商品排行、RFM 客户分层
5. 视图 `v_monthly_sales`：固化月度销售口径，供 Day3 Power BI 取数

## 课程学习

- 多表连接：INNER JOIN、LEFT JOIN、多对多关联导致的重复累加
- 子查询：FROM 派生表、WHERE / SELECT 标量子查询
- CTE：`WITH name AS (...)`、多个 CTE 用逗号分隔
- 窗口函数：`函数() OVER (PARTITION BY ... ORDER BY ...)`
- 视图：`CREATE OR REPLACE VIEW ... AS SELECT ...`

## 课程学习要点

1. **一对多 JOIN 会撑行**：`orders`（1）→ `order_items`（N）后行数变多，统计订单数要用 `COUNT(DISTINCT o.order_id)`，统计销售额 `SUM(oi.price)` 则正好按明细汇总。
2. **一对多 × 一对多 = 重复累加**：同时 JOIN `order_items` 和 `order_payments` 时，m 行明细 × n 笔支付两两配对，`SUM(payment_value)` 被重复计算；修法是先在 CTE / 派生表里把每张表聚合到订单粒度（一单一行），再 1:1 关联。
3. **LEFT JOIN + COALESCE 兜底**：翻译表有 2 个品类缺失，`INNER JOIN` 会丢商品；`LEFT JOIN` 后用 `COALESCE(英文名, 葡语名, 'uncategorized')` 保留全部商品并给空品类命名。
4. **派生表必须有别名**：`JOIN (SELECT ...) i ON ...`，否则报 `Every derived table must have its own alias`。
5. **CTE 作用域只在本条查询**：下一条查询不能直接引用上一条的 CTE，需要重新定义（或封装成视图）；多个 CTE 之间用逗号，`WITH` 只写一次。
6. **窗口函数不减少行数**：`ROW_NUMBER` 给连续序号；`RANK` 并列跳号；`DENSE_RANK` 并列不跳号。
7. **窗口函数不能直接写在 WHERE 里**：执行顺序是 FROM → WHERE → GROUP BY → 窗口函数 → ORDER BY，所以每组 Top N 要先用 CTE 算出 `rn`，外层再 `WHERE rn <= N`。
8. **`SUM() OVER (ORDER BY month)` 是累计**：默认窗口范围从第一行到当前行；`LAG(col) OVER (ORDER BY month)` 取上月值，第一行返回 NULL，环比 = `(本月 - 上月) / 上月 × 100`。
9. **`NTILE(n)` 按顺序尽量平均切 n 桶**：R、M 可用四分位打分（R 需 `ORDER BY recency_days DESC` 让越近分越高）；F 高度集中（97% 的人只买 1 次），并列太多不适合 NTILE，改用 CASE 分档。
10. **视图是虚拟表**：只保存 SELECT 定义、不存数据，查视图实时执行；适合固化指标口径、简化查询、给 BI 取数，但不会提升底层查询性能。

## 完成事项与代码执行结果

### 1. 多表 JOIN（`sql/queries/q02_join.sql`）

- **任务 1.1 三表内连接**：2018 年 delivered 订单明细前 10 条。同一条件下订单数 52,783，JOIN 明细后为 **60,324 行**（明细粒度 112,650），验证一对多撑行。
- **任务 1.2 品类销售额排行 + LEFT JOIN 兜底**：74 行（71 个英文品类 + 2 个未翻译品类 + 1 个 `uncategorized` 空品类组）。Top3：`health_beauty` 1,233,131.72（9,465 件）、`watches_gifts` 1,116,176.98（5,859 件）、`bed_bath_table` 1,023,434.76（10,953 件）；`uncategorized` 金额 170,726.63。
- **任务 1.3 JOIN 陷阱**：delivered 订单支付总额正确值 **15,422,461.77**；三表直接 JOIN 后 `SUM(pa.payment_value)` 虚高到 **19,776,160.44**（多出 4,353,698.67，约 +28%），原因是明细行 × 支付行重复累加。
- **任务 1.4 先聚合再关联**：用派生表分别汇总每单商品金额、每单支付金额后关联，得到 `orders_cnt = 96,477`、`item_gmv = 13,221,363.14`、`pay_total = 15,422,461.77`。delivered 订单 96,478 单中少 1 单，是订单 `bfbd0f9b...` 有 3 行商品但无支付记录，被 `INNER JOIN` 过滤。

### 2. CTE 与标量子查询（`sql/queries/q03_cte_window.sql`）

- **任务 2.1 CTE 重写 1.4**：`item_agg`、`pay_agg` 两个 CTE，结果与派生表版本完全一致（96477 / 13221363.14 / 15422461.77）。
- **任务 2.2 CTE + 标量子查询**：delivered 订单平均支付额 **159.86**，高于平均的订单 28,530 单；Top1 订单 `03caa2c0...` 支付 13,664.08（比平均高 13,504.22），Top2 7,274.88。

### 3. 窗口函数（`sql/queries/q03_cte_window.sql`）

- **任务 3.1 三种排名**：27 个州按 delivered 订单量排名，前 3 为 SP 40,501、RJ 12,350、MG 11,354。
- **任务 3.2 PARTITION BY 每组 Top3**：每个品类内部商品销售额 Top3，共 **218 行 / 74 个品类**；`agro_industry_and_commerce` 前三商品 9,111.00 / 8,043.00 / 6,885.00。
- **任务 3.3 月度销售额累计与环比**（2017-01 至 2018-08，20 个完整月）：
  - 2017-01：gmv 111,798.36，累计 111,798.36，环比 NULL
  - 2017-02：gmv 234,223.40，累计 346,021.76，环比 +109.51%
  - 2017-11：gmv 987,765.37，为区间单月最高
  - 2018-08：gmv 838,576.64，累计 13,181,027.13，环比 -3.38%

### 4. RFM 客户分层（`sql/queries/q04_business_analysis.sql`）

- **任务 4.1 RFM 原始指标**（观察日 2018-11-01，delivered 订单，按 `customer_unique_id`）：共 **93,358 位客户**；Top1 客户消费 13,440.00（R=398 天，F=1）；Top2 消费 7,388.00（R=579 天，F=2）。
- **任务 4.2 RFM 打分与分层**（R、M 用 NTILE(4)，F 用 CASE）：

| segment | customer_cnt | avg_monetary | total_monetary |
|---|---:|---:|---:|
| 高价值客户 | 23,599 | 235.43 | 5,555,931.68 |
| 一般客户 | 35,237 | 108.52 | 3,824,008.22 |
| 流失预警客户 | 11,443 | 240.58 | 2,752,998.02 |
| 活跃客户 | 23,079 | 47.17 | 1,088,560.19 |

洞察：仅 23,599 名高价值客户贡献约 41% 的消费金额；流失预警客户 11,443 人、人均消费 240.58 为四类最高，属于“曾经高消费但超过约 410 天未购买”的群体，值得优先召回。

### 5. 视图（`sql/views.sql`）

- **任务 4.3 创建 `v_monthly_sales`**：封装 2017-01 至 2018-08 月度已送达销售额、订单数；查询返回 20 行：2017-01 gmv 111,798.36 / 750 单；2018-08 gmv 838,576.64 / 6,351 单。

## 遇到的坑

1. **想求汇总总数却加了 GROUP BY 和 LIMIT**：任务 1.3(a)(b) 初版按 `o.order_id` 分组、排序取前 10，得到的是每单金额；求整体总额应直接 `SUM()` 不加 GROUP BY。
2. **一对多 × 一对多导致金额虚高**：三表直连把支付金额重复累加约 28%；改为先在子查询 / CTE 聚合到订单粒度再关联。
3. **漏定义 CTE 报错 `Table 'olist_ecommerce.customer_orders' doesn't exist`**：任务 4.2 直接引用了 4.1 的 CTE；CTE 只在本条语句有效，需要重新定义 `customer_orders`，并与 `scored` 用逗号连接。
4. **`LEFT JOIN` 后出现 NULL 品类组**：`products` 有 610 行品类为空，`COALESCE` 只写两个参数兜不住 NULL；加第三参数 `'uncategorized'` 命名。
5. **NTILE 的并列边界**：recency、monetary 在分桶边界存在完全相同的值，NTILE 会任意分到相邻桶，分层人数可能出现个位数浮动；F 因 97% 客户只买 1 次改用 CASE 定档。
6. **多余的 LIMIT**：结果行数由条件决定时不必硬写 `LIMIT 20` / `LIMIT 218`，数据一变就失效。

## 思考题

1. **去掉 1.1 的 LIMIT 后行数接近 99,441 还是 112,650？**
   粒度跟着订单明细走，上限是 112,650；带 2018 + delivered 筛选时实际 60,324 行，同条件订单数为 52,783。
2. **窗口排名三种函数为什么在 3.1 中结果相同？**
   前 12 名州的订单量互不相同、没有并列；出现并列时 `ROW_NUMBER` 仍给连续序号，`RANK` 同名次并跳号，`DENSE_RANK` 同名次不跳号。
3. **为什么 LAG 第一行是 NULL？如果要算“环比增长额”怎么改？**
   第一行没有上一行；环比增长额写成 `gmv - LAG(gmv) OVER (ORDER BY month)`。
4. **视图和表的区别？**
   视图不存数据，只保存 SELECT 定义，每次查询实时执行；适合固化口径和简化查询，但不提升查询性能。

## 明日计划（Day3）

Power BI Desktop 连接 MySQL 8.4 → 导入星型模型所需表 / 视图 → 建立表关系 → 编写 DAX 度量值（销售额、订单量、客单价、环比等）→ 制作交互式销售看板并截图归档 → README 定稿、提交并打 v1.0 标签。