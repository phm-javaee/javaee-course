# 项目演示脚本（3—5 分钟现场演示）

> 演示环境：Windows 11 + JDK 1.8.0_504 + Tomcat 9.0.121 + MySQL 8.0.46，
> 访问入口 `http://localhost:8080/ClubSignMVP/login`。
> 演示前先跑 `.\\scripts\\verify-deploy.ps1`，9 项全 PASS 再开始，避免现场翻车。

## 开场（20 秒）

“这是校园社团活动报名与签到系统，JavaEE8 + javax.servlet 3.1 + JSP + JDBC + MySQL 8 + Tomcat 9，
分四层：entity / dao / service / servlet，业务规则统一收在 Service 与 DAO 事务里，不是纯 CRUD。”

## 第 1 幕：未登录拦截（20 秒）

1. 直接访问 `http://localhost:8080/ClubSignMVP/activity/list`；
2. 期望看到浏览器跳到 `login?need=1`，页面提示“请先登录后再访问活动与报名页面”；
3. 说明：“拦截由 `AuthFilter` 做，白名单只放 `/login`、`/logout`、`/health`。”

## 第 2 幕：登录（30 秒）

1. 输入 `admin / Admin@123`，提交；
2. 期望跳回活动列表，右上角出现“当前用户：社团管理员（admin）”与“退出”；
3. 顺手演示错误口令：输入 `admin / wrong`，页面提示“用户名或密码不正确”，且不暴露账号是否存在。

## 第 3 幕：核心功能（60 秒）

1. 活动列表：3 条演示数据、分页与关键字查询（输入“歌手”过滤）；
2. 打开“校园歌手大赛初赛”详情：名额进度条 `已报名/上限`、已报名名单；
3. 用 `20241001 / Student@123` 登录后回到详情页，演示报名成功：填学号 `24110741075` + 姓名，提交后回到详情页提示“报名成功”，名额 +1。

## 第 4 幕：业务规则生效（60 秒）

| 场景 | 操作 | 期望界面提示 |
| --- | --- | --- |
| 重复报名 | 同一学号再提交一次 | “该学号已报名此活动，请勿重复提交” |
| 学号格式 | 学号填 `123` | “学号必须是 8~12 位数字” |
| 名额已满 | 把活动人数上限调到 2 并报满后再提交 | “名额已满（2/2），报名失败” |
| 活动已结束 | 打开“JavaEE 技术分享会”（status=1） | 报名按钮不可用 / 提示“该活动已结束，不能再报名” |

说明：“前三条在 Service 层给可读提示，最终权威判定在 `SignupDao.insertWithRule` 的事务里
用 `SELECT ... FOR UPDATE` + 唯一索引兜住并发，先提示、后兜底，两层都留了证据。”

## 第 5 幕：部署可复现（30 秒）

1. 切到终端执行 `.\\scripts\\verify-deploy.ps1`，滚动展示 9 项 PASS；
2. 打开 `http://localhost:8080/ClubSignMVP/health`：`status=UP`、`db.status=UP`、`source(url)` 显示配置来源；
3. 一句话收尾：“同一份 WAR 换库只改环境变量 `CLUBSIGN_DB_URL`，`DEPLOY.md` 里有 6 类故障分支，搭档按文档独立部署成功。”

## 常见现场问题

| 现象 | 处理 |
| --- | --- |
| 列表 404 | 上下文路径不是 `ClubSignMVP`，看 `webapps` 目录名 |
| 登录报“登录失败（数据库异常）” | 没跑 `db/user.sql`，见 `DEPLOY.md` 11.6 |
| 报名一直“名额已满” | 之前自检脚本写过库，跑 `db/reset.sql` 重建后重导数据 |
| 页面中文乱码 | 确认 `EncodingFilter` 在 `web.xml` 中最先映射 |
