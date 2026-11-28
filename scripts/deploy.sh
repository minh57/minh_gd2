#!/usr/bin/env bash
# Bài 1D - Deploy 1 bản image của app, verify, tự rollback về bản trước nếu fail.
# Dùng: ./scripts/deploy.sh <image_ref> [expected_version]
#   vd: ./scripts/deploy.sh ghcr.io/minh57/se_gd2-app:<sha> <sha>
# Lịch sử deploy ghi vào .release/history.log (lưu vết cho người tiếp quản).
set -euo pipefail
cd "$(dirname "$0")/.."

NEW_IMAGE="${1:?usage: deploy.sh <image_ref> [expected_version]}"
EXPECTED_VERSION="${2:-}"
[ -f .env ] || { echo "LỖI: thiếu .env"; exit 1; }
set -a; . ./.env; set +a
: "${COMPOSE_PROJECT_NAME:?}" "${HOST_PORT:?}"

mkdir -p .release
# Khóa: không cho 2 lần deploy chạy đồng thời trên cùng thư mục
exec 9>.release/deploy.lock
flock -n 9 || { echo "Đang có deploy khác chạy, dừng."; exit 1; }

log() { echo "$(date -Is) | $(whoami) | $*" | tee -a .release/history.log; }

verify() { # $1 = version mong đợi (rỗng = không so version)
  local want=$1 h
  for _ in $(seq 1 30); do
    if h=$(curl -fsS "http://127.0.0.1:$HOST_PORT/api/health" 2>/dev/null) \
       && curl -fsS "http://127.0.0.1:$HOST_PORT/api/db-check" >/dev/null 2>&1; then
      if [ -z "$want" ] || grep -q "\"version\":\"$want\"" <<<"$h"; then echo "verify OK: $h"; return 0; fi
    fi
    sleep 2
  done
  return 1
}

cid=$(docker compose ps -q app 2>/dev/null || true)
PREV_IMAGE=""
[ -n "$cid" ] && PREV_IMAGE=$(docker inspect --format '{{.Config.Image}}' "$cid")
log "START  new=$NEW_IMAGE prev=${PREV_IMAGE:-none}"

docker image inspect "$NEW_IMAGE" >/dev/null 2>&1 || docker pull "$NEW_IMAGE"

# Biến môi trường shell ưu tiên hơn .env -> app chạy đúng image mới; db không đổi nên không bị recreate
# Image hỏng làm "up" báo lỗi (dependency unhealthy) -> không thoát ngay, để verify/rollback xử lý
APP_IMAGE="$NEW_IMAGE" docker compose up -d --no-build || log "compose up báo lỗi -> chuyển sang verify"

if verify "$EXPECTED_VERSION"; then
  sed -i "s|^APP_IMAGE=.*|APP_IMAGE=$NEW_IMAGE|" .env   # để lần "compose up" sau vẫn giữ bản này
  echo "$NEW_IMAGE" > .release/current
  log "SUCCESS image=$NEW_IMAGE"
  exit 0
fi

log "VERIFY FAILED image=$NEW_IMAGE"
docker compose logs --no-color --tail=50 app || true

if [ -z "$PREV_IMAGE" ]; then log "NO PREVIOUS IMAGE -> không rollback được"; exit 1; fi

log "ROLLBACK -> $PREV_IMAGE"
APP_IMAGE="$PREV_IMAGE" docker compose up -d --no-build --no-deps app
if verify ""; then log "ROLLBACK OK image=$PREV_IMAGE"; else log "ROLLBACK FAILED - cần xử lý tay"; fi
exit 1
