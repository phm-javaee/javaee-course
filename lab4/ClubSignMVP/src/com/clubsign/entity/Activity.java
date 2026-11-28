package com.clubsign.entity;

import java.sql.Timestamp;

/**
 * 业务实体：社团活动
 * 时间字段统一使用 java.sql.Timestamp，避免 java.time 与 JDBC 驱动版本之间的兼容问题。
 */
public class Activity {

    private Integer id;
    private String title;
    private String clubName;
    private String place;
    private Timestamp startTime;
    private Timestamp endTime;
    private Integer capacity;
    private Integer status;
    private Timestamp createTime;

    public Integer getId() {
        return id;
    }

    public void setId(Integer id) {
        this.id = id;
    }

    public String getTitle() {
        return title;
    }

    public void setTitle(String title) {
        this.title = title;
    }

    public String getClubName() {
        return clubName;
    }

    public void setClubName(String clubName) {
        this.clubName = clubName;
    }

    public String getPlace() {
        return place;
    }

    public void setPlace(String place) {
        this.place = place;
    }

    public Timestamp getStartTime() {
        return startTime;
    }

    public void setStartTime(Timestamp startTime) {
        this.startTime = startTime;
    }

    public Timestamp getEndTime() {
        return endTime;
    }

    public void setEndTime(Timestamp endTime) {
        this.endTime = endTime;
    }

    public Integer getCapacity() {
        return capacity;
    }

    public void setCapacity(Integer capacity) {
        this.capacity = capacity;
    }

    public Integer getStatus() {
        return status;
    }

    public void setStatus(Integer status) {
        this.status = status;
    }

    public Timestamp getCreateTime() {
        return createTime;
    }

    public void setCreateTime(Timestamp createTime) {
        this.createTime = createTime;
    }

    /** 状态码转中文，供 JSP 直接调用 */
    public String getStatusText() {
        if (status == null) {
            return "未知";
        }
        if (status == 0) {
            return "报名中";
        }
        if (status == 1) {
            return "已结束";
        }
        return "已取消";
    }
}
