package com.clubsign.service;

import java.sql.SQLException;
import java.sql.Timestamp;
import java.util.List;

import com.clubsign.dao.ActivityDao;
import com.clubsign.dao.SignupDao;
import com.clubsign.entity.Activity;
import com.clubsign.entity.Signup;
import com.clubsign.exception.BizException;

/**
 * 报名业务层：核心业务规则的唯一出口。
 * 真实业务规则（本实验核心闭环的业务约束）：
 * 1) 只有“报名中”的活动可以报名；
 * 2) 报名必须在活动开始时间之前完成（开始即截止）；
 * 3) 已报名人数不得超过活动人数上限；
 * 4) 同一学号对同一活动只能有一条有效报名；
 * 5) 学号必须是 8~12 位数字，姓名非空且不超过 20 字。
 */
public class SignupService {

    private final SignupDao signupDao = new SignupDao();
    private final ActivityDao activityDao = new ActivityDao();

    public Activity detail(int activityId) throws SQLException {
        return activityDao.findById(activityId);
    }

    public int signedCount(int activityId) throws SQLException {
        return signupDao.countByActivity(activityId);
    }

    public int remain(Activity a) throws SQLException {
        if (a == null || a.getCapacity() == null) {
            return 0;
        }
        int remain = a.getCapacity().intValue() - signedCount(a.getId().intValue());
        return remain < 0 ? 0 : remain;
    }

    public List<Signup> signupList(int activityId) throws SQLException {
        return signupDao.findByActivity(activityId, 20);
    }

    public List<Signup> mySignups(String studentNo) throws SQLException {
        return signupDao.findByStudent(studentNo);
    }

    /** 执行报名：先做逐条可读校验，再由 DAO 在事务内做权威判定 */
    public Signup signup(int activityId, String studentNo, String studentName)
            throws BizException, SQLException {
        String no = studentNo == null ? "" : studentNo.trim();
        String name = studentName == null ? "" : studentName.trim();
        if (!no.matches("\\d{8,12}")) {
            throw new BizException("学号必须是 8~12 位数字");
        }
        if (name.length() == 0) {
            throw new BizException("姓名不能为空");
        }
        if (name.length() > 20) {
            throw new BizException("姓名长度不能超过 20 个字符");
        }

        Activity a = activityDao.findById(activityId);
        if (a == null) {
            throw new BizException("活动不存在或已被删除");
        }
        if (a.getStatus() == null || a.getStatus().intValue() != 0) {
            throw new BizException("该活动已结束，不能再报名");
        }
        Timestamp now = new Timestamp(System.currentTimeMillis());
        if (a.getStartTime() != null && !now.before(a.getStartTime())) {
            throw new BizException("报名已截止：活动已到开始时间");
        }
        if (signupDao.exists(activityId, no)) {
            throw new BizException("该学号已报名此活动，请勿重复提交");
        }
        int signed = signupDao.countByActivity(activityId);
        if (a.getCapacity() != null && signed >= a.getCapacity().intValue()) {
            throw new BizException("名额已满（" + signed + "/" + a.getCapacity() + "），报名失败");
        }

        Signup s = new Signup();
        s.setActivityId(activityId);
        s.setStudentNo(no);
        s.setStudentName(name);
        int id = signupDao.insertWithRule(s);
        if (id <= 0) {
            throw new BizException("报名失败：名额已满或已过报名截止时间");
        }
        return s;
    }
}
