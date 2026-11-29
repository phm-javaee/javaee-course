# =====================================================================
# ClubSignMVP —— Tomcat 9 + JDK 8 单阶段镜像（JavaEE8 基线，勿改成 tomcat:10）
# 构建：docker build -t clubsign-mvp:lab7 .
# 说明：镜像内编译，不把带口令的 db.properties 打进镜像（只带模板）；
#      数据库地址由 docker-compose.yml 的 CLUBSIGN_DB_URL 注入，镜像本身不含任何口令。
# =====================================================================
FROM tomcat:9.0-jdk8-temurin

ENV CATALINA_OPTS="-Dfile.encoding=UTF-8 -Duser.timezone=Asia/Shanghai" \
    CLUBSIGN_DB_DRIVER="com.mysql.cj.jdbc.Driver"

# 清掉官方镜像自带的示例应用，避免默认首页干扰验证
RUN rm -rf /usr/local/tomcat/webapps/*

# 只拷源码与 Web 资源（db.properties 不入镜像）
COPY src/ /tmp/build/src/
COPY WebContent/ /tmp/build/WebContent/

# 用镜像内自带的 JDK 8 编译，产物直接放进 webapps/ClubSignMVP
RUN set -eux; \
    mkdir -p /tmp/build/classes; \
    find /tmp/build/src -name '*.java' > /tmp/build/sources.txt; \
    javac -encoding UTF-8 -source 1.8 -target 1.8 \
      -cp "/usr/local/tomcat/lib/servlet-api.jar:/usr/local/tomcat/lib/jsp-api.jar:/tmp/build/WebContent/WEB-INF/lib/mysql-connector-j-8.0.33.jar" \
      -d /tmp/build/classes @/tmp/build/sources.txt; \
    mkdir -p /usr/local/tomcat/webapps/ClubSignMVP/WEB-INF/classes; \
    cp -r /tmp/build/WebContent/. /usr/local/tomcat/webapps/ClubSignMVP/; \
    cp -r /tmp/build/classes/. /usr/local/tomcat/webapps/ClubSignMVP/WEB-INF/classes/; \
    cp /tmp/build/src/db.properties.template /usr/local/tomcat/webapps/ClubSignMVP/WEB-INF/classes/db.properties; \
    rm -rf /tmp/build

EXPOSE 8080

# 容器健康检查直接打应用的健康端点（JDK8 的 curl 在 base 镜像中可用）
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
    CMD curl -fsS http://localhost:8080/ClubSignMVP/health || exit 1

CMD ["catalina.sh", "run"]
