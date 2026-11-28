<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>校园社团活动报名与签到</title>
<style>
body { font-family: "Microsoft YaHei", sans-serif; background: #f5f7fa; margin: 0; }
.wrap { max-width: 880px; margin: 60px auto; background: #fff; border-radius: 10px; padding: 36px 44px;
        box-shadow: 0 6px 22px rgba(0,0,0,.08); }
h1 { color: #23527c; font-size: 26px; margin: 0 0 10px; }
p.sub { color: #666; font-size: 14px; margin: 0 0 26px; }
ul { padding-left: 20px; color: #333; font-size: 15px; line-height: 2; }
a.btn { display: inline-block; margin-top: 24px; padding: 10px 22px; background: #2d7ff9; color: #fff;
        text-decoration: none; border-radius: 6px; font-size: 15px; }
a.btn:hover { background: #1f68d6; }
.tag { display:inline-block; background:#eaf2ff; color:#2d7ff9; border-radius:4px; padding:2px 8px; font-size:12px; margin-right:6px;}
</style>
</head>
<body>
<div class="wrap">
	<h1>校园社团活动报名与签到</h1>
	<p class="sub">JavaEE8 + Servlet 3.1 + JSP + JDBC + MySQL 8 + Tomcat 9（javax.* 技术基线）</p>
	<ul>
		<li><span class="tag">活动</span>社团活动发布、列表分页查询（本实验 MVP）</li>
		<li><span class="tag">报名</span>学生报名、名额校验（实验五）</li>
		<li><span class="tag">签到</span>活动当天扫码/手动签到（实验五）</li>
		<li><span class="tag">统计</span>报名率与签到率统计（实验五）</li>
	</ul>
	<a class="btn" href="<%=request.getContextPath()%>/activity/list">进入活动列表</a>
</div>
</body>
</html>
