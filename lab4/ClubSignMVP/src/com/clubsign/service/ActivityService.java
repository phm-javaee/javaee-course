package com.clubsign.service;

import java.sql.SQLException;
import java.sql.Timestamp;
import java.util.List;

import com.clubsign.dao.ActivityDao;
import com.clubsign.entity.Activity;
import com.clubsign.exception.BizException;

/**
 * 活动业务层：负责参数校验与分页计算，Servlet 只做流程控制。
 */
public class ActivityService {

    private final ActivityDao activityDao = new ActivityDao();

    public int count(String keyword) throws SQLException {
        return activityDao.count(keyword);
    }

    public List<Activity> list(String keyword, int page, int pageSize) throws SQLException {
        if (page < 1) {
            page = 1;
        }
        int offset = (page - 1) * pageSize;
        return activityDao.findByPage(keyword, offset, pageSize);
    }

    public Activity add(String title, String clubName, String place, String startTimeText,
            String endTimeText, String capacityText) throws BizException, SQLException {
        if (title == null || title.trim().length() == 0) {
            throw new BizException("活动名称不能为空");
        }
        if (clubName == null || clubName.trim().length() == 0) {
            throw new BizException("主办社团不能为空");
        }
        Timestamp start = parseTime(startTimeText, "开始时间");
        Timestamp end = parseTime(endTimeText, "结束时间");
        if (start.after(end)) {
            throw new BizException("开始时间不能晚于结束时间");
        }
        int capacity;
        try {
            capacity = Integer.parseInt(capacityText == null ? "" : capacityText.trim());
        } catch (NumberFormatException e) {
            throw new BizException("人数上限必须是整数");
        }
        if (capacity <= 0) {
            throw new BizException("人数上限必须大于 0");
        }

        Activity a = new Activity();
        a.setTitle(title.trim());
        a.setClubName(clubName.trim());
        a.setPlace(place == null ? "" : place.trim());
        a.setStartTime(start);
        a.setEndTime(end);
        a.setCapacity(capacity);
        int id = activityDao.insert(a);
        if (id <= 0) {
            throw new BizException("保存失败，请稍后重试");
        }
        a.setId(id);
        return a;
    }

    private Timestamp parseTime(String text, String label) throws BizException {
        if (text == null || text.trim().length() == 0) {
            throw new BizException(label + "不能为空");
        }
        try {
            // datetime-local 提交格式为 2026-11-30T14:30，先规整为 JDBC 可识别的形式
            String normalized = text.trim().replace('T', ' ');
            if (normalized.length() == 16) {
                normalized = normalized + ":00";
            }
            return Timestamp.valueOf(normalized);
        } catch (IllegalArgumentException e) {
            throw new BizException(label + "格式不正确，应为 yyyy-MM-ddTHH:mm");
        }
    }
}
