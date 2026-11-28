#!/usr/bin/env bash
# Bài 1A - Kiểm tra trước khi chạy trên server CHUNG. Script chỉ ĐỌC, không sửa/xóa gì.
# Dùng: ./scripts/preflight.sh | tee evidence/A-preflight.txt
set -euo pipefail
cd "$(dirname "$0")/.."

[ -f .env ] || { echo "LỖI: thiếu .env -> cp .env.example .env rồi sửa theo n"; exit 1; }
set -a; . ./.env; set +a
: "${COMPOSE_PROJECT_NAME:?thiếu COMPOSE_PROJECT_NAME trong .env}" "${HOST_PORT:?thiếu HOST_PORT trong .env}"

echo "== Thời điểm / người chạy / thư mục"
date -Is; whoami; pwd

echo "== Cấu hình được cấp"
echo "project=$COMPOSE_PROJECT_NAME  host_port=$HOST_PORT  exam=${EXAM_CODE:-?}"

if grep -q '^DB_PASSWORD=change_to_random' .env; then
  echo "LỖI: DB_PASSWORD vẫn là giá trị mẫu, hãy đổi (vd: openssl rand -hex 16)"; exit 1
fi
echo "OK: DB_PASSWORD đã đổi (không in ra)"

echo "== container_name trong compose (phải KHÔNG có)"
if grep -nE '^[[:space:]]*container_name:' compose.yaml; then echo "LỖI: có container_name"; exit 1; fi
echo "OK: không dùng container_name"

echo "== Kiểm tra cổng $HOST_PORT"
if ss -lnt "( sport = :$HOST_PORT )" | grep -q LISTEN; then
  own=$(docker ps -q --filter "label=com.docker.compose.project=$COMPOSE_PROJECT_NAME" --filter "publish=$HOST_PORT")
  if [ -n "$own" ]; then
    echo "OK: cổng đang do chính project $COMPOSE_PROJECT_NAME dùng"
  else
    echo "LỖI: cổng $HOST_PORT đang bị process/nhóm khác chiếm:"; ss -lntp "( sport = :$HOST_PORT )" || true; exit 1
  fi
else
  echo "OK: cổng $HOST_PORT đang trống"
fi

echo "== Tài nguyên hiện có của RIÊNG project $COMPOSE_PROJECT_NAME"
docker ps -a --filter "label=com.docker.compose.project=$COMPOSE_PROJECT_NAME" --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
docker volume ls --filter "label=com.docker.compose.project=$COMPOSE_PROJECT_NAME"
docker network ls --filter "label=com.docker.compose.project=$COMPOSE_PROJECT_NAME"

echo "== Validate compose"
docker compose config --quiet && echo "OK: compose.yaml hợp lệ"
echo "Số port publish ra host (phải = 1): $(docker compose config | grep -c 'published:')"
