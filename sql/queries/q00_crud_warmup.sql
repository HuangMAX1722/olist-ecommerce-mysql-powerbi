-- ============================================================
-- Day1 热身：建表 + 增删改查（CRUD）最小练习
-- 说明：在 olist_ecommerce 库里建一张临时练习表，不碰任何业务表；
--       执行完会自动 DROP，保持数据库干净。
-- 覆盖：CREATE TABLE / INSERT / UPDATE / DELETE / SELECT / DROP TABLE
-- ============================================================

USE olist_ecommerce;

-- 0. 清理旧练习表，保证可重复执行
DROP TABLE IF EXISTS practice_customers;

-- 1. 建表：主键自增、NOT NULL、DEFAULT 默认值、字段注释
CREATE TABLE practice_customers (
    id          INT AUTO_INCREMENT PRIMARY KEY COMMENT '自增主键',
    name        VARCHAR(50)  NOT NULL COMMENT '姓名',
    city        VARCHAR(50)  NULL     COMMENT '城市',
    signup_date DATE         NULL     COMMENT '注册日期',
    points      INT          NOT NULL DEFAULT 0 COMMENT '积分'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Day1 CRUD 练习表';

-- 2. 插入：一条 INSERT 写多行
INSERT INTO practice_customers (name, city, signup_date, points) VALUES
    ('张三', '广州', '2026-12-01', 120),
    ('李四', '深圳', '2026-12-05', 80),
    ('王五', '广州', '2026-12-10', 30),
    ('赵六', '佛山', '2026-12-15', 0);

-- 3. 查询：查看插入后的 4 行
SELECT * FROM practice_customers ORDER BY id;

-- 4. 修改：广州客户的积分加 100
UPDATE practice_customers
SET points = points + 100
WHERE city = '广州';
-- 查看修改结果：张三 220、王五 130

SELECT id, name, city, points
FROM practice_customers
WHERE city = '广州'
ORDER BY id;

-- 5. 删除：删掉积分低于 100 的客户（会删掉李四 80、赵六 0）
DELETE FROM practice_customers
WHERE points < 100;

-- 6. 删除后再查：剩 张三 220、王五 130
SELECT * FROM practice_customers ORDER BY id;

-- 7. 练习结束，删掉临时表，不改动业务表
DROP TABLE IF EXISTS practice_customers;