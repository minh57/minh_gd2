# Kiểm tra Cloudflare Free 
1. Chọn domain riêng đang PROXIED (mây cam) và 1 asset CSS/JS/ảnh công khai có HTTP 200.
2. Kiểm tra đường dẫn static thực, Cache-Control/Content-Type. Thiết lập Cache Rule chỉ đúng nội dung public.
3. Kiểm tra 2-4 lần với `curl -sS -D - -o /dev/null 'https://domain-cua-ban/assets/style.css'` (GET), giữ nguyên URL, tìm `cf-cache-status: HIT`.
4. Không cache /api/me, /admin, dữ liệu có phiên đăng nhập/cookie hoặc nội dung riêng tư.
5. Security Rule thử nghiệm chỉ match đường dẫn `/ai5-gd2-nXX-probe`, không block toàn domain. Test URL khớp và không khớp.
6. Chụp ảnh/cache headers và ghi rõ tại sao MISS/BYPASS/DYNAMIC nếu chưa đạt HIT. Không ép bỏ `no-store` khi không chắc về bảo mật.
7. Không upload token API/key/ảnh account chứa dữ liệu bí mật.
