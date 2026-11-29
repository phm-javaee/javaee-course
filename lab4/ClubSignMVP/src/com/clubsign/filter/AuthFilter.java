package com.clubsign.filter;

import java.io.IOException;

import javax.servlet.Filter;
import javax.servlet.FilterChain;
import javax.servlet.FilterConfig;
import javax.servlet.ServletException;
import javax.servlet.ServletRequest;
import javax.servlet.ServletResponse;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

/**
 * 登录拦截过滤器（实验八）。
 * 白名单：登录页/登录提交、退出、健康检查、静态资源；其余路径必须有会话用户。
 * 未登录访问受保护页面 → 302 到 /login?need=1，不返回 500，也不泄露内部路径。
 */
public class AuthFilter implements Filter {

    private static final String[] WHITE_LIST = { "/login", "/logout", "/health", "/favicon.ico" };

    @Override
    public void init(FilterConfig filterConfig) throws ServletException {
    }

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest req = (HttpServletRequest) request;
        HttpServletResponse resp = (HttpServletResponse) response;
        String path = req.getRequestURI().substring(req.getContextPath().length());
        if (isWhite(path)) {
            chain.doFilter(request, response);
            return;
        }
        HttpSession session = req.getSession(false);
        if (session != null && session.getAttribute("currentUser") != null) {
            chain.doFilter(request, response);
            return;
        }
        resp.sendRedirect(req.getContextPath() + "/login?need=1");
    }

    private boolean isWhite(String path) {
        for (String w : WHITE_LIST) {
            if (path.equals(w)) {
                return true;
            }
        }
        return path.startsWith("/assets/") || path.startsWith("/static/");
    }

    @Override
    public void destroy() {
    }
}
