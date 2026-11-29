package com.clubsign.util;

import java.io.IOException;
import java.io.InputStream;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.Properties;

/**
 * JDBC 工具类（JavaEE8 / java.sql 原生 API）
 *
 * 配置读取顺序（实验七加固点）：环境变量 > db.properties > Web 容器启动参数。
 *   1) 环境变量：CLUBSIGN_DB_URL / CLUBSIGN_DB_USERNAME / CLUBSIGN_DB_PASSWORD / CLUBSIGN_DB_DRIVER
 *   2) 类路径资源 db.properties（{@code WEB-INF/classes/db.properties}，来自 src/db.properties 或模板）
 * 说明：环境变量优先可以让同一份 WAR 在不同机器、不同库上直接复用，
 *      也不需要把生产口令写进仓库里的属性文件。
 */
public final class DBUtil {

    public static final String ENV_URL = "CLUBSIGN_DB_URL";
    public static final String ENV_USERNAME = "CLUBSIGN_DB_USERNAME";
    public static final String ENV_PASSWORD = "CLUBSIGN_DB_PASSWORD";
    public static final String ENV_DRIVER = "CLUBSIGN_DB_DRIVER";

    private static final String DEFAULT_DRIVER = "com.mysql.cj.jdbc.Driver";

    private static String url;
    private static String username;
    private static String password;
    private static String driver;
    /** 每个字段的生效来源，仅用于健康检查展示，不含口令 */
    private static String sourceUrl = "none";
    private static String sourceUser = "none";

    static {
        Properties props = new Properties();
        try (InputStream in = DBUtil.class.getClassLoader().getResourceAsStream("db.properties")) {
            if (in != null) {
                props.load(in);
            }
        } catch (IOException e) {
            throw new ExceptionInInitializerError("读取 db.properties 失败：" + e.getMessage());
        }

        driver = pick(ENV_DRIVER, "jdbc.driver", props, DEFAULT_DRIVER);
        String pickedUrl = pick(ENV_URL, "jdbc.url", props, null);
        sourceUrl = sourceOf(ENV_URL, "jdbc.url", props);
        url = pickedUrl;
        username = pick(ENV_USERNAME, "jdbc.username", props, "root");
        sourceUser = sourceOf(ENV_USERNAME, "jdbc.username", props);
        password = pick(ENV_PASSWORD, "jdbc.password", props, "");

        if (url == null || url.trim().isEmpty()) {
            throw new IllegalStateException(
                    "数据库连接未配置：请设置环境变量 " + ENV_URL + "，或在 WEB-INF/classes 下提供 db.properties");
        }
        try {
            Class.forName(driver);
        } catch (ClassNotFoundException e) {
            throw new ExceptionInInitializerError("JDBC 驱动不存在：" + driver + "，请确认 WEB-INF/lib 下有 mysql-connector-j");
        }
    }

    private DBUtil() {
    }

    private static String pick(String envKey, String propKey, Properties props, String fallback) {
        String env = System.getenv(envKey);
        if (env != null && !env.trim().isEmpty()) {
            return env.trim();
        }
        String prop = props.getProperty(propKey);
        if (prop != null && !prop.trim().isEmpty()) {
            return prop.trim();
        }
        return fallback;
    }

    private static String sourceOf(String envKey, String propKey, Properties props) {
        String env = System.getenv(envKey);
        if (env != null && !env.trim().isEmpty()) {
            return "env";
        }
        if (props.getProperty(propKey) != null) {
            return "db.properties";
        }
        return "default";
    }

    public static Connection getConnection() throws SQLException {
        return DriverManager.getConnection(url, username, password);
    }

    /** 健康检查用：连接是否可用，返回耗时（毫秒），失败抛 SQLException */
    public static long ping() throws SQLException {
        long start = System.currentTimeMillis();
        try (Connection conn = getConnection();
             Statement st = conn.createStatement();
             ResultSet rs = st.executeQuery("SELECT 1")) {
            if (!rs.next()) {
                throw new SQLException("SELECT 1 无返回");
            }
        }
        return System.currentTimeMillis() - start;
    }

    /** 健康检查用：脱敏后的配置摘要（口令永远不输出） */
    public static String getSafeSummary() {
        String u = url == null ? "" : url.replaceAll("(?i)(password=)[^&]*", "$1***");
        return "url=" + u + " | user=" + username + " | driver=" + driver
                + " | source(url)=" + sourceUrl + " | source(user)=" + sourceUser;
    }

    public static String getUrl() {
        return url;
    }

    public static String getUsername() {
        return username;
    }

    /** 静默关闭资源，避免每个 DAO 重复写 try/catch 噪声 */
    public static void close(ResultSet rs, Statement st, Connection conn) {
        if (rs != null) {
            try {
                rs.close();
            } catch (SQLException e) {
                e.printStackTrace();
            }
        }
        if (st != null) {
            try {
                st.close();
            } catch (SQLException e) {
                e.printStackTrace();
            }
        }
        if (conn != null) {
            try {
                conn.close();
            } catch (SQLException e) {
                e.printStackTrace();
            }
        }
    }
}
