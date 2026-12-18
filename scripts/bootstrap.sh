
#!/bin/bash
set -euo pipefail
umask 027

exec > >(tee -a /var/log/tomcat-bootstrap.log) 2>&1

# Prevent simultaneous bootstrap executions
exec 9>/var/lock/tomcat-bootstrap.lock
flock -n 9 || exit 1

echo "Starting Tomcat bootstrap: $(date -Is)"

export DEBIAN_FRONTEND=noninteractive

TOMCAT_VERSION="10.1.63"
MYSQL_VERSION="8.4.0"
TOMCAT_HOME="/opt/tomcat"
JAVA_HOME="/usr/lib/jvm/java-17-openjdk-amd64"

TMP_DIR=$(mktemp -d)
trap 'rm -rf -- "$TMP_DIR"' EXIT

# 1. Read configuration from GCP metadata
metadata() {
    curl -fsS --retry 5 --max-time 30 \
        -H "Metadata-Flavor: Google" \
        "http://metadata.google.internal/computeMetadata/v1/$1"
}

ALLOWED_IP=$(metadata instance/attributes/allowed-client-ip)
PROJECT_ID=$(metadata project/project-id)
REGION=$(metadata instance/attributes/app-region)
DB_HOST=$(metadata instance/attributes/db-host)
SECRET_ID=$(metadata instance/attributes/db-secret)
APP_VERSION=$(metadata instance/attributes/app-version)
WAR_REPO=$(metadata instance/attributes/war-repo)

metadata instance/attributes/db-ca > "$TMP_DIR/cloudsql-ca.pem"

# 2. Install dependencies
apt-get -o DPkg::Lock::Timeout=120 update

apt-get -o DPkg::Lock::Timeout=120 install -y \
    openjdk-17-jdk-headless nginx \
    curl unzip ca-certificates gnupg python3

# Install Google Cloud CLI if unavailable
if ! command -v gcloud >/dev/null 2>&1; then
    curl -fsSL \
        https://packages.cloud.google.com/apt/doc/apt-key.gpg \
        | gpg --batch --yes --dearmor \
        -o /usr/share/keyrings/cloud.google.gpg

    echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" \
        > /etc/apt/sources.list.d/google-cloud-sdk.list

    apt-get update
    apt-get install -y google-cloud-cli
fi

# Use the VM service account, not personal credentials
export CLOUDSDK_CONFIG="$TMP_DIR/gcloud"
export CLOUDSDK_CORE_DISABLE_PROMPTS=1

# 3. Create dedicated Tomcat user
getent group tomcat >/dev/null || groupadd --system tomcat

id tomcat >/dev/null 2>&1 || \
    useradd --system --gid tomcat \
    --home-dir "$TOMCAT_HOME" \
    --shell /usr/sbin/nologin tomcat

# 4. Install Apache Tomcat
if [ ! -f "$TOMCAT_HOME/bin/catalina.sh" ]; then

    cd "$TMP_DIR"

    FILE="apache-tomcat-${TOMCAT_VERSION}.tar.gz"
    URL="https://archive.apache.org/dist/tomcat/tomcat-10/v${TOMCAT_VERSION}/bin"

    curl -fSL --retry 5 "$URL/$FILE" -o "$FILE"
    curl -fSL --retry 5 "$URL/$FILE.sha512" -o "$FILE.sha512"

    HASH=$(grep -oE '[0-9a-fA-F]{128}' "$FILE.sha512" | head -n1)
    printf '%s  %s\n' "$HASH" "$FILE" | sha512sum -c -

    mkdir -p "$TOMCAT_HOME"

    tar -xzf "$FILE" \
        --strip-components=1 \
        -C "$TOMCAT_HOME"

    chown -R root:tomcat "$TOMCAT_HOME"
    chmod -R o-rwx "$TOMCAT_HOME"
fi

# Writable runtime directories
for DIR in logs temp work webapps; do
    install -d -o tomcat -g tomcat -m 750 \
        "$TOMCAT_HOME/$DIR"
done

# 5. Download MySQL JDBC driver
JAR="mysql-connector-j-${MYSQL_VERSION}.jar"
JAR_URL="https://repo.maven.apache.org/maven2/com/mysql/mysql-connector-j/${MYSQL_VERSION}/${JAR}"

curl -fSL --retry 5 "$JAR_URL" \
    -o "$TMP_DIR/$JAR"

# 6. Download the versioned application artifact
mkdir -p "$TMP_DIR/artifact"

for FILE in employee.war employee.war.sha256; do
    gcloud artifacts generic download \
        --project="$PROJECT_ID" \
        --location="$REGION" \
        --repository="$WAR_REPO" \
        --package=employee-app \
        --version="$APP_VERSION" \
        --name="$FILE" \
        --destination="$TMP_DIR/artifact"
done

cd "$TMP_DIR/artifact"

sha256sum -c employee.war.sha256
unzip -t employee.war

# 7. Retrieve database password securely
gcloud secrets versions access latest \
    --project="$PROJECT_ID" \
    --secret="$SECRET_ID" \
    --out-file="$TMP_DIR/db-password"

test -s "$TMP_DIR/db-password"
chmod 600 "$TMP_DIR/db-password"

# 8. Create Cloud SQL TLS truststore
keytool -importcert -noprompt \
    -alias cloudsql-ca \
    -file "$TMP_DIR/cloudsql-ca.pem" \
    -keystore "$TMP_DIR/cloudsql-truststore.p12" \
    -storetype PKCS12 \
    -storepass changeit

# Stop existing Tomcat before changing configuration
if systemctl is-active --quiet tomcat; then
    systemctl stop tomcat
fi

install -o root -g tomcat -m 640 \
    "$TMP_DIR/cloudsql-truststore.p12" \
    "$TOMCAT_HOME/conf/cloudsql-truststore.p12"

install -o root -g tomcat -m 640 \
    "$TMP_DIR/$JAR" "$TOMCAT_HOME/lib/$JAR"

# 9. Configure Tomcat listener
python3 - "$TOMCAT_HOME/conf/server.xml" <<'PY'
import sys
import xml.etree.ElementTree as ET

path = sys.argv[1]
tree = ET.parse(path)

tree.getroot().set("port", "-1")

for connector in tree.findall(".//Connector"):
    if connector.get("port") == "8080":
        connector.set("address", "127.0.0.1")

tree.write(path, encoding="utf-8", xml_declaration=True)
PY

# 10. Configure JNDI datasource
install -d -o root -g tomcat -m 750 \
    "$TOMCAT_HOME/conf/Catalina/localhost"

python3 - "$DB_HOST" "$TMP_DIR/db-password" \
    "$TMP_DIR/employee.xml" <<'PY'
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

host, password_file, output = sys.argv[1:]
password = Path(password_file).read_text()

url = (
    f"jdbc:mysql://{host}:3306/employee_db"
    "?sslMode=VERIFY_CA"
    "&trustCertificateKeyStoreUrl=file:/opt/tomcat/conf/cloudsql-truststore.p12"
    "&trustCertificateKeyStoreType=PKCS12"
    "&trustCertificateKeyStorePassword=changeit"
    "&fallbackToSystemTrustStore=false"
    "&connectTimeout=3000"
    "&socketTimeout=5000"
)

context = ET.Element("Context")

ET.SubElement(context, "Resource", {
    "name": "jdbc/EmployeeDB",
    "auth": "Container",
    "type": "javax.sql.DataSource",
    "factory": "org.apache.tomcat.dbcp.dbcp2.BasicDataSourceFactory",
    "driverClassName": "com.mysql.cj.jdbc.Driver",
    "url": url,
    "username": "employee_app",
    "password": password,
    "initialSize": "2",
    "maxTotal": "10",
    "maxIdle": "5",
    "minIdle": "2",
    "maxWaitMillis": "5000",
    "validationQuery": "SELECT 1",
    "validationQueryTimeout": "3",
    "testOnBorrow": "true"
})

ET.indent(context)
ET.ElementTree(context).write(
    output, encoding="utf-8", xml_declaration=True
)
PY

install -o root -g tomcat -m 640 \
    "$TMP_DIR/employee.xml" \
    "$TOMCAT_HOME/conf/Catalina/localhost/employee.xml"

# 11. Remove unnecessary default applications
rm -rf "$TOMCAT_HOME/webapps/ROOT" \
       "$TOMCAT_HOME/webapps/docs" \
       "$TOMCAT_HOME/webapps/examples" \
       "$TOMCAT_HOME/webapps/manager" \
       "$TOMCAT_HOME/webapps/host-manager"

# Deploy the validated WAR
rm -rf "$TOMCAT_HOME/webapps/employee"

install -o root -g tomcat -m 640 \
    "$TMP_DIR/artifact/employee.war" \
    "$TOMCAT_HOME/webapps/employee.war"

# 12. Configure systemd
cat > /etc/systemd/system/tomcat.service <<EOF
[Unit]
Description=Apache Tomcat Application Server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=tomcat
Group=tomcat
Environment="JAVA_HOME=${JAVA_HOME}"
Environment="CATALINA_HOME=${TOMCAT_HOME}"
Environment="CATALINA_BASE=${TOMCAT_HOME}"
Environment="CATALINA_OPTS=-Xms512m -Xmx1024m -XX:+UseG1GC -javaagent:/opt/tomcat/monitoring/jmx-exporter.jar=9404:/opt/tomcat/monitoring/jmx-exporter.yml"

ExecStart=${TOMCAT_HOME}/bin/catalina.sh run

Restart=on-failure
RestartSec=10
SuccessExitStatus=143
TimeoutStopSec=60
UMask=0027
NoNewPrivileges=true
PrivateTmp=true

[Install]
WantedBy=multi-user.target
EOF

# 13. Configure Nginx reverse proxy and access control

printf 'if ($http_x_lab_client_ip != "%s") { return 403; }\n' \
    "$ALLOWED_IP" \
    > /etc/nginx/snippets/tomcat-access.conf

cat > /etc/nginx/sites-available/employee <<'EOF'
server {
    listen 80 default_server;
    server_name _;

    server_tokens off;

    access_log /var/log/nginx/employee_access.log;
    error_log /var/log/nginx/employee_error.log;

    location = / {
        include snippets/tomcat-access.conf;
        return 302 /employee/;
    }

    # Health checks do not require the custom header
    location = /employee/health/live {
        proxy_pass http://127.0.0.1:8080/employee/health/live;
    }

    location = /employee/health/ready {
        proxy_pass http://127.0.0.1:8080/employee/health/ready;
    }

    location /employee/ {
        include snippets/tomcat-access.conf;

        proxy_pass http://127.0.0.1:8080;

        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $http_x_lab_client_ip;
        proxy_set_header X-Forwarded-For $http_x_lab_client_ip;
        proxy_set_header X-Forwarded-Proto $scheme;

        proxy_connect_timeout 5s;
        proxy_read_timeout 30s;
        proxy_send_timeout 30s;
    }

    location / {
        return 404;
    }
}
EOF

rm -f /etc/nginx/sites-enabled/default

ln -sfn /etc/nginx/sites-available/employee \
    /etc/nginx/sites-enabled/employee

nginx -t

# Ensure Tomcat can read configuration securely
chown -R root:tomcat "$TOMCAT_HOME/conf"

find "$TOMCAT_HOME/conf" -type d \
    -exec chmod 750 {} +

find "$TOMCAT_HOME/conf" -type f \
    -exec chmod 640 {} +

# Install and configure Node Exporter
apt-get -o DPkg::Lock::Timeout=120 install -y \
    prometheus-node-exporter

systemctl enable --now prometheus-node-exporter

# Install JMX Exporter
JMX_VERSION="1.7.0"
JMX_JAR="jmx_prometheus_javaagent-${JMX_VERSION}.jar"
JMX_URL="https://github.com/prometheus/jmx_exporter/releases/download/${JMX_VERSION}"

install -d -o root -g tomcat -m 750 \
    "$TOMCAT_HOME/monitoring"

curl -fSL --retry 5 \
    "$JMX_URL/$JMX_JAR" \
    -o "$TMP_DIR/$JMX_JAR"

curl -fSL --retry 5 \
    "$JMX_URL/$JMX_JAR.sha256" \
    -o "$TMP_DIR/$JMX_JAR.sha256"

# Verify download integrity
JMX_HASH=$(grep -oE '[0-9a-fA-F]{64}' \
    "$TMP_DIR/$JMX_JAR.sha256" | head -n1)

printf '%s  %s\n' "$JMX_HASH" "$TMP_DIR/$JMX_JAR" \
    | sha256sum -c -

install -o root -g tomcat -m 640 \
    "$TMP_DIR/$JMX_JAR" \
    "$TOMCAT_HOME/monitoring/jmx-exporter.jar"

# Configure metrics collection
cat > "$TOMCAT_HOME/monitoring/jmx-exporter.yml" <<'EOF'
lowercaseOutputName: true
lowercaseOutputLabelNames: true

includeObjectNames:
  - "java.lang:*"
  - "Catalina:type=ThreadPool,*"
  - "Catalina:type=GlobalRequestProcessor,*"
  - "Catalina:type=Manager,*"

rules:
  - pattern: ".*"
EOF

chown root:tomcat \
    "$TOMCAT_HOME/monitoring/jmx-exporter.yml"

chmod 640 \
    "$TOMCAT_HOME/monitoring/jmx-exporter.yml"

# 14. Start services
systemctl daemon-reload

systemctl enable --now tomcat
systemctl enable --now nginx
systemctl reload nginx

# 15. Verify application health
for attempt in $(seq 1 30); do

    if curl -fsS --max-time 10 \
        http://localhost/employee/health/live \
        >/dev/null && \
        curl -fsS --max-time 10 \
        http://localhost/employee/health/ready \
        >/dev/null; then

        echo "Application version ${APP_VERSION} is healthy"
        echo "Bootstrap completed successfully: $(date -Is)"
        exit 0
    fi

    echo "Waiting for application: attempt $attempt/30"
    sleep 5
done

echo "ERROR: Application health verification failed"
exit 1

