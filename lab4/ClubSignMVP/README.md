# ClubSignMVP —— 校园社团活动报名与签到（初始 MVP）

JavaEE8 技术基线的个人项目初始版本，实验四交付物。

## 技术栈（固定基线，禁止升级为 Jakarta EE）
| 层次 | 选型 |
| --- | --- |
| JDK | OpenJDK 1.8.0_504（Temurin），`D:\Java\jdk1.8.0_504` |
| Web 容器 | Apache Tomcat 9.0.121，`D:\apache-tomcat-9.0.121` |
| Servlet API | `javax.servlet.*` 3.1（Tomcat 9 提供，**不使用** `jakarta.servlet.*`） |
| 视图 | JSP 2.3 + JSTL 1.2（`http://java.sun.com/jsp/jstl/core`） |
| 持久层 | 原生 JDBC（`com.mysql.cj.jdbc.Driver`） |
| 数据库 | MySQL 8.0.46，库名 `club_sign_mvp` |
| IDE | Eclipse IDE for Enterprise Java and Web Developers |
| 构建/部署 | Eclipse Dynamic Web Project + Tomcat 9 本地部署 |

## 分层结构
```
src
└── com.clubsign
    ├── entity      Activity            业务实体
    ├── dao         ActivityDao         JDBC 数据访问（列表分页 / 新增）
    ├── service     ActivityService     业务校验与事务边界
    ├── servlet     ActivityListServlet 列表（GET /activity/list）
    │               ActivityAddServlet  新增（GET/POST /activity/add）
    ├── filter      EncodingFilter      UTF-8 编码过滤器
    ├── exception   BizException        业务异常
    └── util        DBUtil              连接与资源关闭
WebContent
├── index.jsp
└── WEB-INF/views/activity/{list,form}.jsp
```

## 核心用例（本阶段已实现前 2 个）
1. 活动列表分页查询（支持名称 / 社团关键字）—— 已实现
2. 新增活动（含时间、人数上限校验并写入 MySQL）—— 已实现
3. 学生报名（名额校验、重复报名拦截）—— 实验五
4. 现场签到（报名状态校验、签到时间记录）—— 实验五
5. 报名 / 签到统计（按社团、按活动聚合）—— 实验五

## 本地运行
1. 执行 `db/activity.sql` 建库建表。
2. Eclipse 导入工程 → 右键 Run As → Run on Server（Tomcat v9.0，JDK 1.8）。
3. 访问 `http://localhost:8080/ClubSignMVP/activity/list`。

> 注意：`src/db.properties` 中的账号密码为本地开发配置，正式部署需替换。
