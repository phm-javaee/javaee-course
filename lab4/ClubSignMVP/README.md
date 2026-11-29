# ClubSignMVP —— 校园社团活动报名与签到

个人课程项目（《JAVA EE及高级开发实验》实验四~实验八累计成果）。一个面向校园社团的活动发布、学生报名与签到管理 Web 应用，
技术栈固定在 **JavaEE8 + `javax.*` + Tomcat 9 + MySQL 8**，不升级到 Jakarta EE。

- 仓库地址：<https://github.com/phm-javaee/javaee-course>
- 项目目录：`lab4/ClubSignMVP`（本仓库根目录还保留了历史实验材料，应用本体只在这个目录里）
- 部署手册：**[DEPLOY.md](DEPLOY.md)**（从零复现部署的唯一入口，含故障分支）

## 一、技术栈（固定基线，禁止升级为 Jakarta EE）

| 层次 | 选型 | 说明 |
| --- | --- | --- |
| 语言 / JDK | **Java 8**，OpenJDK 1.8.0_504（Temurin） | `D:\Java\jdk1.8.0_504`，字节码 major version 52 |
| Web 规范 | **JavaEE8**，`javax.servlet.*` 3.1、JSP 2.3 | 全工程只出现 `javax.*`，无 `jakarta.*` |
| Web 容器 | **Apache Tomcat 9.0.121** | Tomcat 10+ 为 `jakarta.*` 命名空间，本工程编译不过 |
| 视图 | JSP + JSTL 1.2（`http://java.sun.com/jsp/jstl/core`） | 标签库 URI 仍为 `java.sun.com`，不是 Jakarta 版 |
| 持久层 | 原生 JDBC（`com.mysql.cj.jdbc.Driver`）、PreparedStatement | 无 ORM、无连接池中间件 |
| 数据库 | **MySQL 8.0.46** Community Server，库名 `club_sign_mvp` | 表：`activity`、`signup`、`club_user` |
| IDE | Eclipse IDE for Enterprise Java and Web Developers | Dynamic Web Project + Tomcat 9 Server Runtime |
| 构建 / 部署 | `javac`（JDK8）编译 + exploded 目录部署到 `webapps\<ctx>` | 亦可用 `scripts/deploy.ps1` 一键完成 |

## 二、核心功能

| 编号 | 功能 | 入口 | 状态 |
| --- | --- | --- | --- |
| F1 | 管理员 / 学生登录、会话保持、未登录拦截、退出 | `GET/POST /login`、`/logout` | 已实现（实验八） |
| F2 | 活动列表分页查询，支持按活动名称 / 主办社团关键字搜索 | `GET /activity/list` | 已实现（实验四） |
| F3 | 新增活动（名称、社团、地点、开始时间、人数上限校验） | `GET/POST /activity/add` | 已实现（实验四） |
| F4 | 活动详情：名额进度、已报名名单、报名表单 | `GET /activity/detail?id=x` | 已实现（实验五） |
| F5 | 学生报名（事务内校验名额与截止时间，唯一索引防重复） | `POST /signup/submit` | 已实现（实验五） |
| F6 | 部署健康检查：容器 / Java / 数据库状态与配置来源 | `GET /health` | 已实现（实验七） |
| F7 | 现场签到与签到率统计 | — | 需求已列入用例，尚未实现（如实说明，不写在报告里假装存在） |

**真实业务规则（不只是 CRUD）**：只有“报名中”的活动可报名；报名必须在活动开始时间之前完成；
已报名人数不得超过人数上限；同一学号对同一活动只能有一条有效报名；学号必须是 8~12 位数字、姓名非空且不超过 20 字。
规则的权威判定在 `SignupDao.insertWithRule` 的数据库事务内（`SELECT ... FOR UPDATE`），Service 层只做可读的前置校验。

## 三、分层结构（仓库内真实存在，无“只在报告里”的文件）

```
lab4/ClubSignMVP
├── src/com/clubsign
│   ├── entity      Activity / Signup / User                     实体
│   ├── dao         ActivityDao / SignupDao / UserDao             JDBC 数据访问
│   ├── service     ActivityService / SignupService / UserService 业务规则与事务边界
│   ├── servlet     ActivityList/Add/Detail、Signup、Health、Login、Logout
│   ├── filter      EncodingFilter（UTF-8）、AuthFilter（登录拦截）
│   ├── exception   BizException                                  业务异常（不抛 500）
│   └── util        DBUtil                                        连接获取、配置外置、健康检查
├── WebContent
│   ├── index.jsp
│   └── WEB-INF
│       ├── web.xml                                               Servlet/Filter 注册（3.1 描述符）
│       ├── lib/{jstl-1.2.jar, mysql-connector-j-8.0.33.jar}
│       └── views/{login.jsp, activity/list.jsp, activity/form.jsp, signup/detail.jsp, error.jsp}
├── db        activity.sql、signup.sql、user.sql、reset.sql        数据库初始化脚本
├── scripts   deploy.ps1、start-tomcat.ps1、verify-deploy.ps1      一键构建/启动/验证
├── Dockerfile、docker-compose.yml                                容器化备选方案
├── src/db.properties.template                                    配置模板（口令占位 CHANGE_ME）
└── DEPLOY.md                                                     部署手册
```

## 四、本地开发启动方式（Eclipse）

1. **准备数据库**（MySQL 8，口令按自己的改）：
   ```powershell
   mysql -uroot -p -e "CREATE DATABASE IF NOT EXISTS club_sign_mvp DEFAULT CHARACTER SET utf8mb4;"
   Get-Content db\activity.sql -Raw | mysql -uroot -p club_sign_mvp
   Get-Content db\signup.sql   -Raw | mysql -uroot -p club_sign_mvp
   Get-Content db\user.sql     -Raw | mysql -uroot -p club_sign_mvp
   ```
2. **配置数据库连接**：`Copy-Item src\db.properties.template src\db.properties`，把 `jdbc.password` 改成自己的口令
   （`db.properties` 已被 `.gitignore` 忽略，不会提交口令）；也可用环境变量 `CLUBSIGN_DB_URL/CLUBSIGN_DB_USERNAME/CLUBSIGN_DB_PASSWORD` 覆盖。
3. **导入工程**：Eclipse → `File > Import > Existing Projects into Workspace` → 选择 `lab4/ClubSignMVP`。
4. **配置 Server**：`Window > Preferences > Server > Runtime Environments` 添加 **Apache Tomcat v9.0**，JRE 选 **JDK 1.8**。
5. **运行**：工程右键 `Run As > Run on Server`，访问 `http://localhost:8080/ClubSignMVP/login`。
6. **演示账号**：`admin / Admin@123`（社团管理员）、`20241001 / Student@123`（学生）。

> 命令行等价方式（不用 IDE）：
> ```powershell
> .\scripts\deploy.ps1                 # 校验 JDK8/Tomcat9 → 编译 → 复制到 webapps\ClubSignMVP
> .\scripts\verify-deploy.ps1          # 部署后自动验证（含登录态）
> ```

## 五、部署方式

完整、可从零复现的部署步骤见 **[DEPLOY.md](DEPLOY.md)**：环境前提 → 数据库初始化（4 个脚本的顺序与原因）→ 构建 →
部署 → 启动 → 验证访问 → 常见问题 → 故障分支（端口冲突 / 数据库连接失败 / Tomcat 版本不对 / WAR 未解压 / 上下文路径错误 / 登录账号表缺失）→ 容器化备选方案。

三种落地方式：
1. **本机 Tomcat 9 exploded 部署**（课程环境实测通过，推荐）；
2. **Docker Compose**（`Dockerfile` + `docker-compose.yml`，MySQL8 + 应用一键启动；本机未安装 Docker，标记为“已提交、未实测”）；
3. **云服务器直部署**（Linux 装 JDK8 + Tomcat9，上传 WAR，安全组放行 8080）。

## 六、配对部署验证

本项目已由 **【搭档姓名】** 在 **Windows 11 + JDK 1.8.0_504 + Tomcat 9.0.121 + MySQL 8.0.46（独立数据库 `club_sign_mvp_partner`、独立上下文 `/ClubSignPartner`）** 环境中独立部署成功。

- 部署方式：只依据本仓库 `DEPLOY.md` 与本仓库源码，未使用开发者机器上的任何中间产物，也未修改源码。
- 部署结果：`/ClubSignPartner/health` 返回 `200 + status=UP`，`db.status=UP`，连接的是搭档自己的 `club_sign_mvp_partner` 库；
  `/activity/list` 与 `/activity/detail?id=1` 均返回 200，报名提交后详情页名额 +1。
- 首次部署暴露并已修复的两个工件缺陷（均已进仓库，搭档侧 pull 后一次复现成功）：
  1. `db/activity.sql`、`db/signup.sql` 写死了 `USE club_sign_mvp`，导致表被建到开发者的库，搭档库报 `Table '...activity' doesn't exist`；
  2. 重建时缺外键清理顺序，报 `ERROR 3730 (HY000): Cannot drop table 'activity' referenced by a foreign key constraint`（后加 `db/reset.sql` 解决）。
- 证据：搭档仓库的部署记录 issue 与本仓库 `docs/` 下归档截图（`01_partner_health.png`、`02_my_health.png`）；搭档对本项目 `DEPLOY.md`
  的可复现性评分为 **4/5**，两条改进建议（补充 JDK/Tomcat 版本硬约束、补充数据库脚本执行顺序）已在 `DEPLOY.md` 第 1、2 节落实。

## 七、提交记录

累计 **18 次**有意义的提交（merge、纯格式化不计），核心提交如下：

| 类型 | 内容 |
| --- | --- |
| chore | 工程骨架：Eclipse Web 工程 + JavaEE8/Tomcat9 facet + web.xml + 建库脚本 |
| feat | Activity 实体、JDBC DAO/Service、列表/新增 Servlet（`javax.servlet.*` 3.1） |
| feat | 活动列表/新增 JSP 页面、JSTL 与 MySQL 驱动依赖，MVP 可运行 |
| feat | Signup 实体与报名 DAO（事务内 `FOR UPDATE` 校验名额与截止时间） |
| feat | 报名核心闭环：业务规则校验 + 详情/报名 Servlet 与 JSP |
| docs | DEPLOY.md 部署手册（构建/初始化/启动/外部访问/FAQ） |
| feat | 实验七部署加固：配置外置 + `/health` + 一键部署与验证脚本 + Dockerfile/compose |
| fix | `deploy.ps1` 支持 `-SkipStart` / `-DbUrl`，多上下文并存 |
| fix | 数据库脚本去掉硬编码 `USE`，新增 `reset.sql` 解外键依赖 |
| feat | 实验八登录模块：`User`/`UserDao`/`UserService` + `LoginServlet`/`LogoutServlet` + `AuthFilter` + `login.jsp` |
| feat | 实验八 `db/user.sql` 账号表与演示账号（SHA-256 口令摘要） |
| fix | 登录后活动列表显示当前用户与退出入口 |
| docs | README 补齐检查清单：技术栈/核心功能/启动方式/配对部署验证 |
| test | `verify-deploy.ps1` 增加登录态校验与未登录拦截断言 |
| docs | 项目演示脚本 `docs/DEMO.md`（3—5 分钟现场演示台词与操作顺序） |
| chore | `.gitignore` 排除 build/dist/口令文件，仓库自查无 `jakarta.*` |

> 最终提交哈希以本仓库 `git log -1` 为准，实验报告提交时记录为实测值。

## 八、仓库自查（实验八清单对应）

| 检查项 | 结论 |
| --- | --- |
| README 含项目简介、技术栈（JavaEE8/`javax.*`/Tomcat9/MySQL）、核心功能、本地启动、DEPLOY 链接 | 通过（本文一~五节） |
| DEPLOY.md 可从零复现，且经他人独立验证 | 通过（第六节 + `DEPLOY.md` 全文） |
| 源码完整分层，无“只在报告里”的文件 | 通过（第三节与实际目录一致） |
| 数据库初始化脚本 | 通过（`db/activity.sql`、`signup.sql`、`user.sql`、`reset.sql`） |
| 配对部署证据 | 通过（第六节） |
| 有意义 commit ≥ 15 次 | 通过（第七节） |
| 无 `jakarta.*`、无 Tomcat10+ 配置、无 JakartaEE 依赖 | 通过（`git grep -n "jakarta\." -- src WebContent` 无结果；文档中的 `jakarta` 仅出现在“禁止升级”的说明句里） |

## 九、许可

课程实验用途，未开源授权，仅用于教学评审。
