-- 实验七加固：数据库重建脚本（先于 activity.sql / signup.sql 执行）
-- 作用：解除外键依赖后再删表，避免 ERROR 3730（Cannot drop table 'activity'
--       referenced by a foreign key constraint 'fk_signup_activity'）。
-- 用法：mysql -uroot -p <库名> < db/reset.sql
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS signup;
DROP TABLE IF EXISTS activity;
SET FOREIGN_KEY_CHECKS = 1;
