# Cập nhật server đang có dữ liệu

Bản phát hành: `phattan5262/khaosat-web:2026.11.27.1`. Script ghim cả digest của image để các lần chạy dùng cùng một bản.

Chạy từ thư mục cha của thư mục `khaosat` hiện hữu (ví dụ `/home/ubuntu` nếu cài tại `/home/ubuntu/khaosat`). Không tạo thư mục `khaosat/khaosat` vì uploads và cấu hình SAML dùng đường dẫn tương đối.

```bash
mkdir -p khaosat && cd khaosat && \
curl -fsSL -o run.sh "https://raw.githubusercontent.com/phatvippro2608/ho_tro_release/refs/heads/main/run.sh?t=$(date +%s)" && \
curl -fsSL -o compose.yml "https://raw.githubusercontent.com/phatvippro2608/ho_tro_release/refs/heads/main/compose.yml?t=$(date +%s)" && \
curl -fsSL -o schema.sql "https://raw.githubusercontent.com/phatvippro2608/ho_tro_release/refs/heads/main/schema.sql?t=$(date +%s)" && \
chmod +x run.sh && ./run.sh --cleanup
```

## Tự động thực hiện

1. Giữ Compose project của PostgreSQL hiện tại để dùng đúng volume cũ. Khôi phục cấu hình từ container đang có; `.env.runtime` giữ các secret giữa các lần cập nhật; `.env` cấu hình thủ công được ưu tiên.
2. Tải image trước khi dừng ứng dụng. Dừng Web, Hub và Cube trong lúc sao lưu/nâng cấp; trang khảo sát tạm gián đoạn.
3. Sao lưu database bằng `pg_dump -Fc`, kiểm tra danh mục backup. Lưu số lượng và SHA-256 toàn bộ nội dung Workspace, Survey, Response.
4. Trong một transaction, thêm hai cột phân quyền vào Membership và bảng SurveyWorkspaceOrigin bằng SQL từ chính image phát hành. Chạy lại được. Không nhập `schema.sql`, không chạy seed/reset hoặc `db push --accept-data-loss` trong luồng cập nhật này. Không chỉnh lịch sử `_prisma_migrations`.
5. Đối chiếu dữ liệu Workspace, Survey, Response, khởi động dịch vụ rồi kiểm tra Web trả HTTP 200 cho logo. Nếu lỗi sẽ dừng và giữ lại file cài đặt/backup để kiểm tra; không tự phục hồi đè database.

Đây là luồng nâng cấp database đã tồn tại, không phải cài database rỗng. Máy cần Docker Compose v2 có `--wait`, Bash, flock, sha256sum và đủ dung lượng lưu một bản dump database. Nếu có tiến trình ghi database ngoài stack này, dừng chúng trước khi chạy.

## Sau cập nhật

- Truy cập URL đang dùng; cổng container vẫn là `8885`, base path `/khao-sat`.
- Đăng nhập `nguyentanphat319@gmail.com` để cấp lại quyền quản trị. Giảng viên/Cán bộ và Sinh viên là loại người tham gia khảo sát, không tự có quyền quản trị. Quyền cũ mặc định chưa được cấp theo cơ chế mới.
- Mở khảo sát, URL và báo cáo cũ để kiểm tra trên dữ liệu server thực tế.
- Backup và kết quả đối chiếu ở `khaosat/backups/2026.11.27.1-<thời gian>-<mã>/`. Giữ các file này và `.env.runtime` riêng tư. `--cleanup` chỉ xóa `run.sh` và `compose.yml` sau khi thành công; giữ backup, uploads, SAML và `.env.runtime`.
- Không chép database local lên server. Không xóa thư mục cài đặt hoặc volume PostgreSQL. File upload vẫn ở vị trí cũ; backup database không bao gồm các file upload.

Nếu lỗi, xem thông báo cuối và log container; không chạy reset/import schema để sửa. Bản dump đã được kiểm thử phục hồi trong bộ kiểm thử PostgreSQL tách biệt của source, nhưng vẫn cần xác minh dữ liệu thực tế sau cập nhật. Nếu cần quay về image trước, giữ nguyên các cột/bảng vừa thêm; chỉ phục hồi database sau khi xác định sự cố dữ liệu và kiểm thử bản dump trên database riêng. Không tự phục hồi đè dữ liệu mới phát sinh.

Để kiểm tra Compose sau khi tải lại `compose.yml`:

```bash
ENV_FILE=.env.runtime docker compose --env-file .env.runtime -f compose.yml ps
```

Script không áp dụng toàn bộ lịch sử migration. Nếu đổi sang migration runner tự động trong tương lai, cần đối chiếu lịch sử server trước.
