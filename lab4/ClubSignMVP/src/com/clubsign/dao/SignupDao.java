package com.clubsign.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.List;

import com.clubsign.entity.Signup;
import com.clubsign.util.DBUtil;

/**
 * 报名 DAO（JDBC 实现，兼容 JavaEE8 / JDK8）。
 * 关键：报名写库在同一个事务内先对活动行加 FOR UPDATE 锁，再校验名额与截止时间，
 * 避免两个学生同时抢最后一个名额时出现“超员”。
 */
public class SignupDao {

    /** 当前有效报名人数 */
    public int countByActivity(int activityId) throws SQLException {
        String sql = "SELECT COUNT(*) FROM signup WHERE activity_id = ? AND status = 0";
        Connection conn = null;
        PreparedStatement ps = null;
        ResultSet rs = null;
        try {
            conn = DBUtil.getConnection();
            ps = conn.prepareStatement(sql);
            ps.setInt(1, activityId);
            rs = ps.executeQuery();
            return rs.next() ? rs.getInt(1) : 0;
        } finally {
            DBUtil.close(rs, ps, conn);
        }
    }

    /** 该学号在该活动是否已有有效报名 */
    public boolean exists(int activityId, String studentNo) throws SQLException {
        String sql = "SELECT id FROM signup WHERE activity_id = ? AND student_no = ? AND status = 0";
        Connection conn = null;
        PreparedStatement ps = null;
        ResultSet rs = null;
        try {
            conn = DBUtil.getConnection();
            ps = conn.prepareStatement(sql);
            ps.setInt(1, activityId);
            ps.setString(2, studentNo);
            rs = ps.executeQuery();
            return rs.next();
        } finally {
            DBUtil.close(rs, ps, conn);
        }
    }

    /**
     * 事务内写入报名记录。返回 0 表示业务规则不满足（活动已结束/已过报名截止/名额已满）。
     */
    public int insertWithRule(Signup s) throws SQLException {
        Connection conn = null;
        PreparedStatement lock = null;
        PreparedStatement cnt = null;
        PreparedStatement ins = null;
        ResultSet rs = null;
        try {
            conn = DBUtil.getConnection();
            conn.setAutoCommit(false);

            // 1) 锁定活动行，读取名额上限、状态与开始时间
            lock = conn.prepareStatement(
                    "SELECT capacity, status, start_time FROM activity WHERE id = ? FOR UPDATE");
            lock.setInt(1, s.getActivityId());
            rs = lock.executeQuery();
            if (!rs.next()) {
                conn.rollback();
                return 0;
            }
            int capacity = rs.getInt("capacity");
            int status = rs.getInt("status");
            Timestamp startTime = rs.getTimestamp("start_time");
            rs.close();
            rs = null;

            // 2) 业务规则：必须处于报名中、且当前时间早于活动开始时间
            if (status != 0) {
                conn.rollback();
                return 0;
            }
            Timestamp now = new Timestamp(System.currentTimeMillis());
            if (startTime != null && !now.before(startTime)) {
                conn.rollback();
                return 0;
            }

            // 3) 业务规则：有效报名数必须小于人数上限
            cnt = conn.prepareStatement("SELECT COUNT(*) FROM signup WHERE activity_id = ? AND status = 0");
            cnt.setInt(1, s.getActivityId());
            rs = cnt.executeQuery();
            int signed = rs.next() ? rs.getInt(1) : 0;
            rs.close();
            rs = null;
            if (signed >= capacity) {
                conn.rollback();
                return 0;
            }

            // 4) 写入报名记录（唯一索引同时兜底重复报名）
            ins = conn.prepareStatement(
                    "INSERT INTO signup (activity_id, student_no, student_name, signup_time, status) VALUES (?, ?, ?, ?, 0)",
                    Statement.RETURN_GENERATED_KEYS);
            ins.setInt(1, s.getActivityId());
            ins.setString(2, s.getStudentNo());
            ins.setString(3, s.getStudentName());
            ins.setTimestamp(4, now);
            int rows = ins.executeUpdate();
            if (rows == 0) {
                conn.rollback();
                return 0;
            }
            conn.commit();
            rs = ins.getGeneratedKeys();
            return rs.next() ? rs.getInt(1) : 1;
        } catch (SQLException e) {
            if (conn != null) {
                try {
                    conn.rollback();
                } catch (SQLException ignore) {
                    ignore.printStackTrace();
                }
            }
            throw e;
        } finally {
            if (conn != null) {
                try {
                    conn.setAutoCommit(true);
                } catch (SQLException ignore) {
                    ignore.printStackTrace();
                }
            }
            DBUtil.close(rs, cnt, null);
            DBUtil.close(null, lock, null);
            DBUtil.close(null, ins, conn);
        }
    }

    /** 某活动的报名名单（按报名时间倒序，最多 limit 条） */
    public List<Signup> findByActivity(int activityId, int limit) throws SQLException {
        String sql = "SELECT id, activity_id, student_no, student_name, signup_time, status FROM signup "
                + "WHERE activity_id = ? ORDER BY signup_time DESC LIMIT ?";
        List<Signup> list = new ArrayList<Signup>();
        Connection conn = null;
        PreparedStatement ps = null;
        ResultSet rs = null;
        try {
            conn = DBUtil.getConnection();
            ps = conn.prepareStatement(sql);
            ps.setInt(1, activityId);
            ps.setInt(2, limit);
            rs = ps.executeQuery();
            while (rs.next()) {
                list.add(mapRow(rs));
            }
        } finally {
            DBUtil.close(rs, ps, conn);
        }
        return list;
    }

    /** 某学号的全部报名（联表带出活动标题） */
    public List<Signup> findByStudent(String studentNo) throws SQLException {
        String sql = "SELECT s.id, s.activity_id, s.student_no, s.student_name, s.signup_time, s.status, a.title "
                + "FROM signup s JOIN activity a ON a.id = s.activity_id "
                + "WHERE s.student_no = ? ORDER BY s.signup_time DESC";
        List<Signup> list = new ArrayList<Signup>();
        Connection conn = null;
        PreparedStatement ps = null;
        ResultSet rs = null;
        try {
            conn = DBUtil.getConnection();
            ps = conn.prepareStatement(sql);
            ps.setString(1, studentNo);
            rs = ps.executeQuery();
            while (rs.next()) {
                Signup s = mapRow(rs);
                s.setActivityTitle(rs.getString("title"));
                list.add(s);
            }
        } finally {
            DBUtil.close(rs, ps, conn);
        }
        return list;
    }

    private Signup mapRow(ResultSet rs) throws SQLException {
        Signup s = new Signup();
        s.setId(rs.getInt("id"));
        s.setActivityId(rs.getInt("activity_id"));
        s.setStudentNo(rs.getString("student_no"));
        s.setStudentName(rs.getString("student_name"));
        s.setSignupTime(rs.getTimestamp("signup_time"));
        s.setStatus(rs.getInt("status"));
        return s;
    }
}
