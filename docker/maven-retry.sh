#!/bin/sh
set -eu

LOG=$(mktemp)
trap 'rm -f "$LOG"' EXIT

if mvn -B -ntp \
    -Dmaven.repo.local=/opt/maven-repository \
    "$@" > "$LOG" 2>&1; then
    cat "$LOG"
    exit 0
fi

cat "$LOG"

if ! grep -Eq 'status code: 429|Too Many Requests' "$LOG"; then
    exit 1
fi

echo "Maven Central rate limit detected. Waiting 120 seconds before one retry."
sleep 120

mvn -B -ntp -U \
    -Dmaven.repo.local=/opt/maven-repository \
    "$@"
