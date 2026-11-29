-- =====================================================================
-- club_user.sql —— 登录账号表（实验八新增）
-- 用法：mysql -uroot -p club_sign_mvp < db/user.sql
-- 说明：口令只存 SHA-256 摘要，明文口令仅出现在下面的演示账号注释里。
--   摘要生成规则：SHA-256(明文口令) 的小写十六进制串
--   admin    / Admin@123   → e86f78a8a3caf0b60d8e74e5942aa6d86dc150cd3c03338aef25b7d2d7e3acc7
--   20241001 / Student@123 → b2a1f4fd0a460606b34c8913e2981dac8d2e283d778aba586c416ee2629bfa54
-- 注意：本脚本不写 USE 库名，库名在命令行指定（避免实验七踩过的“表建到错误的库”）。
-- =====================================================================

CREATE TABLE IF NOT EXISTS club_user (
    id             INT           NOT NULL AUTO_INCREMENT COMMENT '主键',
    username       VARCHAR(32)   NOT NULL COMMENT '登录名',
    password_hash  CHAR(64)      NOT NULL COMMENT 'SHA-256 口令摘要',
    display_name   VARCHAR(40)   NOT NULL COMMENT '展示名',
    role           VARCHAR(10)   NOT NULL DEFAULT 'student' COMMENT 'admin=社团管理员, student=学生',
    student_no     VARCHAR(12)   DEFAULT NULL COMMENT '学生账号绑定的学号',
    status         TINYINT       NOT NULL DEFAULT 1 COMMENT '1=启用, 0=停用',
    created_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_username (username)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '登录账号表';

INSERT INTO club_user (username, password_hash, display_name, role, student_no, status)
SELECT 'admin', 'e86f78a8a3caf0b60d8e74e5942aa6d86dc150cd3c03338aef25b7d2d7e3acc7',
       '社团管理员', 'admin', NULL, 1
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM club_user WHERE username = 'admin');

INSERT INTO club_user (username, password_hash, display_name, role, student_no, status)
SELECT '20241001', 'b2a1f4fd0a460606b34c8913e2981dac8d2e283d778aba586c416ee2629bfa54',
       '潘华美', 'student', '24110741075', 1
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM club_user WHERE username = '20241001');
