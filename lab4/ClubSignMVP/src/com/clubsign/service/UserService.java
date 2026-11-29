package com.clubsign.service;

import java.io.UnsupportedEncodingException;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.sql.SQLException;

import com.clubsign.dao.UserDao;
import com.clubsign.entity.User;
import com.clubsign.exception.BizException;

/**
 * 登录业务层（实验八）。
 * 业务规则：
 * 1) 登录名与口令都不允许为空；
 * 2) 用户名不存在与口令错误返回同一条提示，避免暴露账号是否存在；
 * 3) status=0 的账号禁止登录（停用判定优先于口令判定，但提示同样不区分细节）；
 * 4) 口令不落明文，库中只存 SHA-256 摘要，比对在服务层完成。
 */
public class UserService {

    private final UserDao userDao = new UserDao();

    public User login(String username, String password) throws BizException, SQLException {
        String name = username == null ? "" : username.trim();
        String pwd = password == null ? "" : password;
        if (name.length() == 0 || pwd.length() == 0) {
            throw new BizException("请输入用户名和密码");
        }
        if (name.length() > 32) {
            throw new BizException("用户名过长");
        }
        User user = userDao.findByUsername(name);
        if (user == null) {
            throw new BizException("用户名或密码不正确");
        }
        if (user.getStatus() == null || user.getStatus().intValue() != 1) {
            throw new BizException("该账号已停用，请联系社团管理员");
        }
        String stored = userDao.findPasswordHash(user.getId().intValue());
        if (stored == null || !stored.equalsIgnoreCase(sha256(pwd))) {
            throw new BizException("用户名或密码不正确");
        }
        return user;
    }

    /** SHA-256 十六进制摘要；JDK 8 自带，无需引入额外依赖 */
    public static String sha256(String raw) {
        try {
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            byte[] digest = md.digest(raw.getBytes("UTF-8"));
            StringBuilder sb = new StringBuilder(64);
            for (byte b : digest) {
                String h = Integer.toHexString(b & 0xFF);
                if (h.length() == 1) {
                    sb.append('0');
                }
                sb.append(h);
            }
            return sb.toString();
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException("JDK 不支持 SHA-256", e);
        } catch (UnsupportedEncodingException e) {
            throw new IllegalStateException("JDK 不支持 UTF-8", e);
        }
    }
}
