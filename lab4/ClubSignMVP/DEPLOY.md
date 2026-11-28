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
# 1) 建库（首次执行）
mysql -uroot -p -e "CREATE DATABASE IF NOT EXISTS club_sign_mvp DEFAULT CHARACTER SET utf8mb4;"

# 2) 建 activity 表 + 3 条演示数据
mysql -uroot -p club_sign_mvp < db/activity.sql

# 3) 建 signup 报名表（含唯一索引 uk_act_student 与活动外键）
mysql -uroot -p club_sign_mvp < db/signup.sql

# 4) 验证
mysql -uroot -p -e "SHOW TABLES FROM club_sign_mvp; SELECT id,title,capacity,status FROM club_sign_mvp.activity;"
```

数据库连接配置在 `src\db.properties`（编译时会复制到 `WEB-INF\classes\db.properties`）：

```properties
jdbc.driver=com.mysql.cj.jdbc.Driver
jdbc.url=jdbc:mysql://localhost:3306/club_sign_mvp?useUnicode=true&characterEncoding=utf8&useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Shanghai
jdbc.username=root
jdbc.password=Root123456
```

> 生产环境请改用环境变量或 JNDI 数据源，不要把明文口令提交到仓库（本实验为教学环境）。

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
| 活动列表 | `http://localhost:8080/ClubSignMVP/activity/list` | 200，列出 activity 表数据 |
| 活动详情 | `http://localhost:8080/ClubSignMVP/activity/detail?id=1` | 200，显示名额进度与报名表单 |
| 报名提交 | `POST /ClubSignMVP/signup/submit`（activityId/studentNo/studentName） | 302 跳转 `detail?id=x&msg=ok` |
| 命令行自检 | `curl.exe -s -o NUL -w "%{http_code}" http://localhost:8080/ClubSignMVP/activity/list` | `200` |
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
