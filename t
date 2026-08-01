#!/bin/bash

# Kiểm tra quyền root, script cần quyền admin để cài đặt và cấu hình mạng
if [ "$EUID" -ne 0 ]; then
  echo "Lỗi: Vui lòng chạy script này bằng quyền root (Ví dụ: sudo bash setup_tailscale.sh)"
  exit 1
fi

echo "=== 1. ĐANG CÀI ĐẶT TAILSCALE ==="
curl -fsSL https://tailscale.com/install.sh | sh

echo "=== 2. KHỞI TẠO TAILSCALE ==="
# Đặt tên máy là 'Isolated-Node' (bạn có thể đổi tên khác ở phần --hostname) để ẩn email.
# Lệnh này sẽ in ra 1 đường link, bạn copy link đó dán vào trình duyệt để login.
# Lệnh sẽ tự động "treo" chờ đến khi bạn login thành công trên trình duyệt mới chạy tiếp.
tailscale up --hostname="Isolated-Node"

echo "=== 3. CẤU HÌNH CÔ LẬP MÁY (FIREWALL) ==="
# Kiểm tra xem card mạng tailscale0 đã xuất hiện chưa
if ip link show tailscale0 > /dev/null 2>&1; then
    # Xóa rule cũ nếu đã tồn tại để tránh rác hệ thống (bỏ qua lỗi nếu chưa có)
    iptables -D OUTPUT -o tailscale0 -m state --state NEW -j DROP 2>/dev/null
    
    # Thêm rule: Chặn các kết nối mới (chủ động tạo) đi ra từ card tailscale0
    iptables -I OUTPUT -o tailscale0 -m state --state NEW -j DROP
    
    echo "-> Đã áp dụng luật tường lửa thành công!"
else
    echo "-> Lỗi: Không tìm thấy card mạng Tailscale. Việc cô lập chưa thành công."
    exit 1
fi

echo "=== HOÀN TẤT! ==="
echo "Máy của bạn đã được đổi tên thành 'Isolated-Node' và bị cô lập thành công."
echo "Các máy khác trong mạng hiện có thể kết nối đến máy này, nhưng máy này không thể chủ động truy cập máy khác."
