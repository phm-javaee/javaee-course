package com.clubsign.servlet;

import java.io.IOException;
import java.sql.SQLException;
import java.util.List;

import javax.servlet.ServletException;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;

import com.clubsign.entity.Activity;
import com.clubsign.service.ActivityService;

/**
 * 活动列表 Servlet：/activity/list
 * 使用 javax.servlet.* 3.1 API（Tomcat 9），不能改成 Jakarta EE 的 servlet 命名空间。
 */
public class ActivityListServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;
    private static final int PAGE_SIZE = 5;

    private final ActivityService activityService = new ActivityService();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String keyword = request.getParameter("keyword");
        String pageText = request.getParameter("page");
        int page = 1;
        if (pageText != null && pageText.trim().length() > 0) {
            try {
                page = Integer.parseInt(pageText.trim());
            } catch (NumberFormatException e) {
                page = 1;
            }
        }
        if (page < 1) {
            page = 1;
        }

        try {
            int total = activityService.count(keyword);
            int totalPages = total == 0 ? 1 : (total + PAGE_SIZE - 1) / PAGE_SIZE;
            if (page > totalPages) {
                page = totalPages;
            }
            List<Activity> activities = activityService.list(keyword, page, PAGE_SIZE);

            request.setAttribute("activities", activities);
            request.setAttribute("total", Integer.valueOf(total));
            request.setAttribute("page", Integer.valueOf(page));
            request.setAttribute("totalPages", Integer.valueOf(totalPages));
            request.setAttribute("keyword", keyword == null ? "" : keyword);
            request.getRequestDispatcher("/WEB-INF/views/activity/list.jsp").forward(request, response);
        } catch (SQLException e) {
            request.setAttribute("errorMsg", "查询活动列表失败：" + e.getMessage());
            request.getRequestDispatcher("/WEB-INF/views/error.jsp").forward(request, response);
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        doGet(request, response);
    }
}

