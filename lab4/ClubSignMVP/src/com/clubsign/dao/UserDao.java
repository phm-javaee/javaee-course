package com.clubsign.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

import com.clubsign.entity.User;
import com.clubsign.util.DBUtil;

/**
 * 用户数据访问（实验八）。
 * 全部使用 PreparedStatement，登录名以参数绑定，不存在拼接 SQL 的注入面。
 */
public class UserDao {

    /** 按登录名精确查询；不存在返回 null */
    public User findByUsername(String username) throws SQLException {
        String sql = "SELECT id, username, display_name, role, student_no, status FROM club_user WHERE username = ?";
        Connection conn = null;
        PreparedStatement ps = null;
        ResultSet rs = null;
        try {
            conn = DBUtil.getConnection();
            ps = conn.prepareStatement(sql);
            ps.setString(1, username);
            rs = ps.executeQuery();
            if (rs.next()) {
                User u = new User();
                u.setId(Integer.valueOf(rs.getInt("id")));
                u.setUsername(rs.getString("username"));
                u.setDisplayName(rs.getString("display_name"));
                u.setRole(rs.getString("role"));
                u.setStudentNo(rs.getString("student_no"));
                u.setStatus(Integer.valueOf(rs.getInt("status")));
                return u;
            }
            return null;
        } finally {
            DBUtil.close(rs, ps, conn);
        }
    }

    /** 取口令摘要用于比对：单独查询，避免摘要进入实体与视图 */
    public String findPasswordHash(int userId) throws SQLException {
        String sql = "SELECT password_hash FROM club_user WHERE id = ?";
        Connection conn = null;
        PreparedStatement ps = null;
        ResultSet rs = null;
        try {
            conn = DBUtil.getConnection();
            ps = conn.prepareStatement(sql);
            ps.setInt(1, userId);
            rs = ps.executeQuery();
            return rs.next() ? rs.getString("password_hash") : null;
        } finally {
            DBUtil.close(rs, ps, conn);
        }
    }
}
