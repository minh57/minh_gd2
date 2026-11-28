#!/usr/bin/env bash
# Bài 1B + 1C - Kiểm chứng stack đang chạy: health, db-check, DB không public,
# ghi/đọc dữ liệu, recreate app KHÔNG xóa volume, dữ liệu vẫn còn.
# Dùng được trên server và trong CI. Script KHÔNG bao giờ chạy "down -v".
# Dùng: ./scripts/smoke-test.sh | tee evidence/BC-smoke.txt
set -euo pipefail
cd "$(dirname "$0")/.."
if [ -f .env ]; then set -a; . ./.env; set +a; fi
: "${COMPOSE_PROJECT_NAME:?}" "${HOST_PORT:?}"

BASE="${BASE_URL:-http://127.0.0.1:$HOST_PORT}"
MARK="${EXAM_CODE:-GD2}-$(date +%Y%m%d%H%M%S)"
BODY=$(mktemp); trap 'rm -f "$BODY"' EXIT

expect() { # $1=tên  $2=HTTP code mong đợi  $3..=tham số curl
  local name=$1 want=$2; shift 2
  local code; code=$(curl -sS -o "$BODY" -w '%{http_code}' "$@")
  echo "[$code] $name -> $(head -c 300 "$BODY")"
  [ "$code" = "$want" ] || { echo "FAIL: $name (mong đợi $want)"; exit 1; }
}
wait_ready() {
  for _ in $(seq 1 45); do curl -fsS "$BASE/api/db-check" >/dev/null 2>&1 && return 0; sleep 2; done
  echo "FAIL: stack không sẵn sàng sau 90s"; docker compose ps; exit 1
}

echo "== Trạng thái container"; docker compose ps
wait_ready

echo "== B. Endpoint qua Nginx reverse proxy"
expect "GET /api/health"   200 "$BASE/api/health"
expect "GET /api/db-check" 200 "$BASE/api/db-check"

echo "== B. Chỉ proxy publish port; app và DB không public"
for svc_port in "app 3000" "db 5432"; do
  # shellcheck disable=SC2086
  if docker compose port $svc_port >/dev/null 2>&1; then echo "FAIL: ${svc_port% *} đang publish port"; exit 1; fi
  echo "OK: ${svc_port% *} không publish port ra host"
done

echo "== C. Named volume của DB"
docker volume inspect "${COMPOSE_PROJECT_NAME}_dbdata" --format 'volume={{.Name}} driver={{.Driver}} created={{.CreatedAt}}'

echo "== C. Ghi 1 record: $MARK"
expect "POST /api/notes" 201 -X POST "$BASE/api/notes" -H 'Content-Type: application/json' -d "{\"note\":\"$MARK\"}"
expect "GET /api/notes (trước recreate)" 200 "$BASE/api/notes"
grep -q "$MARK" "$BODY" || { echo "FAIL: không đọc lại được record"; exit 1; }

echo "== C. Recreate app (không xóa volume)"
before=$(docker compose ps -q app)
docker compose up -d --no-deps --force-recreate --no-build app
after=$(docker compose ps -q app)
echo "app container: ${before:0:12} -> ${after:0:12}"
[ "$before" != "$after" ] || { echo "FAIL: app không được recreate"; exit 1; }
wait_ready

expect "GET /api/notes (sau recreate)" 200 "$BASE/api/notes"
grep -q "$MARK" "$BODY" || { echo "FAIL: mất dữ liệu sau recreate"; exit 1; }
echo "PASS: dữ liệu '$MARK' vẫn còn sau khi recreate app"
