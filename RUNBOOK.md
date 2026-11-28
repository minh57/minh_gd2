# RUNBOOK – Bài 1 GD2 (nhóm n = 01, sửa theo số được cấp)

## Kiến trúc
```
client ──> 127.0.0.1:HOST_PORT ──> proxy (nginx) ──[frontend]──> app (node:3000) ──[backend, internal]──> db (postgres:5432)
                                                                                        └── volume <project>_dbdata
```
- Chỉ **proxy** publish đúng 1 cổng (`HOST_PORT`, bind 127.0.0.1). App và DB không publish.
- App gọi DB bằng service name `db`. Mạng `backend` là internal.
- Không dùng `container_name`; mọi tài nguyên có tiền tố `COMPOSE_PROJECT_NAME`.

## Cài lần đầu
```bash
cd ~/<thu-muc-n>/SE_gd2
cp .env.example .env            # sửa COMPOSE_PROJECT_NAME, HOST_PORT, EXAM_CODE, APP_IMAGE
sed -i "s/^DB_PASSWORD=.*/DB_PASSWORD=$(openssl rand -hex 16)/" .env
chmod 600 .env
./scripts/preflight.sh | tee evidence/A-preflight.txt
docker compose up -d --build
./scripts/smoke-test.sh | tee evidence/BC-smoke.txt
```

## Deploy bản mới
- Tự động: push lên `main` -> GitHub Actions: `test` -> `release` (GHCR `:<sha>`) -> `deploy` (khi `DEPLOY_ENABLED=true`).
- Bằng tay: `./scripts/deploy.sh ghcr.io/minh57/se_gd2-app:<sha> <sha>`
- Lịch sử: `cat .release/history.log`; bản đang chạy: `cat .release/current`

## Rollback
- Tự động: `deploy.sh` verify `/api/health` + `/api/db-check` + version. Fail -> tự quay về image trước.
- Bằng tay: `./scripts/deploy.sh <image_cu>` (lấy tên image từ `.release/history.log`), hoặc Re-run job deploy của run cũ trên GitHub.

## CẤM trên server chung
`docker system prune`, `docker compose down -v`, `docker volume rm` volume không phải của mình, reboot, sửa firewall,
đụng container/volume/network không có tiền tố project của mình. Không commit `.env`, không gửi password/key vào repo, ảnh hay AI.

## Secrets / Variables trên GitHub (Settings -> Secrets and variables -> Actions)
| Loại | Tên | Ý nghĩa |
|---|---|---|
| Secret | `SSH_HOST`, `SSH_USER` | Server lab |
| Secret | `SSH_PRIVATE_KEY` | Key deploy riêng (không dùng key cá nhân) |
| Secret | `SSH_KNOWN_HOSTS` | Output `ssh-keyscan <host>` |
| Variable | `DEPLOY_ENABLED` | `true` mới chạy job deploy |
| Variable | `DEPLOY_DIR` | Thư mục repo trên server |

`DB_PASSWORD` **chỉ nằm trong `.env` trên server**, không đưa lên GitHub. CI tự sinh password dùng 1 lần.
