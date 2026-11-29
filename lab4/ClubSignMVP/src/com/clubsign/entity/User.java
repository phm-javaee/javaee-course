package com.clubsign.entity;

/**
 * 登录用户实体（实验八新增，JavaEE8 / javax.* 基线）。
 * 只承载展示与鉴权所需字段，口令以 SHA-256 摘要形式存库，实体中不保存明文。
 */
public class User {

    private Integer id;
    /** 登录名 */
    private String username;
    /** 展示名 */
    private String displayName;
    /** 角色：admin（社团管理员）/ student（学生） */
    private String role;
    /** 学生账号绑定的学号，报名时可直接带出 */
    private String studentNo;
    /** 1=启用，0=停用 */
    private Integer status;

    public Integer getId() {
        return id;
    }

    public void setId(Integer id) {
        this.id = id;
    }

    public String getUsername() {
        return username;
    }

    public void setUsername(String username) {
        this.username = username;
    }

    public String getDisplayName() {
        return displayName;
    }

    public void setDisplayName(String displayName) {
        this.displayName = displayName;
    }

    public String getRole() {
        return role;
    }

    public void setRole(String role) {
        this.role = role;
    }

    public String getStudentNo() {
        return studentNo;
    }

    public void setStudentNo(String studentNo) {
        this.studentNo = studentNo;
    }

    public Integer getStatus() {
        return status;
    }

    public void setStatus(Integer status) {
        this.status = status;
    }

    public boolean isAdmin() {
        return "admin".equals(role);
    }
}
