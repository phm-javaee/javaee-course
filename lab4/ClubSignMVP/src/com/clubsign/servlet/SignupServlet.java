package com.clubsign.servlet;

import java.io.IOException;
import java.sql.SQLException;

import javax.servlet.ServletException;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;

import com.clubsign.entity.Activity;
import com.clubsign.exception.BizException;
import com.clubsign.service.SignupService;

/**
 * 报名提交 Servlet：/signup/submit（POST）
 * 成功 → 重定向回详情页并提示；业务规则不通过 → 回到详情页显示错误原因（不抛 500）。
 */
public class SignupServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final SignupService signupService = new SignupService();

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        int activityId = ActivityDetailServlet.parseId(request.getParameter("activityId"));
        if (activityId <= 0) {
            response.sendRedirect(request.getContextPath() + "/activity/list");
            return;
        }
        String studentNo = request.getParameter("studentNo");
        String studentName = request.getParameter("studentName");
        try {
            signupService.signup(activityId, studentNo, studentName);
            response.sendRedirect(request.getContextPath() + "/activity/detail?id=" + activityId + "&msg=ok");
        } catch (BizException e) {
            forwardWithError(request, response, activityId, e.getMessage(), studentNo, studentName);
        } catch (SQLException e) {
            forwardWithError(request, response, activityId, "报名失败（数据库异常）：" + e.getMessage(), studentNo,
                    studentName);
        }
    }

    private void forwardWithError(HttpServletRequest request, HttpServletResponse response, int activityId,
            String errorMsg, String studentNo, String studentName) throws ServletException, IOException {
        try {
            Activity activity = signupService.detail(activityId);
            request.setAttribute("activity", activity);
            request.setAttribute("signedCount", Integer.valueOf(signupService.signedCount(activityId)));
            request.setAttribute("remain", Integer.valueOf(signupService.remain(activity)));
            request.setAttribute("signups", signupService.signupList(activityId));
            request.setAttribute("errorMsg", errorMsg);
            request.setAttribute("studentNo", studentNo);
            request.setAttribute("studentName", studentName);
            request.getRequestDispatcher("/WEB-INF/views/signup/detail.jsp").forward(request, response);
        } catch (SQLException e) {
            request.setAttribute("errorMsg", errorMsg + "；回显列表失败：" + e.getMessage());
            request.getRequestDispatcher("/WEB-INF/views/error.jsp").forward(request, response);
        }
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.sendRedirect(request.getContextPath() + "/activity/list");
    }
}
