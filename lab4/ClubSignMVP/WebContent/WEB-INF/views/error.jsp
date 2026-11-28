<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>操作失败</title>
<style>
body { font-family: "Microsoft YaHei", sans-serif; background: #f5f7fa; }
.box { max-width: 640px; margin: 80px auto; background: #fff; padding: 30px 34px; border-radius: 10px;
       box-shadow: 0 6px 22px rgba(0,0,0,.08); }
h2 { color: #d9534f; font-size: 18px; margin-top: 0; }
p { color: #555; font-size: 14px; line-height: 1.8; word-break: break-all; }
a { color: #2d7ff9; text-decoration: none; }
</style>
</head>
<body>
<div class="box">
	<h2>操作失败</h2>
	<p>${errorMsg}</p>
	<p><a href="javascript:history.back()">返回上一页</a>　|　<a href="${pageContext.request.contextPath}/activity/list">回到活动列表</a></p>
</div>
</body>
</html>
