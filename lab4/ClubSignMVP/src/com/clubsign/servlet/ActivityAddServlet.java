package com.clubsign.servlet;

import java.io.IOException;
import java.sql.SQLException;

import javax.servlet.ServletException;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;

import com.clubsign.entity.Activity;
import com.clubsign.exception.BizException;
import com.clubsign.service.ActivityService;

/**
 * 新增活动 Servlet：GET 打开表单，POST 保存后重定向回列表。
 */
public class ActivityAddServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final ActivityService activityService = new ActivityService();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.getRequestDispatcher("/WEB-INF/views/activity/form.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");

        String title = request.getParameter("title");
        String clubName = request.getParameter("clubName");
        String place = request.getParameter("place");
        String startTime = request.getParameter("startTime");
        String endTime = request.getParameter("endTime");
        String capacity = request.getParameter("capacity");

        try {
            Activity saved = activityService.add(title, clubName, place, startTime, endTime, capacity);
            response.sendRedirect(request.getContextPath() + "/activity/list?msg=add&id=" + saved.getId());
        } catch (BizException e) {
            request.setAttribute("errorMsg", e.getMessage());
            request.setAttribute("title", title);
            request.setAttribute("clubName", clubName);
            request.setAttribute("place", place);
            request.setAttribute("startTime", startTime);
            request.setAttribute("endTime", endTime);
            request.setAttribute("capacity", capacity);
            request.getRequestDispatcher("/WEB-INF/views/activity/form.jsp").forward(request, response);
        } catch (SQLException e) {
            request.setAttribute("errorMsg", "数据库写入失败：" + e.getMessage());
            request.getRequestDispatcher("/WEB-INF/views/error.jsp").forward(request, response);
        }
    }
}
