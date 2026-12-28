# Day1｜MySQL 8.4 环境搭建、Olist 建库建表与基础查询

日期：2026-12-28
今日目标：搭好 MySQL 8.4 环境，把 Olist 电商数据 8 张表导入 MySQL，完成基础查询练习（增删改查 + SELECT 基础）。

## 今日目标

1. 梳理 Olist 数据集表关系，完成数据库 schema 设计（主键、外键、索引、字段注释）
2. 用脚本把 8 个原始 CSV 批量导入 MySQL 8.4，并校验行数和空值
3. 复习并练习建表与增删改查（CRUD），完成 Day1 基础 SELECT 查询（WHERE / GROUP BY / HAVING / 日期函数等）

## 课程学习

- MySQL 基础：建库建表、INSERT / UPDATE / DELETE / SELECT
- 单表查询：WHERE、ORDER BY、LIMIT、DISTINCT、聚合函数、GROUP BY、HAVING
- 简单多表查询：INNER JOIN
- 日期函数：YEAR()、DATE_FORMAT()

## 课程学习要点

1. `WHERE` 在分组**之前**过滤行；`HAVING` 在分组**之后**过滤组，可以使用聚合函数（如 `HAVING COUNT(*) >= 3000`）。
2. `GROUP BY` 之后，`SELECT` 里只能出现分组列和聚合函数，其他列不能直接选。
3. `DISTINCT` 对结果去重；`COUNT(DISTINCT 列)` 可以统计去重后的数量。
4. `INNER JOIN` 只保留两表都能匹配上的行；关联条件写在 `ON` 后面；表别名让 SQL 更简洁。
5. `DATE_FORMAT(时间, '%Y-%m')` 可以把时间截断到月份，用来做按月统计；日期范围过滤用 `>= 起始 AND < 下一周期起始` 比 `YEAR()` 更清晰且利于索引。
6. 金额字段用 `DECIMAL(10,2)` 存，不用 FLOAT/DOUBLE，避免浮点精度误差。
7. 建表时主键非空唯一，外键保证子表引用的父表记录一定存在；`AUTO_INCREMENT` 自增主键、`DEFAULT` 默认值、`NOT NULL` 都在建表时约束数据质量。

## 完成事项

1. **环境**：本机旧 WAMP 自带的 MySQL 5.5 已不存在（且 5.5 不支持 CTE 和窗口函数），改用 winget 安装 **MySQL 8.4.9**，初始化数据目录、配置 `my.ini`、注册为 Windows 服务 `MySQL84`（开机自启，端口 3306）；Power BI Desktop 也已安装，留到 Day3 用。
2. **建库建表**：编写 `sql/schema.sql`，创建数据库 `olist_ecommerce`（utf8mb4）和 8 张表，设置主键、外键、索引和字段注释；`order_items`、`order_payments`、`order_reviews` 使用复合主键。
3. **CSV 预处理**：编写 `scripts/prepare_csv.py`，把 `data/raw/` 原始 CSV 去掉表头输出到 `data/processed/`（原始数据不入库）。
4. **数据导入**：编写 `sql/import.sql`，用 `LOAD DATA LOCAL INFILE` 导入 8 张表；订单时间、商品品类/尺寸等空字符串用 `NULLIF(@变量,'')` 转成 `NULL`。
5. **数据校验**：核对 8 张表行数全部一致；检查空值、订单时间范围、外键完整性（孤儿记录 0 条）。
6. **CRUD 热身**：编写 `sql/queries/q00_crud_warmup.sql`，用临时练习表完成建表 → 批量 INSERT → UPDATE → DELETE → SELECT → DROP 全流程（执行后自动清理，不影响业务表）。
7. **基础查询**：编写 `sql/queries/q01_basic.sql`，完成 8 道业务问题（7 道基础 + 1 道复购附加题）。
8. **文档**：编写 `docs/data_dictionary.md`，记录 8 张表字段含义、表关系、空值数量和数据质量注意事项。

## 代码执行结果

### 数据导入校验（与原始 CSV 行数完全一致）

| 表名 | 行数 |
|---|---:|
| customers | 99,441 |
| products | 32,951 |
| sellers | 3,095 |
| product_category_translation | 71 |
| orders | 99,441 |
| order_items | 112,650 |
| order_payments | 103,886 |
| order_reviews | 99,224 |

数据质量核查：
- 订单时间空值：`order_approved_at` 160 条、`order_delivered_carrier_date` 1,783 条、`order_delivered_customer_date` 2,965 条
- 商品：品类为空 610 条；名称/描述长度、图片数为空 610 条；重量尺寸为空 2 条；13 个商品所属品类在翻译表缺失
- 评价：评分 1–5 分，均值 4.09；评论内容含跨行文本
- 外键孤儿检查：`order_items`、`order_payments` 关联 `orders` 的孤儿记录均为 0
- 订单时间范围：2016-09-04 21:15:19 ～ 2018-10-17 17:30:18

### q01_basic.sql 关键结果

- 订单状态 8 种，其中 `delivered` 96,478 单、`shipped` 1,107 单、`canceled` 625 单
- 客户数 ≥ 3000 的州有 7 个：SP 41,746、RJ 12,852、MG 11,635、RS 5,466、PR 5,045、SC 3,637、BA 3,380
- 支付方式：credit_card 76,795 笔、boleto 19,784 笔、voucher 5,775 笔、debit_card 1,529 笔、not_defined 3 笔
- 2018 年 1–8 月每月订单 6,000–7,300 单；2018-09 只有 16 单、2018-10 只有 4 单（数据截止 2018-10-17，属于不完整月份）
- 复购客户（自然客户下单 ≥ 2 次）：**2,997 人**

## 遇到的坑

1. **旧 MySQL 版本太老**：本机残留的 WAMP 服务指向已删除的 MySQL 5.5.24，且 5.5 不支持窗口函数和 CTE；重新安装 MySQL 8.4.9 并注册为 `MySQL84` 服务后解决。
2. **LOAD DATA 丢首行**：MySQL 8.4.9（Windows）下 `LOAD DATA LOCAL INFILE ... IGNORE 1 ROWS` 会把表头后面的第 1 行数据也跳过，第一次导入每张表都少了 1 行并触发外键警告；改为用 `scripts/prepare_csv.py` 预先去掉表头、`import.sql` 不用 `IGNORE` 后，8 张表行数全部对齐、0 警告。
3. **空字符串导入报错/警告**：`products` 的名称长度、描述长度、图片数有 610 行为空，初版设为 `NOT NULL` 产生大量警告；改为允许 `NULL` 并用 `NULLIF(@变量, '')` 转换后解决。
4. **customer_id 不能用来算复购**：Olist 的 `customers.customer_id` 是订单粒度（一单一个），最初按 `orders.customer_id` 分组 `HAVING COUNT(*) >= 2` 查不到任何人；改为关联 `customers` 后按 `customer_unique_id` 分组，得到 2,997 个复购客户。

## 思考题

1. **主键和外键分别起什么作用？外键约束保证了什么？**
   主键唯一标识一行记录，非空且唯一；外键在子表引用父表主键，保证引用的记录一定存在（参照完整性），防止出现“孤儿数据”。
2. **WHERE 和 HAVING 的执行时机与区别？**
   WHERE 在分组前对原始行过滤，不能使用聚合函数；HAVING 在 GROUP BY 分组后对组过滤，可以使用聚合函数。先 WHERE → 再 GROUP BY → 再 HAVING → 最后 ORDER BY。
3. **为什么金额类字段用 DECIMAL 而不用 FLOAT？**
   FLOAT/DOUBLE 是二进制浮点数，存小数会有精度误差，多行累加后金额对不上；DECIMAL 是定点数，适合金额等需要精确计算的场景。

## 明日计划（Day2）

多表 JOIN（三表以上关联）、子查询与 CTE（WITH）、窗口函数（ROW_NUMBER / SUM OVER 累计 / LAG 环比），输出业务分析 SQL：月度销售额、品类销售排行、客单价、复购与 RFM 客户分层，并用视图沉淀常用统计。