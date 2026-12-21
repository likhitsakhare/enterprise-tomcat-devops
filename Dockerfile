ARG TOMCAT_BASE=tomcat:10.1-jre17-temurin

# Stage 1: Build application
FROM maven:3.9-eclipse-temurin-17 AS build

ARG MYSQL_VERSION

WORKDIR /build

COPY pom.xml .
COPY docker/maven-retry.sh /usr/local/bin/maven-retry.sh

# Resolve dependencies before copying application source
RUN test -n "$MYSQL_VERSION" && \
    sh /usr/local/bin/maven-retry.sh \
    org.apache.maven.plugins:maven-dependency-plugin:3.8.1:go-offline

# Download MySQL Connector/J
RUN sh /usr/local/bin/maven-retry.sh \
    org.apache.maven.plugins:maven-dependency-plugin:3.8.1:copy \
    -Dartifact=com.mysql:mysql-connector-j:${MYSQL_VERSION} \
    -DoutputDirectory=/build/tomcat-lib

RUN if ! command -v curl >/dev/null; then \
      apt-get update && apt-get install -y curl && \
      rm -rf /var/lib/apt/lists/*; \
    fi

# Download and verify JMX exporter
RUN mkdir -p /build/jmx && \
    cd /build/jmx && \
    FILE="jmx_prometheus_javaagent-1.7.0.jar" && \
    URL="https://github.com/prometheus/jmx_exporter/releases/download/1.7.0" && \
    curl -fsSLO "$URL/$FILE" && \
    curl -fsSLO "$URL/$FILE.sha256" && \
    sha256sum -c "$FILE.sha256"

# Compile and test application
COPY src ./src

RUN sh /usr/local/bin/maven-retry.sh clean verify

# Stage 2: Runtime image
FROM ${TOMCAT_BASE}

USER root

RUN if ! command -v curl >/dev/null; then \
      apt-get update && \
      apt-get install -y --no-install-recommends curl && \
      rm -rf /var/lib/apt/lists/*; \
    fi

RUN groupadd --gid 10001 app && \
    useradd --uid 10001 --gid 10001 \
      --no-create-home --shell /usr/sbin/nologin app && \
    rm -rf /usr/local/tomcat/webapps/* && \
    mkdir -p /opt/jmx \
      /usr/local/tomcat/conf/Catalina/localhost \
      /usr/local/tomcat/logs \
      /usr/local/tomcat/temp \
      /usr/local/tomcat/work && \
    chown -R 10001:10001 \
      /usr/local/tomcat/webapps \
      /usr/local/tomcat/conf/Catalina \
      /usr/local/tomcat/logs \
      /usr/local/tomcat/temp \
      /usr/local/tomcat/work

COPY --from=build /build/target/employee.war \
    /usr/local/tomcat/webapps/employee.war

COPY --from=build /build/tomcat-lib/*.jar \
    /usr/local/tomcat/lib/

COPY --from=build /build/jmx/*.jar \
    /opt/jmx/jmx-exporter.jar

COPY docker/jmx-exporter.yml /opt/jmx/jmx-exporter.yml

ENV CATALINA_OPTS="-javaagent:/opt/jmx/jmx-exporter.jar=9404:/opt/jmx/jmx-exporter.yml"

USER 10001:10001

EXPOSE 8080 9404

HEALTHCHECK --interval=30s --timeout=5s \
  --start-period=60s --retries=3 \
  CMD curl -fsS http://127.0.0.1:8080/employee/health/live || exit 1

CMD ["catalina.sh", "run"]
