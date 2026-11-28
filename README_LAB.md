# AI5 - Starter Lab đánh giá năng lực GD2

Đây là SOURCE MẪU TÙY CHỌN, không bắt buộc dùng. Học viên được sử dụng source code sẵn có khác nếu đáp ứng yêu cầu. Starter giữ cấu hình an toàn, để học viên bổ sung phần chứng minh, CI/CD và bản báo cáo, không phải một đáp án hoàn chỉnh.

1. Trong thư mục cá nhân của n, giải nén lab. `cp .env.example .env`, sửa `HOST_PORT`, `EXAM_CODE`, `DB_PASSWORD` theo n.
2. Kiểm tra cổng có người sử dụng trước khi chạy: `ss -lntp | grep ':18081 ' || true`.
3. Chạy đúng project được cấp: `docker compose -p ai5gd2n01 up -d --build`.
4. Kiểm tra từ terminal server: `curl -i http://127.0.0.1:18081/api/health` và `/api/db-check`.
5. Ghi một record: `curl -i -X POST http://127.0.0.1:18081/api/notes -H 'Content-Type: application/json' -d '{"note":"GD2-N01"}'` rồi GET `/api/notes`.
6. Test recreate APP (không xóa DB volume): `docker compose -p ai5gd2n01 up -d --no-deps --force-recreate app`; GET `/api/notes` phải còn record.
7. Hoàn thiện CI/CD và đánh giá Cloudflare trên domain riêng của mình theo đề.

**Cảnh báo**: tất cả học viên đang cùng một daemon Docker, có sudo/root. `-p` chỉ giúp tách tên tài nguyên, KHÔNG cô lập root hoặc host port. Cấm `docker system prune`, `down -v`, reboot, sửa firewall, xóa tài nguyên người khác. Không chia sẻ `.env` hoặc password vào AI / ảnh / repo.

**Lưu ý Cloudflare**: port 18081 không phải cổng tiêu chuẩn Cloudflare proxy. Thực hành Cloudflare trên website/domain riêng đã chạy sẵn qua Cloudflare, không cần kết nối vào starter lab.
