package com.clubsign.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.List;

import com.clubsign.entity.Activity;
import com.clubsign.util.DBUtil;

/**
 * 活动 DAO（JDBC 实现，兼容 JavaEE8 / JDK8）
 */
public class ActivityDao {

    /** 分页查询活动列表，keyword 为空时等价于全量 */
    public List<Activity> findByPage(String keyword, int offset, int pageSize) throws SQLException {
        List<Activity> list = new ArrayList<Activity>();
        String sql = "SELECT id, title, club_name, place, start_time, end_time, capacity, status, create_time "
                + "FROM activity WHERE 1=1";
        if (keyword != null && keyword.trim().length() > 0) {
            sql += " AND (title LIKE ? OR club_name LIKE ?)";
        }
        sql += " ORDER BY id DESC LIMIT ?, ?";

        Connection conn = null;
        PreparedStatement ps = null;
        ResultSet rs = null;
        try {
            conn = DBUtil.getConnection();
            ps = conn.prepareStatement(sql);
            int idx = 1;
            if (keyword != null && keyword.trim().length() > 0) {
                String like = "%" + keyword.trim() + "%";
                ps.setString(idx++, like);
                ps.setString(idx++, like);
            }
            ps.setInt(idx++, offset);
            ps.setInt(idx++, pageSize);
            rs = ps.executeQuery();
            while (rs.next()) {
                list.add(mapRow(rs));
            }
        } finally {
            DBUtil.close(rs, ps, conn);
        }
        return list;
    }

    /** 统计总记录数，用于分页 */
    public int count(String keyword) throws SQLException {
        String sql = "SELECT COUNT(*) FROM activity WHERE 1=1";
        if (keyword != null && keyword.trim().length() > 0) {
            sql += " AND (title LIKE ? OR club_name LIKE ?)";
        }
        Connection conn = null;
        PreparedStatement ps = null;
        ResultSet rs = null;
        try {
            conn = DBUtil.getConnection();
            ps = conn.prepareStatement(sql);
            if (keyword != null && keyword.trim().length() > 0) {
                String like = "%" + keyword.trim() + "%";
                ps.setString(1, like);
                ps.setString(2, like);
            }
            rs = ps.executeQuery();
            if (rs.next()) {
                return rs.getInt(1);
            }
            return 0;
        } finally {
            DBUtil.close(rs, ps, conn);
        }
    }

    /** 按主键查询单个活动，不存在返回 null */
    public Activity findById(int id) throws SQLException {
        String sql = "SELECT id, title, club_name, place, start_time, end_time, capacity, status, create_time "
                + "FROM activity WHERE id = ?";
        Connection conn = null;
        PreparedStatement ps = null;
        ResultSet rs = null;
        try {
            conn = DBUtil.getConnection();
            ps = conn.prepareStatement(sql);
            ps.setInt(1, id);
            rs = ps.executeQuery();
            return rs.next() ? mapRow(rs) : null;
        } finally {
            DBUtil.close(rs, ps, conn);
        }
    }

    /** 新增活动，返回自增主键 */
    public int insert(Activity a) throws SQLException {
        String sql = "INSERT INTO activity (title, club_name, place, start_time, end_time, capacity, status) "
                + "VALUES (?, ?, ?, ?, ?, ?, 0)";
        Connection conn = null;
        PreparedStatement ps = null;
        ResultSet rs = null;
        try {
            conn = DBUtil.getConnection();
            ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS);
            ps.setString(1, a.getTitle());
            ps.setString(2, a.getClubName());
            ps.setString(3, a.getPlace());
            ps.setTimestamp(4, a.getStartTime());
            ps.setTimestamp(5, a.getEndTime());
            ps.setInt(6, a.getCapacity() == null ? 0 : a.getCapacity());
            int rows = ps.executeUpdate();
            if (rows == 0) {
                return 0;
            }
            rs = ps.getGeneratedKeys();
            if (rs.next()) {
                return rs.getInt(1);
            }
            return 0;
        } finally {
            DBUtil.close(rs, ps, conn);
        }
    }

    private Activity mapRow(ResultSet rs) throws SQLException {
        Activity a = new Activity();
        a.setId(rs.getInt("id"));
        a.setTitle(rs.getString("title"));
        a.setClubName(rs.getString("club_name"));
        a.setPlace(rs.getString("place"));
        a.setStartTime(rs.getTimestamp("start_time"));
        a.setEndTime(rs.getTimestamp("end_time"));
        a.setCapacity(rs.getInt("capacity"));
        a.setStatus(rs.getInt("status"));
        a.setCreateTime(rs.getTimestamp("create_time"));
        return a;
    }
}
