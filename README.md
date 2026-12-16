# Theta · Focus Reset

Ứng dụng đa nền tảng (Android APK, Windows, iOS, macOS, Linux, Web) giúp nhận diện thời gian dành cho ứng dụng giải trí, chuyển một phần thời gian đó thành mục tiêu học tập có chủ đích và duy trì động lực qua streak, điểm thưởng và huy hiệu cá nhân.

## Tính năng chính

- **Trang chủ (Focus Reset):** Tổng quan thời gian học tập hôm nay (`HH:MM:SS`), số nhiệm vụ hoàn thành, điểm thưởng, chuỗi duy trì và lối vào nhanh 5 mục.
- **Thói quen:**
  - Phân loại ứng dụng giải trí (`Video ngắn`, `Mạng xã hội`, `Video & Giải trí`, `Trò chơi`, `Khác`).
  - Thiết lập quy tắc nhắc giới hạn theo chế độ **Đến giờ** hoặc **Theo thời lượng**.
  - **Android:** Liệt kê ứng dụng có launcher activity, đọc `UsageEvents` (khi cấp `Usage Access`) và chạy foreground service nhắc giới hạn.
  - **Windows:** Liệt kê ứng dụng GUI/App Paths, theo dõi cửa sổ foreground khi Theta đang mở và gửi toast notification.
  - **iOS / macOS / Linux / Web:** Minh bạch giới hạn hệ điều hành; hỗ trợ danh sách ứng dụng gợi ý, thêm ứng dụng tùy chỉnh, ghi nhận thời gian nhanh và lên lịch thông báo cục bộ.
- **Mục tiêu & Tập trung:**
  - Đề xuất tự động chuyển tỷ lệ thời gian giải trí (baseline 7 ngày) thành mục tiêu học tập để người dùng xem và xác nhận/chỉnh sửa.
  - Quản lý mục tiêu thủ công và **Đồng hồ học tập** (đếm ngược / đếm tiến, nhắc nghỉ giữa phiên, khôi phục phiên đang chạy nếu khởi động lại).
- **Thành tích & Streak:**
  - Theo dõi chuỗi ngày (chốt ngày `00:00` theo múi giờ thiết bị), `RewardLedger` có giới hạn điểm/ngày và lịch sử giao dịch idempotent.
  - Hỗ trợ **khôi phục chuỗi** có xác nhận theo bảng phí `1..6` ngày bỏ lỡ (`100, 220, 350, 490, 640, 800` điểm; `>= 7` ngày không thể khôi phục).
- **Thống kê tiến độ:** Biểu đồ học tập vs giải trí 7 ngày, khung giờ cao điểm 24h, top ứng dụng và xu hướng tuần.
- **Trợ lý Focus:** Chạy ngoại tuyến trên thiết bị theo mặc định; hỗ trợ kết nối backend proxy riêng sau khi người dùng bật đồng ý (không lưu API key trong app).

## Phát triển & Kiểm thử

```bash
flutter pub get
flutter analyze
flutter test
```

### Build

- **Android APK:** `flutter build apk --release`
- **Windows:** `flutter build windows --release`
- **iOS (trên macOS có Xcode):** `flutter build ios`
