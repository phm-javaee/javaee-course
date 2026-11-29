<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core"%>
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>登录 - 校园社团活动报名与签到</title>
<style>
body { font-family: "Microsoft YaHei", sans-serif; background: #f5f7fa; margin: 0; }
.wrap { max-width: 400px; margin: 90px auto; background: #fff; border-radius: 10px; padding: 34px 38px;
        box-shadow: 0 6px 22px rgba(0,0,0,.1); }
h1 { font-size: 20px; color: #23527c; margin: 0 0 6px; }
p.sub { color: #888; font-size: 13px; margin: 0 0 22px; }
label { display: block; font-size: 14px; color: #444; margin: 14px 0 5px; }
input[type=text], input[type=password] { width: 100%; box-sizing: border-box; padding: 9px 11px;
        border: 1px solid #ccd6e0; border-radius: 5px; font-size: 14px; }
button { width: 100%; margin-top: 22px; padding: 10px 0; border: 0; border-radius: 5px;
        background: #2d7ff9; color: #fff; font-size: 15px; cursor: pointer; }
button:hover { background: #1f68d6; }
.err { background: #fdecec; color: #c0392b; border: 1px solid #f5c6c6; padding: 8px 12px;
       border-radius: 5px; font-size: 13px; margin-bottom: 6px; }
.tip { background: #fff8e6; color: #8a6d1f; border: 1px solid #f3dfae; padding: 8px 12px;
       border-radius: 5px; font-size: 13px; margin-bottom: 6px; }
.demo { margin-top: 20px; font-size: 12px; color: #888; line-height: 1.8; border-top: 1px dashed #e3e8ef;
        padding-top: 12px; }
</style>
</head>
<body>
<div class="wrap">
	<h1>校园社团活动报名与签到</h1>
	<p class="sub">JavaEE8 · javax.servlet 3.1 · Tomcat 9 · MySQL 8</p>
	<c:if test="${not empty errorMsg}">
		<div class="err">${errorMsg}</div>
	</c:if>
	<c:if test="${param.need == 1 and empty errorMsg}">
		<div class="tip">请先登录后再访问活动与报名页面</div>
	</c:if>
	<c:if test="${param.logout == 1}">
		<div class="tip">已安全退出登录</div>
	</c:if>
	<form method="post" action="${pageContext.request.contextPath}/login">
		<label for="username">用户名</label>
		<input type="text" id="username" name="username" value="${username}" maxlength="32"
			placeholder="社团管理员或学生账号" autocomplete="off">
		<label for="password">密码</label>
		<input type="password" id="password" name="password" maxlength="32" placeholder="请输入密码">
		<button type="submit">登录</button>
	</form>
	<div class="demo">
		演示账号：admin / Admin@123（社团管理员）<br>
		演示账号：20241001 / Student@123（学生，学号 24110741075）
	</div>
</div>
</body>
</html>
