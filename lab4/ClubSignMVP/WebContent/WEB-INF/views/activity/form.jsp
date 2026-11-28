<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core"%>
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>新增活动 - 校园社团活动报名与签到</title>
<style>
body { font-family: "Microsoft YaHei", sans-serif; background: #f5f7fa; margin: 0; }
.wrap { max-width: 720px; margin: 40px auto; background: #fff; border-radius: 10px; padding: 28px 34px;
        box-shadow: 0 6px 22px rgba(0,0,0,.08); }
h1 { font-size: 20px; color: #23527c; margin: 0 0 18px; }
label { display: block; font-size: 14px; color: #444; margin: 14px 0 6px; }
input { width: 100%; box-sizing: border-box; padding: 9px 11px; border: 1px solid #ccd6e0;
        border-radius: 5px; font-size: 14px; }
.err { background: #fdecec; color: #d9534f; border: 1px solid #f5c2c0; padding: 8px 12px;
       border-radius: 5px; font-size: 14px; margin-bottom: 10px; }
.ops { margin-top: 24px; }
button { padding: 9px 22px; border: 0; border-radius: 5px; background: #2d7ff9; color: #fff; font-size: 15px; cursor: pointer; }
a.back { margin-left: 14px; color: #2d7ff9; text-decoration: none; font-size: 14px; }
</style>
</head>
<body>
<div class="wrap">
	<h1>新增活动</h1>
	<c:if test="${not empty errorMsg}">
		<div class="err">${errorMsg}</div>
	</c:if>
	<form action="${pageContext.request.contextPath}/activity/add" method="post">
		<label>活动名称 *</label>
		<input type="text" name="title" value="${title}" placeholder="例如：校园歌手大赛初赛" required>

		<label>主办社团 *</label>
		<input type="text" name="clubName" value="${clubName}" placeholder="例如：音乐社" required>

		<label>活动地点</label>
		<input type="text" name="place" value="${place}" placeholder="例如：大学生活动中心 301">

		<label>开始时间 *</label>
		<input type="datetime-local" name="startTime" value="${startTime}" required>

		<label>结束时间 *</label>
		<input type="datetime-local" name="endTime" value="${endTime}" required>

		<label>人数上限 *</label>
		<input type="number" name="capacity" value="${capacity}" min="1" placeholder="例如：120" required>

		<div class="ops">
			<button type="submit">保存</button>
			<a class="back" href="${pageContext.request.contextPath}/activity/list">返回列表</a>
		</div>
	</form>
</div>
</body>
</html>
