<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core"%>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt"%>
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>活动列表 - 校园社团活动报名与签到</title>
<style>
body { font-family: "Microsoft YaHei", sans-serif; background: #f5f7fa; margin: 0; }
.wrap { max-width: 1080px; margin: 30px auto; background: #fff; border-radius: 10px; padding: 26px 30px;
        box-shadow: 0 6px 22px rgba(0,0,0,.08); }
h1 { font-size: 20px; color: #23527c; margin: 0 0 6px; }
.top { display: flex; justify-content: space-between; align-items: flex-end; margin-bottom: 16px; }
.muted { color: #888; font-size: 13px; }
table { width: 100%; border-collapse: collapse; font-size: 14px; }
th, td { border: 1px solid #e3e8ef; padding: 9px 10px; text-align: left; }
th { background: #eef4ff; color: #23527c; font-weight: 600; }
tr:nth-child(even) td { background: #fafcff; }
.badge { display:inline-block; padding:2px 8px; border-radius:10px; font-size:12px; }
.on { background:#e8f7ee; color:#1a9c53; }
.off { background:#fdecec; color:#d9534f; }
input[type=text] { padding: 7px 10px; border: 1px solid #ccd6e0; border-radius: 5px; width: 220px; font-size: 14px; }
button { padding: 8px 16px; border: 0; border-radius: 5px; background: #2d7ff9; color: #fff; font-size: 14px; cursor: pointer; }
button.ghost { background: #fff; color: #2d7ff9; border: 1px solid #2d7ff9; }
a.link { color: #2d7ff9; text-decoration: none; font-size: 14px; }
.msg { background: #e8f7ee; color: #1a9c53; border: 1px solid #bfe6cf; padding: 8px 12px; border-radius: 5px;
       font-size: 14px; margin-bottom: 14px; }
.pager { margin-top: 16px; font-size: 14px; color: #555; }
.pager a { color: #2d7ff9; text-decoration: none; margin: 0 6px; }
.empty { text-align: center; color: #999; padding: 24px; }
</style>
</head>
<body>
<div class="wrap">
	<div class="top">
		<div>
			<h1>活动列表</h1>
			<div class="muted">共 ${total} 条记录，当前第 ${page} / ${totalPages} 页</div>
		</div>
		<div>
			<form action="${pageContext.request.contextPath}/activity/list" method="get" style="display:inline">
				<input type="text" name="keyword" value="${keyword}" placeholder="按活动名称 / 社团搜索">
				<button type="submit">查询</button>
			</form>
			<a class="link" href="${pageContext.request.contextPath}/activity/add" style="margin-left:10px">+ 新增活动</a>
			<span class="muted" style="margin-left:14px">
				当前用户：${sessionScope.currentUser.displayName}（${sessionScope.currentUser.role}）
				<a class="link" href="${pageContext.request.contextPath}/logout">退出</a>
			</span>
		</div>
	</div>

	<c:if test="${param.msg == 'add'}">
		<div class="msg">新增活动成功，已写入 MySQL 并刷新列表。</div>
	</c:if>

	<table>
		<tr>
			<th style="width:56px">ID</th>
			<th>活动名称</th>
			<th style="width:130px">主办社团</th>
			<th style="width:130px">活动地点</th>
			<th style="width:150px">开始时间</th>
			<th style="width:150px">结束时间</th>
			<th style="width:80px">人数上限</th>
			<th style="width:88px">状态</th>
			<th style="width:90px">操作</th>
		</tr>
		<c:forEach var="a" items="${activities}">
			<tr>
				<td>${a.id}</td>
				<td>${a.title}</td>
				<td>${a.clubName}</td>
				<td>${a.place}</td>
				<td><fmt:formatDate value="${a.startTime}" pattern="yyyy-MM-dd HH:mm"/></td>
				<td><fmt:formatDate value="${a.endTime}" pattern="yyyy-MM-dd HH:mm"/></td>
				<td>${a.capacity}</td>
				<td>
					<c:choose>
						<c:when test="${a.status == 0}"><span class="badge on">报名中</span></c:when>
						<c:when test="${a.status == 1}"><span class="badge off">已结束</span></c:when>
						<c:otherwise><span class="badge off">已取消</span></c:otherwise>
					</c:choose>
				</td>
				<td><a class="link" href="${pageContext.request.contextPath}/activity/detail?id=${a.id}">详情/报名</a></td>
			</tr>
		</c:forEach>
		<c:if test="${empty activities}">
			<tr><td colspan="9" class="empty">暂无活动数据，请点击“+ 新增活动”录入第一条记录</td></tr>
		</c:if>
	</table>

	<div class="pager">
		第 ${page} 页
		<c:if test="${page > 1}">
			<a href="${pageContext.request.contextPath}/activity/list?page=${page-1}&keyword=${keyword}">上一页</a>
		</c:if>
		<c:if test="${page < totalPages}">
			<a href="${pageContext.request.contextPath}/activity/list?page=${page+1}&keyword=${keyword}">下一页</a>
		</c:if>
		<span class="muted">（每页 5 条）</span>
	</div>
</div>
</body>
</html>
