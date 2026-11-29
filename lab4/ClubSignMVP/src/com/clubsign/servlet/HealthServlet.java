package com.clubsign.servlet;

import java.io.IOException;
import java.io.PrintWriter;
import java.text.SimpleDateFormat;
import java.util.Date;

import javax.servlet.ServletException;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;

import com.clubsign.util.DBUtil;

/**
 * 健康检查端点 /health（实验七加固点）
 * 用途：部署后一条命令即可判断“容器起来了吗、War 解压了吗、数据库通不通”。
 * 返回：application/json；正常 200，数据库不可用 503。
 * 依赖：仅 javax.servlet 3.1 + JDBC，完全兼容 JavaEE8 / Tomcat 9。
 */
public class HealthServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;
    private static final String APP_VERSION = "1.0-lab7";

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        resp.setCharacterEncoding("UTF-8");
        resp.setContentType("application/json;charset=UTF-8");
        resp.setHeader("Cache-Control", "no-store");

        String dbStatus = "UP";
        long latency = -1L;
        String dbError = "";
        try {
            latency = DBUtil.ping();
        } catch (Exception e) {
            dbStatus = "DOWN";
            dbError = e.getClass().getSimpleName() + ": " + String.valueOf(e.getMessage());
        }

        String json = "{"
                + "\"status\":\"" + ("UP".equals(dbStatus) ? "UP" : "DEGRADED") + "\","
                + "\"app\":\"ClubSignMVP\","
                + "\"version\":\"" + APP_VERSION + "\","
                + "\"contextPath\":\"" + req.getContextPath() + "\","
                + "\"javaVersion\":\"" + System.getProperty("java.version") + "\","
                + "\"javaVendor\":\"" + System.getProperty("java.vendor") + "\","
                + "\"servletContainer\":\"" + escape(getServletContext().getServerInfo()) + "\","
                + "\"db\":{\"status\":\"" + dbStatus + "\","
                + "\"latencyMs\":" + (latency < 0 ? 0 : latency) + ","
                + "\"error\":\"" + escape(dbError) + "\","
                + "\"config\":\"" + escape(DBUtil.getSafeSummary()) + "\"},"
                + "\"time\":\"" + new SimpleDateFormat("yyyy-MM-dd HH:mm:ss").format(new Date()) + "\""
                + "}";

        resp.setStatus("UP".equals(dbStatus) ? HttpServletResponse.SC_OK
                : HttpServletResponse.SC_SERVICE_UNAVAILABLE);
        PrintWriter out = resp.getWriter();
        out.write(json);
        out.flush();
    }

    private static String escape(String s) {
        if (s == null) {
            return "";
        }
        return s.replace("\\", "\\\\").replace("\"", "\\\"").replace("\r", " ").replace("\n", " ");
    }
}
