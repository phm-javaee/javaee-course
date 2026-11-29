# DEPLOY.md —— 校园社团活动报名与签到（ClubSignMVP）部署手册

> 目标读者：**没有参与本项目开发的人**。照着本文从上到下执行，即可从零把这套 JavaEE8 应用跑起来。
> 技术基线（不可更改）：JDK 8 + `javax.servlet.*` + Tomcat 9 + MySQL 8 + JDBC（JDBC 持久层，兼容 JavaEE8）。

---

## 1. 环境前提

| 组件 | 版本要求 | 本项目验证版本 | 说明 |
| --- | --- | --- | --- |
| 操作系统 | Windows 10/11 或 Linux | Windows 11 | Linux 下把 `\` 换 `/`、`xcopy` 换 `cp -r` 即可 |
| JDK | **必须 8**（1.8） | OpenJDK 1.8.0_504 (Temurin)，`D:\Java\jdk1.8.0_504` | 用 JDK 11/17/24 编译 Tomcat 9 会报字节码/模块错误 |
| Web 服务器 | **必须 Tomcat 9.x** | Apache Tomcat 9.0.121，`D:\apache-tomcat-9.0.121` | Tomcat 10+ 是 `jakarta.*` 命名空间，本工程编译不过 |
| 数据库 | MySQL 8.x | MySQL 8.0.46 Community Server | 驱动为 `com.mysql.cj.jdbc.Driver` |
| 构建工具 | 无（纯 javac） | javac 1.8.0_504 | 也可用 Eclipse 导出 WAR |
| 依赖 jar | servlet-api / jsp-api（Tomcat 自带）、`jstl-1.2.jar`、`mysql-connector-j-8.0.33.jar` | 已放在 `WebContent\WEB-INF\lib` | 缺失会导致 JSTL 标签不解析 / 驱动找不到 |

源码根目录：`D:\eclipse-workspace\ClubSignMVP`
- `src\`：Java 源码（entity / dao / service / servlet / filter / util / exception）
- `WebContent\`：JSP、`WEB-INF\web.xml`、`WEB-INF\lib` 依赖
- `db\`：`activity.sql`、`signup.sql`（建表脚本）
- `build\classes\`：编译输出（不是源码，可删除重建）

---

## 2. 数据库初始化

```bash
# 1) 建库（首次执行）——库名由你自己定，脚本内不再写死库名
mysql -uroot -p -e "CREATE DATABASE IF NOT EXISTS club_sign_mvp DEFAULT CHARACTER SET utf8mb4;"

# 2) 重建时先跑 reset.sql（解外键依赖，避免 ERROR 3730）
mysql -uroot -p club_sign_mvp < db/reset.sql

# 3) 建 activity 表 + 3 条演示数据
mysql -uroot -p club_sign_mvp < db/activity.sql

# 4) 建 signup 报名表（含唯一索引 uk_act_student 与活动外键）
mysql -uroot -p club_sign_mvp < db/signup.sql

# 5) 建 club_user 登录账号表 + 两个演示账号（实验八新增，跳过这步无法登录）
mysql -uroot -p club_sign_mvp < db/user.sql

# 5) 验证
mysql -uroot -p -e "SHOW TABLES FROM club_sign_mvp; SELECT id,title,capacity,status FROM club_sign_mvp.activity;"
mysql -uroot -p -e "SELECT username, role, student_no, status FROM club_sign_mvp.club_user;"
```

> 实验七加固说明：`activity.sql` / `signup.sql` 里原来的 `USE club_sign_mvp` 已去掉。
> 写死库名会导致“在 `club_sign_mvp_partner` 上部署时表被建到 `club_sign_mvp`”，页面报
> `Table 'club_sign_mvp_partner.activity' doesn't exist`。现在库名只由 `mysql <库名>` 决定，同一套脚本可以初始化任意库。
> Windows PowerShell 里若 `<` 重定向不可用，可改用 `Get-Content db\activity.sql -Raw | mysql -uroot -p club_sign_mvp`。

数据库连接配置在 `src\db.properties`（编译时会复制到 `WEB-INF\classes\db.properties`）：

```properties
jdbc.driver=com.mysql.cj.jdbc.Driver
jdbc.url=jdbc:mysql://localhost:3306/club_sign_mvp?useUnicode=true&characterEncoding=utf8&useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Shanghai
jdbc.username=root
jdbc.password=Root123456
```

> 生产环境请改用环境变量或 JNDI 数据源，不要把明文口令提交到仓库（本实验为教学环境）。

### 2.1 配置外置（实验七加固①）

配置不再写死在代码里，读取顺序为 **环境变量 > `db.properties` > 内置默认值**：

| 环境变量 | 对应属性 | 说明 |
| --- | --- | --- |
| `CLUBSIGN_DB_URL` | `jdbc.url` | 换库/换机器只改这里，WAR 不用重新打包 |
| `CLUBSIGN_DB_USERNAME` | `jdbc.username` | 默认 `root` |
| `CLUBSIGN_DB_PASSWORD` | `jdbc.password` | 口令只放在环境变量里，不进仓库 |
| `CLUBSIGN_DB_DRIVER` | `jdbc.driver` | 默认 `com.mysql.cj.jdbc.Driver` |
| `CLUBSIGN_CONTEXT` | 上下文路径 | 由 `scripts\deploy.ps1 -ContextPath` 使用 |

不落地任何口令文件的部署方式（推荐）：

```powershell
$env:CLUBSIGN_DB_URL = "jdbc:mysql://localhost:3306/club_sign_mvp?useUnicode=true&characterEncoding=utf8&useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Shanghai"
$env:CLUBSIGN_DB_USERNAME = "root"
$env:CLUBSIGN_DB_PASSWORD = "你的口令"
```

仓库里只保留 `src\db.properties.template`（口令为 `CHANGE_ME`），需要本地覆盖时：

```powershell
Copy-Item src\db.properties.template src\db.properties   # 再改成真实口令，db.properties 已被 .gitignore 忽略
```

---

## 3. 构建（编译成 class）

```powershell
$proj = "D:\eclipse-workspace\ClubSignMVP"
$tc   = "D:\apache-tomcat-9.0.121"
$jdk  = "D:\Java\jdk1.8.0_504"

# 清空并重建输出目录
Remove-Item -Recurse -Force "$proj\build\classes" -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path "$proj\build\classes" | Out-Null

# 收集全部源文件
$files = Get-ChildItem "$proj\src" -Recurse -Filter *.java | ForEach-Object { $_.FullName }

# classpath：Tomcat 的 servlet/jsp API + MySQL 驱动
$cp = "$tc\lib\servlet-api.jar;$tc\lib\jsp-api.jar;$proj\WebContent\WEB-INF\lib\mysql-connector-j-8.0.33.jar"

# 用 JDK 8 编译（-source/-target 1.8，UTF-8 源码）
& "$jdk\bin\javac.exe" -encoding UTF-8 -source 1.8 -target 1.8 -cp $cp -d "$proj\build\classes" $files
```

编译成功时无输出、`$LASTEXITCODE = 0`，`build\classes` 下生成 13 个 `.class`。

（可选）打成 WAR 交给 Tomcat 自动解包：

```powershell
# 目录形式打包（等价于 Eclipse 的 Export > WAR file）
Compress-Archive -Path "$proj\WebContent\*" -DestinationPath "$proj\dist\ClubSignMVP.zip" -Force
# Tomcat 只认 .war，重命名后放到 webapps 即可
Move-Item "$proj\dist\ClubSignMVP.zip" "$proj\dist\ClubSignMVP.war" -Force
```

---

## 4. 部署（exploded 目录方式，推荐调试用）

```powershell
$proj = "D:\eclipse-workspace\ClubSignMVP"
$dst  = "D:\apache-tomcat-9.0.121\webapps\ClubSignMVP"

# 1) 复制 WebContent（JSP、web.xml、WEB-INF/lib）
Copy-Item -Path "$proj\WebContent\*" -Destination $dst -Recurse -Force

# 2) 复制编译产物到 WEB-INF\classes
New-Item -ItemType Directory -Force -Path "$dst\WEB-INF\classes" | Out-Null
Copy-Item -Path "$proj\build\classes\*" -Destination "$dst\WEB-INF\classes" -Recurse -Force

# 3) 关键：db.properties 必须位于 WEB-INF\classes 根目录，否则 DBUtil 抛 IllegalStateException
Copy-Item -Path "$proj\src\db.properties" -Destination "$dst\WEB-INF\classes\db.properties" -Force
```

WAR 方式：`Copy-Item "$proj\dist\ClubSignMVP.war" "D:\apache-tomcat-9.0.121\webapps\"`，Tomcat 启动时自动解包。

---

## 5. 启动

```powershell
$env:JAVA_HOME  = "D:\Java\jdk1.8.0_504"      # 必须指向 JDK8
$env:CATALINA_HOME = "D:\apache-tomcat-9.0.121"

# 前台方式（日志直接输出，关闭窗口即停止）
& "$env:CATALINA_HOME\bin\catalina.bat" run

# 后台方式（推荐部署验证用）
Start-Process -FilePath "$env:CATALINA_HOME\bin\catalina.bat" -ArgumentList "run" `
  -WindowStyle Hidden -RedirectStandardOutput "$env:CATALINA_HOME\logs\console.log"
```

启动成功的标志（`logs\console.log` / 控制台输出）：

```
Server version: Apache Tomcat/9.0.121
JVM Version:     1.8.0_504-b00
Server startup in [xxxx] milliseconds
```

---

## 6. 验证访问

| 验证点 | 命令 / 地址 | 期望结果 |
| --- | --- | --- |
| 本机首页 | `http://localhost:8080/ClubSignMVP/` | 200，显示系统首页 |
| 登录页（实验八新增） | `http://localhost:8080/ClubSignMVP/login` | 200，显示登录表单与两个演示账号 |
| 未登录访问受保护页 | `http://localhost:8080/ClubSignMVP/activity/list` | 302 跳转 `login?need=1`（不是 500） |
| 登录成功 | `POST /ClubSignMVP/login`（username=admin, password=Admin@123） | 302 跳转 `activity/list`，会话中出现 `currentUser` |
| 活动列表（登录后） | `http://localhost:8080/ClubSignMVP/activity/list` | 200，列出 activity 表数据，右上角显示“当前用户” |
| 活动详情 | `http://localhost:8080/ClubSignMVP/activity/detail?id=1` | 200，显示名额进度与报名表单 |
| 报名提交 | `POST /ClubSignMVP/signup/submit`（activityId/studentNo/studentName） | 302 跳转 `detail?id=x&msg=ok` |
| 命令行自检 | `curl.exe -s -o NUL -w "%{http_code}" http://localhost:8080/ClubSignMVP/activity/list` | `200` |
| 健康检查（实验七加固②） | `http://localhost:8080/ClubSignMVP/health` | `200`，JSON 中 `"status":"UP"`、`db.status=UP`；数据库不通时为 `503` + `status=DEGRADED` |
| 自动验证脚本 | `.\scripts\verify-deploy.ps1` | 6 项全 PASS，退出码 0 |
| 局域网访问 | `http://<本机局域网IP>:8080/ClubSignMVP/activity/list` | 200，手机/另一台电脑同 Wi-Fi 可打开 |

取本机局域网 IP：

```powershell
Get-NetIPAddress -AddressFamily IPv4 | Where-Object {$_.IPAddress -notlike "127.*"} | Select IPAddress,InterfaceAlias
# 本项目实测为 10.16.12.110（WLAN）
```

放行 8080（**需要管理员权限**）：

```powershell
netsh advfirewall firewall add rule name="ClubSignMVP-8080" dir=in action=allow protocol=TCP localport=8080 profile=any
```

---

## 7. 常见问题（FAQ）

| 现象 | 原因 | 处理 |
| --- | --- | --- |
| 启动报 `Could not create the Java Virtual Machine` / 类版本不支持 | `JAVA_HOME` 指向了 JDK 11/17/24 | 显式设置 `$env:JAVA_HOME="D:\Java\jdk1.8.0_504"` 后重启 Tomcat |
| `java.lang.ClassNotFoundException: com.mysql.cj.jdbc.Driver` | 驱动 jar 没进 `WEB-INF\lib`，或没被复制到部署目录 | 复制 `mysql-connector-j-8.0.33.jar` 到 `WEB-INF\lib` 并重启 |
| `db.properties 未找到` | 只复制了 class，没复制资源文件 | 复制 `src\db.properties` 到 `WEB-INF\classes\` |
| `The absolute uri: http://java.sun.com/jsp/jstl/core cannot be resolved` | 缺 JSTL 1.2 | 放 `jstl-1.2.jar` 到 `WEB-INF\lib`（不要用 jakarta 版 JSTL 3.0） |
| 页面中文乱码 | 未经过编码过滤器 / 连接串缺 `characterEncoding=utf8` | 确认 `EncodingFilter` 已映射 `/*`，连接串含 `useUnicode=true&characterEncoding=utf8` |
| 本机能访问、手机访问超时 | Windows 防火墙未放行 8080 | 管理员执行第 6 节的 `netsh` 命令；确认手机与电脑在同一 Wi-Fi、未开 AP 隔离 |
| 改了 Java 代码但页面行为没变 | Tomcat 已加载旧 class | 重启 Tomcat（`Ctrl+C` 或 `shutdown.bat`），不要只覆盖文件 |
| `Public Key Retrieval is not allowed` | MySQL 8 默认认证插件 | 连接串加 `allowPublicKeyRetrieval=true` |

---

## 8. 备选方案：Docker 容器部署（草稿，未在实验环境执行）

本机未安装 Docker，以下为可选路线，供后续迁移使用。

`Dockerfile`：

```dockerfile
# 基于 Tomcat 9 + JDK8 官方镜像（不能选 tomcat:10 / jakarta 版本）
FROM tomcat:9.0-jdk8-temurin
RUN rm -rf /usr/local/tomcat/webapps/*
COPY ClubSignMVP.war /usr/local/tomcat/webapps/ClubSignMVP.war
EXPOSE 8080
CMD ["catalina.sh", "run"]
```

`docker-compose.yml`：

```yaml
services:
  mysql:
    image: mysql:8.0
    environment:
      MYSQL_ROOT_PASSWORD: Root123456
      MYSQL_DATABASE: club_sign_mvp
    ports: ["3306:3306"]
    volumes: ["./db:/docker-entrypoint-initdb.d"]
  app:
    build: .
    ports: ["8080:8080"]
    environment:
      # 容器内数据库主机名是服务名 mysql，需把 db.properties 的 host 改为 mysql
      TZ: Asia/Shanghai
    depends_on: [mysql]
```

构建与启动：

```bash
docker compose up -d --build
docker compose logs -f app
curl -I http://localhost:8080/ClubSignMVP/activity/list
```

> 注意：容器内 `jdbc.url` 的 `localhost` 要改成 `mysql`，否则连不上数据库。

---

## 9. 云服务器直部署（备选）

```bash
# 1) 安装 JDK8 与 Tomcat9（以 Ubuntu 为例）
sudo apt update && sudo apt install -y openjdk-8-jdk
wget https://dlcdn.apache.org/tomcat/tomcat-9/v9.0.121/bin/apache-tomcat-9.0.121.tar.gz
tar -zxvf apache-tomcat-9.0.121.tar.gz && sudo mv apache-tomcat-9.0.121 /opt/tomcat9

# 2) 上传 WAR 并启动
scp dist/ClubSignMVP.war root@<server-ip>:/opt/tomcat9/webapps/
export JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
/opt/tomcat9/bin/startup.sh && tail -f /opt/tomcat9/logs/catalina.out

# 3) 安全组/防火墙放行 8080，然后浏览器访问
#    http://<server-ip>:8080/ClubSignMVP/activity/list
```

---

## 10. 一分钟自检清单

1. `java -version` 显示 1.8.x
2. `catalina.bat version` 显示 Tomcat 9.0.121 + JVM 1.8
3. `mysql -uroot -p -e "select 1"` 正常
4. `http://localhost:8080/ClubSignMVP/activity/list` 返回 200
5. 详情页报名一次 → 名单与名额 +1 → 刷新不重复
6. 同一学号再报一次 → 提示“该学号已报名此活动”
7. 名额满后再报 → 提示“名额已满”

---

## 11. 故障分支（实验七加固④：按现象直接跳到对应小节）

### 11.1 端口冲突：`Address already in use: bind`

```powershell
Get-NetTCPConnection -LocalPort 8080 -State Listen | Select LocalPort,OwningProcess
Get-Process -Id (Get-NetTCPConnection -LocalPort 8080 -State Listen).OwningProcess
# 方案 A：停掉占用进程（确认不是别的业务）
Stop-Process -Id <PID>
# 方案 B：换端口启动（server.xml 会被脚本改写并自动备份 server.xml.bak-lab7）
.\scripts\start-tomcat.ps1 -HttpPort 8081
```
验证：`http://localhost:8081/ClubSignMVP/health` 返回 200。

### 11.2 数据库连接失败：`/health` 返回 503 且 `db.status=DOWN`

依次排除（每步都有独立判据）：

```powershell
# a) MySQL 服务是否在跑
Get-Service MySQL80
# b) 口令与库是否存在
mysql -uroot -p -e "SHOW DATABASES LIKE 'club_sign_mvp';"
# c) 驱动是否在部署目录
Test-Path "D:\apache-tomcat-9.0.121\webapps\ClubSignMVP\WEB-INF\lib\mysql-connector-j-8.0.33.jar"
# d) 生效的配置来源（看 /health 的 db.config 字段：source=env 还是 db.properties）
curl.exe -s http://localhost:8080/ClubSignMVP/health
```
常见根因：口令错（`Access denied`）、库名错（`Unknown database`）、连接串缺 `allowPublicKeyRetrieval=true`（`Public Key Retrieval is not allowed`）、`db.properties` 没进 `WEB-INF\classes`（`IllegalStateException: 数据库连接未配置`）。

补充两个实测遇到的独立问题：

- **`Table 'xxx.activity' doesn't exist`，但 `SHOW TABLES` 在另一个库里能看到表**
  → 原因：SQL 脚本里写死了 `USE club_sign_mvp`（v1 版本），在独立库上部署时把表建到了别的库。
  → 处理：执行新版 `db/activity.sql`、`db/signup.sql`（已去掉 `USE`），命令里显式指定库名；再用 `SHOW TABLES FROM <你的库>` 复核。
- **`ERROR 3730: Cannot drop table 'activity' referenced by a foreign key constraint`**
  → 原因：signup 表的外键 `fk_signup_activity` 指向 activity，而 `activity.sql` 开头会 `DROP TABLE activity`。
  → 处理：重建时先执行 `db/reset.sql`（脚本内 `SET FOREIGN_KEY_CHECKS=0` 再删两张表），或直接 `DROP DATABASE` 后按顺序重建。

### 11.3 Tomcat 版本不对：Tomcat 10/11 启动后 404 或 `NoClassDefFoundError: javax/servlet/http/HttpServlet`

```powershell
& "D:\apache-tomcat-9.0.121\bin\version.bat"    # 必须显示 Apache Tomcat/9.0.x
```
Tomcat 10+ 把 API 换成了 `jakarta.servlet.*`，本工程按 JavaEE8 的 `javax.servlet.*` 编译，必须用 9.x；不要为了“版本新”去改 import。

### 11.4 WAR 包未解压：访问 404，`webapps\ClubSignMVP\` 目录不存在或不完整

```powershell
# WAR 方式：确认包已放到 webapps 且 Tomcat 有权限解压
Get-ChildItem "D:\apache-tomcat-9.0.121\webapps" | Select Name,LastWriteTime
Get-Content "D:\apache-tomcat-9.0.121\logs\catalina.*.log" -Tail 40 | Select-String "Deploying|Deployment|Exception"
```
判据：目录下必须有 `WEB-INF\classes\com\clubsign\servlet\HealthServlet.class` 与 `WEB-INF\lib\jstl-1.2.jar`；缺失说明只复制了 JSP 没复制 class，用 `.\scripts\deploy.ps1` 重新部署。WAR 必须是真正的 zip 包（`Compress-Archive` 生成后要改成 `.war`），直接改扩展名的目录压缩包 Tomcat 解不出来。

### 11.5 上下文路径错误：`/ClubSignMVP/activity/list` 404，而 `/activity/list` 却 404 也不同

```powershell
# 确认部署目录名 = 访问路径
Get-ChildItem "D:\apache-tomcat-9.0.121\webapps" -Directory | Select Name
# 用脚本显式指定上下文路径重新部署
.\scripts\deploy.ps1 -ContextPath ClubSignCheck
```
规则：`webapps\<ctx>` 的目录名就是 URL 里的 `<ctx>`；WAR 名同理。若不想带上下文路径，把目录命名为 `ROOT`。改完必须重启 Tomcat，热改目录名不会被识别。

### 11.6 登录报错 `Table '...club_user' doesn't exist` 或登录页 500（实验八新增）

```powershell
# a) 账号表是否建了（漏跑第 5 步是最常见原因）
mysql -uroot -p -e "SHOW TABLES FROM club_sign_mvp LIKE 'club_user';"
# b) 没建就补跑（脚本可重复执行，不会重复插账号）
Get-Content db\user.sql -Raw | mysql -uroot -p club_sign_mvp
# c) 表在但登录仍 500：看 catalina 日志确认是 club_user 而不是别的库
Select-String -Path "D:\apache-tomcat-9.0.121\logs\localhost.*.log" -Pattern "club_user|SQLException" | Select -Last 5
```
判据：登录页能打开但提交后报“登录失败（数据库异常）”基本就是账号表缺失或连到了另一个库；`/health` 的 `db.config` 字段可以看到实际连的是哪个库。

---

## 12. 部署工件清单（对应仓库实际路径）

| 工件 | 仓库路径 | 作用 | 状态 |
| --- | --- | --- | --- |
| 容器镜像定义 | `/Dockerfile` | Tomcat9+JDK8 单阶段镜像，镜像内编译，不含口令 | 已编写，本机无 Docker 未实测 |
| 编排文件 | `/docker-compose.yml` | MySQL8 + 应用一键启动，DB 地址用服务名 `mysql` | 已编写，未实测 |
| 部署手册 | `/DEPLOY.md` | 环境前提、构建、初始化、启动、验证、故障分支 | 已实测 |
| 数据库初始化脚本 | `/db/activity.sql`、`/db/signup.sql` | 建表 + 演示数据 + 唯一索引/外键 | 已实测 |
| 配置模板 | `/src/db.properties.template` | 口令占位 `CHANGE_ME`，环境变量优先 | 已实测 |
| 一键构建部署脚本 | `/scripts/deploy.ps1` | 校验 JDK8/Tomcat9 → javac → 复制到 webapps\<ctx> | 已实测 |
| 启动脚本（端口/配置外置） | `/scripts/start-tomcat.ps1` | 改 server.xml 端口（带备份）、注入环境变量、等端口就绪 | 已实测 |
| 部署后验证脚本 | `/scripts/verify-deploy.ps1` | 6 项断言，退出码 0/1 | 已实测 |
| 健康检查端点 | `/src/com/clubsign/servlet/HealthServlet.java`、`/WebContent/WEB-INF/web.xml` | `/health` 输出容器/Java/DB 状态 | 已实测 |

---

## 13. 一键脚本用法（最短路径）

```powershell
cd D:\eclipse-workspace\ClubSignMVP
.\scripts\deploy.ps1                                # 构建 + 部署 + 启动（默认 8080/ClubSignMVP）
.\scripts\verify-deploy.ps1                         # 部署后验证，6 项全 PASS 才算部署完成
.\scripts\start-tomcat.ps1 -HttpPort 8081           # 换端口重新拉起（自动备份 server.xml）
```

