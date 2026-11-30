#!/bin/sh

URL="${1:-http://localhost:8080}"
FAILED=0

echo "=== Smoke test sur $URL ==="

i=1
until curl -s -o /dev/null "$URL/"; do
    if [ "$i" -ge 15 ]; then
        echo "[FAIL] L'application ne répond pas"
        echo "SMOKE TEST: FAILED"
        exit 1
    fi
    echo "Attente du démarrage... ($i/15)"
    i=$((i + 1))
    sleep 2
done
echo "[OK] Le conteneur répond"

code=$(curl -s -o /tmp/index.html -w "%{http_code}" "$URL/")
if [ "$code" = "200" ]; then
    echo "[OK] GET / -> HTTP $code"
else
    echo "[FAIL] GET / -> HTTP $code"
    FAILED=1
fi

if grep -q "<title>Task Manager</title>" /tmp/index.html; then
    echo "[OK] La page principale est accessible"
else
    echo "[FAIL] La page principale ne contient pas le titre Task Manager"
    FAILED=1
fi

for file in $(grep -oE '(src|href)="[^"]+"' /tmp/index.html | sed -E 's/.*="([^"]+)"/\1/'); do
    code=$(curl -s -o /dev/null -w "%{http_code}" "$URL/$file")
    if [ "$code" = "200" ]; then
        echo "[OK] GET /$file -> HTTP $code"
    else
        echo "[FAIL] GET /$file -> HTTP $code"
        FAILED=1
    fi
done

if [ "$FAILED" -eq 0 ]; then
    echo "SMOKE TEST: PASSED"
    exit 0
else
    echo "SMOKE TEST: FAILED"
    exit 1
fi
