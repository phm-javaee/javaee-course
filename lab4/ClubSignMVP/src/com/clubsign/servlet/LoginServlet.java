package com.clubsign.servlet;

import java.io.IOException;
import java.sql.SQLException;

import javax.servlet.ServletException;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

import com.clubsign.entity.User;
import com.clubsign.exception.BizException;
import com.clubsign.service.UserService;

/**
 * 登录 Servlet：GET /login 显示登录页，POST /login 校验并建立会话（实验八）。
 */
public class LoginServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final UserService userService = new UserService();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        HttpSession session = request.getSession(false);
        if (session != null && session.getAttribute("currentUser") != null) {
            response.sendRedirect(request.getContextPath() + "/activity/list");
            return;
        }
        request.getRequestDispatcher("/WEB-INF/views/login.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String username = request.getParameter("username");
        String password = request.getParameter("password");
        try {
            User user = userService.login(username, password);
            HttpSession session = request.getSession(true);
            session.setAttribute("currentUser", user);
            response.sendRedirect(request.getContextPath() + "/activity/list");
        } catch (BizException e) {
            forwardWithError(request, response, username, e.getMessage());
        } catch (SQLException e) {
            forwardWithError(request, response, username, "登录失败（数据库异常）：" + e.getMessage());
        }
    }

    private void forwardWithError(HttpServletRequest request, HttpServletResponse response, String username,
            String message) throws ServletException, IOException {
        request.setAttribute("errorMsg", message);
        request.setAttribute("username", username);
        request.getRequestDispatcher("/WEB-INF/views/login.jsp").forward(request, response);
    }
}
