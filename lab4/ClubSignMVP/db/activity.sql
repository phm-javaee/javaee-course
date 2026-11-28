-- 校园社团活动报名与签到 —— 初始 MVP 数据库脚本（MySQL 8.0.46）
-- 技术基线：JavaEE8 + javax.* + Tomcat 9，持久层 JDBC

CREATE DATABASE IF NOT EXISTS club_sign_mvp
  DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;

USE club_sign_mvp;

DROP TABLE IF EXISTS activity;

CREATE TABLE activity (
  id          INT AUTO_INCREMENT PRIMARY KEY COMMENT '主键',
  title       VARCHAR(100) NOT NULL COMMENT '活动名称',
  club_name   VARCHAR(50)  NOT NULL COMMENT '主办社团',
  place       VARCHAR(100) DEFAULT '' COMMENT '活动地点',
  start_time  DATETIME     NOT NULL COMMENT '开始时间',
  end_time    DATETIME     NOT NULL COMMENT '结束时间',
  capacity    INT          NOT NULL DEFAULT 0 COMMENT '人数上限',
  status      TINYINT      NOT NULL DEFAULT 0 COMMENT '0 报名中 1 已结束 2 已取消',
  create_time DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  KEY idx_club (club_name),
  KEY idx_start (start_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='社团活动表';

-- 初始化 3 条演示数据（后续新增功能会在页面继续写入）
INSERT INTO activity (title, club_name, place, start_time, end_time, capacity, status) VALUES
('校园歌手大赛初赛', '音乐社', '大学生活动中心 301', '2026-12-05 14:00:00', '2026-12-05 17:00:00', 120, 0),
('冬季公益夜跑', '青年志愿者协会', '学校田径场', '2026-12-12 19:00:00', '2026-12-12 21:00:00', 200, 0),
('JavaEE 技术分享会', '计算机协会', '实训楼 B203', '2026-11-20 15:30:00', '2026-11-20 17:30:00', 80, 1);
