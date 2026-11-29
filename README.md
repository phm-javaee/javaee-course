# javaee-course —— 校园社团活动报名与签到（JavaEE8 课程项目）

《JAVA EE及高级开发实验》个人课程项目仓库。应用本体在 **[lab4/ClubSignMVP](lab4/ClubSignMVP)**，
技术栈固定为 **JavaEE8 + `javax.servlet.*` 3.1 + Tomcat 9 + MySQL 8**，不升级到 Jakarta EE。

## 项目简介

面向校园社团的活动发布、学生报名与报名的 Web 应用：社团管理员发布活动并设置人数上限；学生登录后查询活动、
在名额未满且未到开始时间时报名；重复报名、名额已满、活动已结束等情况由业务规则拦截；
另提供 `/health` 健康检查与一键部署/验证脚本，便于他人复现部署。

## 技术栈（固定基线）

| 层次 | 选型 |
| --- | --- |
| JDK | OpenJDK **1.8.0_504**（Temurin），`D:\Java\jdk1.8.0_504` |
| Web 规范 | **JavaEE8**，`javax.servlet.*` 3.1、JSP 2.3、JSTL 1.2（`http://java.sun.com/jsp/jstl/core`） |
| Web 容器 | **Apache Tomcat 9.0.121**（Tomcat 10+ 的命名空间本工程编译不过） |
| 持久层 | 原生 JDBC + PreparedStatement（`com.mysql.cj.jdbc.Driver`） |
| 数据库 | **MySQL 8.0.46**，库 `club_sign_mvp`，表 `activity` / `signup` / `club_user` |
| IDE / 构建 | Eclipse Dynamic Web Project；`javac`（JDK8）编译后部署到 `webapps\<ctx>` |

## 核心功能

| 功能 | 入口 |
| --- | --- |
| 登录 / 退出、未登录拦截、会话保持 | `GET/POST /login`、`/logout` |
| 活动列表分页与关键字查询 | `GET /activity/list` |
| 新增活动（时间、人数上限校验） | `GET/POST /activity/add` |
| 活动详情（名额进度、报名名单、报名表单） | `GET /activity/detail?id=x` |
| 学生报名（事务内校验名额与截止，唯一索引防重复） | `POST /signup/submit` |
| 部署健康检查（容器 / Java / 数据库 / 配置来源） | `GET /health` |

业务规则：仅“报名中”且未到开始时间的活动可报名；同一学号不可重复报名；已报名人数不得超过上限；
学号 8~12 位数字、姓名非空且 ≤20 字。权威判定在 `SignupDao.insertWithRule` 的数据库事务内（`SELECT ... FOR UPDATE`）。

## 本地开发启动

1. 建库并初始化（MySQL 8）：
   ```powershell
   mysql -uroot -p -e "CREATE DATABASE IF NOT EXISTS club_sign_mvp DEFAULT CHARACTER SET utf8mb4;"
   Get-Content db\activity.sql -Raw | mysql -uroot -p club_sign_mvp
   Get-Content db\signup.sql   -Raw | mysql -uroot -p club_sign_mvp
   Get-Content db\user.sql     -Raw | mysql -uroot -p club_sign_mvp
   ```
   （以上命令在 `lab4/ClubSignMVP` 目录下执行）
2. `Copy-Item src\db.properties.template src\db.properties`，把 `jdbc.password` 改为自己的口令
   （也可用环境变量 `CLUBSIGN_DB_URL` / `CLUBSIGN_DB_USERNAME` / `CLUBSIGN_DB_PASSWORD` 覆盖）。
3. Eclipse 导入 `lab4/ClubSignMVP` → 配置 **Tomcat v9.0** 运行时（JRE 选 JDK 1.8）→ `Run As > Run on Server`。
4. 访问 `http://localhost:8080/ClubSignMVP/login`，演示账号 `admin / Admin@123`、`20241001 / Student@123`。

命令行等价方式：`.\scripts\deploy.ps1`（编译+部署）、`.\scripts\verify-deploy.ps1`（9 项自动验证）。

## 部署方式

完整可复现的部署步骤见 **[lab4/ClubSignMVP/DEPLOY.md](lab4/ClubSignMVP/DEPLOY.md)**：
环境前提 → 数据库初始化 → 构建 → 部署 → 启动 → 验证访问 → 常见问题 → 故障分支（端口冲突 / 数据库连接失败 /
Tomcat 版本不对 / WAR 未解压 / 上下文路径错误 / 登录账号表缺失）→ Docker Compose 备选方案。

## 配对部署验证

本项目已由 **【搭档姓名】** 在 **Windows 11 + JDK 1.8.0_504 + Tomcat 9.0.121 + MySQL 8.0.46**
（独立库 `club_sign_mvp_partner`、独立上下文 `/ClubSignPartner`）中仅依据本仓库 `DEPLOY.md` 独立部署成功：
`/ClubSignPartner/health` 返回 `200 + status=UP`、`db.status=UP`，活动列表与报名提交均正常。
首次部署暴露的“SQL 写死库名”“外键依赖导致 ERROR 3730”两个工件缺陷已修复并入库，
搭档对本项目 `DEPLOY.md` 的可复现性评分 **4/5**。证据截图见
[lab4/ClubSignMVP/docs/screenshots](lab4/ClubSignMVP/docs/screenshots)。

## 提交记录

累计 **23 次**提交（含实验四~八的功能、修复与文档），`merge` 类与纯格式提交不计；
逐一清单见 [lab4/ClubSignMVP/README.md](lab4/ClubSignMVP/README.md#七提交记录)。
最终提交哈希以 `git log -1` 为准（实验八提交为 `6264bed`）。

## 仓库自查

源码完整分层（entity / dao / service / servlet / filter / util / exception），
数据库脚本齐全（`activity.sql`、`signup.sql`、`user.sql`、`reset.sql`），
代码与视图中无 `jakarta.*`、无 Tomcat 10+ 配置、无 JakartaEE 依赖。
