<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core"%>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt"%>
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>活动详情与报名 - 校园社团活动报名与签到</title>
<style>
body { font-family: "Microsoft YaHei", sans-serif; background: #f5f7fa; margin: 0; }
.wrap { max-width: 900px; margin: 26px auto; background: #fff; border-radius: 10px; padding: 24px 28px;
        box-shadow: 0 6px 22px rgba(0,0,0,.08); }
h1 { font-size: 20px; color: #23527c; margin: 0 0 4px; }
.muted { color: #888; font-size: 13px; }
table { width: 100%; border-collapse: collapse; font-size: 14px; margin-top: 6px; }
th, td { border: 1px solid #e3e8ef; padding: 8px 10px; text-align: left; }
th { background: #eef4ff; color: #23527c; font-weight: 600; }
.label { background: #f7f9fc; color: #555; width: 110px; }
.msg { background: #e8f7ee; color: #1a9c53; border: 1px solid #bfe6cf; padding: 8px 12px; border-radius: 5px; font-size: 14px; margin: 0 0 12px; }
.err { background: #fdecec; color: #c0392b; border: 1px solid #f5c6c6; padding: 8px 12px; border-radius: 5px; font-size: 14px; margin: 0 0 12px; }
input[type=text] { padding: 7px 10px; border: 1px solid #ccd6e0; border-radius: 5px; width: 200px; font-size: 14px; }
button { padding: 8px 18px; border: 0; border-radius: 5px; background: #2d7ff9; color: #fff; font-size: 14px; cursor: pointer; }
button[disabled] { background: #b9c6d6; cursor: not-allowed; }
.bar { height: 14px; background: #eef1f5; border-radius: 7px; overflow: hidden; margin: 8px 0 4px; }
.bar > i { display: block; height: 100%; background: #2d7ff9; }
a.link { color: #2d7ff9; text-decoration: none; font-size: 14px; }
.section { margin-top: 20px; }
</style>
</head>
<body>
<div class="wrap">
	<div style="display:flex;justify-content:space-between;align-items:flex-end">
		<div>
			<h1>${activity.title}</h1>
			<div class="muted">${activity.clubName} · ${activity.place}</div>
		</div>
		<a class="link" href="${pageContext.request.contextPath}/activity/list">返回活动列表</a>
	</div>

	<c:if test="${param.msg == 'ok'}">
		<div class="msg" style="margin-top:14px">报名成功！你的报名记录已写入 MySQL，下方名单与名额已实时更新。</div>
	</c:if>
	<c:if test="${not empty errorMsg}">
		<div class="err" style="margin-top:14px">${errorMsg}</div>
	</c:if>

	<table style="margin-top:14px">
		<tr><td class="label">活动编号</td><td>${activity.id}</td><td class="label">状态</td>
			<td>
				<c:choose>
					<c:when test="${activity.status == 0}">报名中</c:when>
					<c:when test="${activity.status == 1}">已结束</c:when>
					<c:otherwise>已取消</c:otherwise>
				</c:choose>
			</td></tr>
		<tr><td class="label">开始时间</td><td><fmt:formatDate value="${activity.startTime}" pattern="yyyy-MM-dd HH:mm"/></td>
			<td class="label">结束时间</td><td><fmt:formatDate value="${activity.endTime}" pattern="yyyy-MM-dd HH:mm"/></td></tr>
		<tr><td class="label">人数上限</td><td>${activity.capacity}</td><td class="label">已报名 / 剩余</td>
			<td>${signedCount} / ${remain}</td></tr>
	</table>

	<div class="bar"><i style="width:${activity.capacity gt 0 ? signedCount * 100 / activity.capacity : 0}%"></i></div>
	<div class="muted">报名进度：${signedCount} / ${activity.capacity}（活动开始时间即为报名截止时间）</div>

	<div class="section">
		<h1 style="font-size:16px">我要报名</h1>
		<form action="${pageContext.request.contextPath}/signup/submit" method="post">
			<input type="hidden" name="activityId" value="${activity.id}">
			<input type="text" name="studentNo" value="${studentNo}" placeholder="学号（8~12 位数字）" maxlength="12">
			<input type="text" name="studentName" value="${studentName}" placeholder="姓名" maxlength="20">
			<button type="submit" ${remain le 0 or activity.status ne 0 ? 'disabled' : ''}>提交报名</button>
		</form>
		<div class="muted" style="margin-top:8px">
			校验规则：仅“报名中”且未到开始时间可报名；同一学号不可重复报名；名额满后自动拒绝（如按钮置灰请查看上方名额）。
		</div>
	</div>

	<div class="section">
		<h1 style="font-size:16px">报名名单（按报名时间倒序，最多显示 20 条）</h1>
		<table>
			<tr><th style="width:60px">序号</th><th style="width:140px">学号</th><th>姓名</th><th style="width:170px">报名时间</th><th style="width:80px">状态</th></tr>
			<c:forEach var="s" items="${signups}" varStatus="st">
				<tr><td>${st.index + 1}</td><td>${s.studentNo}</td><td>${s.studentName}</td>
					<td><fmt:formatDate value="${s.signupTime}" pattern="yyyy-MM-dd HH:mm:ss"/></td>
					<td>${s.statusText}</td></tr>
			</c:forEach>
			<c:if test="${empty signups}">
				<tr><td colspan="5" style="text-align:center;color:#999;padding:18px">暂无报名记录，欢迎成为第一个报名者</td></tr>
			</c:if>
		</table>
	</div>
</div>
</body>
</html>
