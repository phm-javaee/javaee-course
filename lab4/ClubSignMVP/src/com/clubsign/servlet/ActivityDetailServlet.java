package com.clubsign.servlet;

import java.io.IOException;
import java.sql.SQLException;

import javax.servlet.ServletException;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;

import com.clubsign.entity.Activity;
import com.clubsign.service.SignupService;

/**
 * 活动详情 + 报名页 Servlet：/activity/detail?id=1
 * 详情页同时承担“查看数据 → 提交报名 → 看到更新结果”闭环的入口与回显页面。
 */
public class ActivityDetailServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final SignupService signupService = new SignupService();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        int activityId = parseId(request.getParameter("id"));
        if (activityId <= 0) {
            response.sendRedirect(request.getContextPath() + "/activity/list");
            return;
        }
        try {
            Activity activity = signupService.detail(activityId);
            if (activity == null) {
                request.setAttribute("errorMsg", "活动不存在或已被删除");
                request.getRequestDispatcher("/WEB-INF/views/error.jsp").forward(request, response);
                return;
            }
            request.setAttribute("activity", activity);
            request.setAttribute("signedCount", Integer.valueOf(signupService.signedCount(activityId)));
            request.setAttribute("remain", Integer.valueOf(signupService.remain(activity)));
            request.setAttribute("signups", signupService.signupList(activityId));
            request.getRequestDispatcher("/WEB-INF/views/signup/detail.jsp").forward(request, response);
        } catch (SQLException e) {
            request.setAttribute("errorMsg", "查询活动详情失败：" + e.getMessage());
            request.getRequestDispatcher("/WEB-INF/views/error.jsp").forward(request, response);
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        doGet(request, response);
    }

    static int parseId(String text) {
        if (text == null || text.trim().length() == 0) {
            return 0;
        }
        try {
            return Integer.parseInt(text.trim());
        } catch (NumberFormatException e) {
            return 0;
        }
    }
}
