-- 实验五：活动报名核心业务闭环 —— signup 表
-- 实验七加固：去掉硬编码 `USE club_sign_mvp`，库名由执行命令指定
-- 执行顺序：db/reset.sql -> db/activity.sql -> db/signup.sql（signup 依赖 activity）

DROP TABLE IF EXISTS signup;
CREATE TABLE signup (
  id            INT PRIMARY KEY AUTO_INCREMENT COMMENT '报名记录主键',
  activity_id   INT          NOT NULL COMMENT '所属活动',
  student_no    VARCHAR(12)  NOT NULL COMMENT '学号（8~12 位数字）',
  student_name  VARCHAR(20)  NOT NULL COMMENT '姓名',
  signup_time   DATETIME     NOT NULL COMMENT '报名时间',
  status        TINYINT      NOT NULL DEFAULT 0 COMMENT '0=已报名 1=已取消',
  UNIQUE KEY uk_act_student (activity_id, student_no),
  KEY idx_activity (activity_id),
  CONSTRAINT fk_signup_activity FOREIGN KEY (activity_id) REFERENCES activity (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='活动报名记录';

SELECT COUNT(*) AS signup_rows FROM signup;
