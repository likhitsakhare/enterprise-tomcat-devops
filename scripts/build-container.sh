#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

IMAGE="${1:-employee:local}"

MYSQL_VERSION=$(sed -nE \
  's/^MYSQL_VERSION="([^"]+)".*$/\1/p' \
  scripts/bootstrap.sh)

TOMCAT_BASE=$(cat docker/tomcat-base.txt)

if [[ -z "$MYSQL_VERSION" || -z "$TOMCAT_BASE" ]]; then
    echo "Required build versions are missing"
    exit 1
fi

echo "MySQL Connector/J: $MYSQL_VERSION"
echo "Tomcat base: $TOMCAT_BASE"

docker build \
  --build-arg MYSQL_VERSION="$MYSQL_VERSION" \
  --build-arg TOMCAT_BASE="$TOMCAT_BASE" \
  -t "$IMAGE" .
