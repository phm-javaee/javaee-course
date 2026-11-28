package com.clubsign.entity;

import java.sql.Timestamp;

/**
 * 业务实体：活动报名记录
 * 一条记录 = 某学号报名某活动；status 0 表示有效报名，1 表示已取消。
 */
public class Signup {

    private Integer id;
    private Integer activityId;
    private String studentNo;
    private String studentName;
    private Timestamp signupTime;
    private Integer status;
    /** 关联活动的标题，仅用于页面展示（来自联表查询，不落库） */
    private String activityTitle;

    public Integer getId() {
        return id;
    }

    public void setId(Integer id) {
        this.id = id;
    }

    public Integer getActivityId() {
        return activityId;
    }

    public void setActivityId(Integer activityId) {
        this.activityId = activityId;
    }

    public String getStudentNo() {
        return studentNo;
    }

    public void setStudentNo(String studentNo) {
        this.studentNo = studentNo;
    }

    public String getStudentName() {
        return studentName;
    }

    public void setStudentName(String studentName) {
        this.studentName = studentName;
    }

    public Timestamp getSignupTime() {
        return signupTime;
    }

    public void setSignupTime(Timestamp signupTime) {
        this.signupTime = signupTime;
    }

    public Integer getStatus() {
        return status;
    }

    public void setStatus(Integer status) {
        this.status = status;
    }

    public String getActivityTitle() {
        return activityTitle;
    }

    public void setActivityTitle(String activityTitle) {
        this.activityTitle = activityTitle;
    }

    public String getStatusText() {
        if (status == null) {
            return "未知";
        }
        return status.intValue() == 0 ? "已报名" : "已取消";
    }
}
