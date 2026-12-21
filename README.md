<div align="center">
  <img src="assets/images/theta_logo.png" alt="Theta Logo" width="112" height="112" />

  <h1>Theta</h1>

  <p>
    <strong>Quản lý thói quen số, tập trung học tập và trợ lý MindFlow AI ưu tiên quyền riêng tư.</strong>
  </p>

  <p>
    <a href="https://alpha-bet.pages.dev"><strong>🌐 Website: alpha-bet.pages.dev</strong></a>
    ·
    <a href="https://github.com/ngkyann/Theta">Mã nguồn GitHub</a>
    ·
    <a href="https://github.com/ngkyann/Theta/issues">Báo lỗi &amp; Góp ý</a>
  </p>

  <p>
    <img src="https://img.shields.io/badge/version-1.0.0%2B1-10B981?style=flat-square" alt="Version 1.0.0+1" />
    <img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Dart-%3E%3D3.3.0-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart" />
    <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Web%20%7C%20Desktop-0EA5E9?style=flat-square" alt="Platforms" />
    <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-F59E0B?style=flat-square" alt="MIT License" /></a>
  </p>
</div>

---

## Giới thiệu

**Theta** là ứng dụng đa nền tảng được xây dựng bằng Flutter, giúp bạn nhận diện thời gian dành cho ứng dụng giải trí, sắp xếp mục tiêu học tập rõ ràng theo tỉ lệ **học – nghỉ – học**, duy trì kỷ luật bằng cơ chế **chuỗi ngày (Streak)** và bảo vệ tuyệt đối dữ liệu cá nhân ngay trên thiết bị.

- **Trang web:** [https://alpha-bet.pages.dev](https://alpha-bet.pages.dev)
- **Phiên bản hiện tại:** `1.0.0+1`
- **Ưu tiên trải nghiệm:** Android & iOS (Light / Dark Mode tự động theo hệ thống), đồng thời hỗ trợ Web, Windows, macOS và Linux.

---

## Tính năng nổi bật

### 1. Thanh thông tin nhanh & Bong bóng AI
- Thanh trên cùng hiển thị **logo & tên Theta**, **số chuỗi (`🔥`)** (chạm để mở menu chuỗi và khôi phục), **điểm thưởng (`★`)** và nút **Cài đặt**.
- **Bong bóng `AI` nổi** ở góc dưới bên phải cho phép mở nhanh trợ lý học tập **MindFlow AI** từ mọi màn hình.

### 2. Trang chủ tinh gọn
- Hiển thị tổng **thời gian sử dụng điện thoại hôm nay**, tách trực quan thành 3 cột: **Giải trí**, **Học tập** và **Giờ trống**.
- Xem và tick nhanh **Mục tiêu hôm nay** ngay tại trang chính.
- Tích hợp **Sơ đồ thống kê 7 ngày** để theo dõi xu hướng học tập và giải trí tức thì.

### 3. Theo dõi thói quen & Nhắc giới hạn
- Hiển thị song song **Giờ học hôm nay** (kèm khung giờ **Cao điểm học**) và **Giải trí hôm nay** (kèm khung giờ **Cao điểm giải trí**).
- Phân loại theo nhóm: `Video ngắn`, `Mạng xã hội`, `Video & Giải trí`, `Trò chơi`, `Khác`; ưu tiên đưa ứng dụng đã đặt quy tắc và nhóm giải trí/mạng xã hội lên đầu danh sách.
- Hỗ trợ 2 chế độ nhắc: **Đến giờ** và **Theo thời lượng**.
- Trên Android, đi kèm **hướng dẫn 3 bước** mở quyền **Usage Access** (bao gồm xử lý *"Cho phép các chế độ cài đặt bị hạn chế"* trên Android 13+) và dịch vụ chạy nền hiển thị thông báo thường trực **`Theta · Đang theo dõi`**.

### 4. Mục tiêu học tập & Chia chặng theo tỉ lệ
- **Tạo mục tiêu** với chủ đề, môn học, **Giờ học**, lịch ngày áp dụng trong tuần và danh sách **mục con** có thể tick từng phần.
- **Tạo nhanh** tự động trích xuất `10%` thời gian giải trí hôm nay để học tập (kích hoạt khi đạt tối thiểu `10` phút).
- Chia chặng xen kẽ **học – nghỉ – học** trên thang 10 phần: hỗ trợ sẵn `4/2/4`, `5/1/4`, `3/2/5`, `8/2`, `10` hoặc nhập tỉ lệ tùy chỉnh.
- **Giờ học / Đồng hồ tập trung** hỗ trợ đếm ngược và bấm giờ tự do, nhắc nghỉ định kỳ, khôi phục phiên đang chạy nếu đóng/mở lại app.

### 5. Chuỗi ngày (Streak) & Khôi phục theo tháng
- Hoàn thành ít nhất **1 mục tiêu/ngày** (từ 10 phút trở lên) để duy trì chuỗi vô tận.
- Menu chuỗi hiển thị rõ: **Bắt đầu từ ngày**, **Chuỗi hiện tại** và **Chuỗi cao nhất từng đạt**.
- Cơ chế **`StreakWallet`** mỗi tháng:
  - Mặc định tặng **1 lượt khôi phục/tháng**, cộng dồn tích trữ tối đa **2 lượt**.
  - Giới hạn tối đa **3 lần khôi phục/tháng**.
  - Mua thêm lượt giữ sẵn: **500 điểm** cho lần mua đầu mỗi tháng, **1000 điểm** cho các lần tiếp theo.
  - Khi mất chuỗi mà không còn lượt giữ sẵn, hệ thống tự động mua khẩn cấp với mức phí **+50%** (**750** hoặc **1500 điểm**) nếu đủ điểm và còn hạn mức trong tháng.

### 6. Thành tích & Thống kê
- **Thành tích:** hiển thị các **thành tích cơ bản** giúp làm quen với cách dùng Theta; các **thành tựu ẩn** được giấu chi tiết cho tới khi bạn mở khóa.
- **Thống kê:** thẻ **Cân bằng hôm nay** kèm trung bình 7 ngày, biểu đồ cột **Xu hướng 7 ngày gần nhất** (có thang đo `0p` – `max`), **Khung giờ cao điểm** 24h và danh sách **Ứng dụng dùng nhiều (7 ngày)**.

### 7. MindFlow AI
- Hỗ trợ hỏi đáp kiến thức và gợi ý kế hoạch học tập chia chặng.
- Mặc định dùng **chế độ gợi ý ngoại tuyến** ngay trên thiết bị.
- Tùy chọn kết nối trực tuyến **`gemini-3.5-flash-lite`** bằng Google AI Studio API Key cá nhân (chỉ lưu cục bộ) hoặc qua **Backend Proxy** trong thư mục [`backend/`](backend/README.md) (Node.js / Cloudflare Workers).

---

## Hỗ trợ nền tảng

| Nền tảng | Danh sách ứng dụng | Theo dõi nền & Thống kê tự động | Ghi nhận thủ công | Thông báo cục bộ |
| :--- | :---: | :---: | :---: | :---: |
| **Android** | Ứng dụng đã tải về & nhóm giải trí phổ biến | Có (`Usage Access` + Foreground Service) | Có | Có |
| **Windows** | Ứng dụng GUI / App Paths | Khi cửa sổ Theta đang mở | Có | Có |
| **iOS** | Danh sách gợi ý & tùy chỉnh | Giới hạn bởi hệ điều hành | Có | Có |
| **macOS / Linux** | Danh sách gợi ý & tùy chỉnh | Giới hạn bởi hệ điều hành | Có | Có |
| **Web** | Danh sách gợi ý & tùy chỉnh | Không | Có | Không |

> **Minh bạch tính năng:** Theta đo thời lượng và gửi thông báo nhắc nhở tự giác; ứng dụng **không** khóa cứng hay can thiệp quyền điều khiển ứng dụng khác trên thiết bị.

---

## Quyền riêng tư & Bảo mật

- **Lưu trữ cục bộ:** Toàn bộ mục tiêu, phiên học, điểm thưởng, chuỗi ngày và quy tắc được lưu trên thiết bị bằng `SharedPreferences` — không yêu cầu tài khoản, không thu thập vị trí hay danh bạ.
- **Minh bạch ngay lần mở đầu:** Xin quyền thông báo trực tiếp và hiển thị rõ hộp thoại **Chính sách bảo mật Theta** trước khi sử dụng.
- **Cam kết `Usage Access` (Android):** Chỉ đọc tổng thời lượng và số lần mở ứng dụng; tuyệt đối **không** đọc nội dung màn hình, tin nhắn, thao tác phím hay mật khẩu.
- **API Key cá nhân:** Nếu bật AI trực tuyến, API Key chỉ lưu trên thiết bị và chỉ gửi câu hỏi cùng tóm tắt tối thiểu tới Google Gemini API khi bạn chủ động trò chuyện.
- **Kiểm soát hoàn toàn:** Có thể tắt chạy nền, thu hồi quyền hệ thống, xem **Hướng dẫn sử dụng**, **Chính sách bảo mật & Điều khoản sử dụng**, hoặc **Đặt lại toàn bộ dữ liệu cục bộ** ngay trong **Cài đặt**.

---

## Cấu trúc thư mục

```text
Theta/
├── android/          # Mã nguồn native Android (MainActivity.kt, UsageMonitorService.kt)
├── assets/images/    # Logo chính thức của Theta (theta_logo.png)
├── backend/          # Backend Proxy tùy chọn cho MindFlow AI (Node.js & Cloudflare Workers)
├── ios/              # Cấu hình & bộ icon iOS
├── lib/
│   ├── data/         # Lưu trữ cục bộ & migration (LocalStore)
│   ├── domain/       # Nghiệp vụ thuần (AnalyticsEngine, GoalPlanner, RewardsDomain, FocusCoachEngine)
│   ├── models/       # Mô hình dữ liệu
│   ├── screens/      # Giao diện các tab, cài đặt, hướng dẫn & pháp lý
│   ├── services/     # Cầu nối native, thông báo, HTTP client
│   ├── state/        # ThetaController (ChangeNotifier)
│   ├── theme/        # Material 3 Light / Dark theme
│   └── widgets/      # Thành phần dùng chung (StreakSheet, MindFlow cards)
├── test/             # Unit test & widget test
└── web/              # Cấu hình & icon bản Web
```

---

## Cài đặt, Kiểm thử & Build

### Yêu cầu
- Flutter SDK (`Dart >= 3.3.0 < 4.0.0`)
- Android Studio / Android SDK (nếu build Android APK)
- Xcode trên macOS (nếu build iOS)

### Chạy dự án & kiểm thử

```bash
flutter pub get
flutter analyze
flutter test
```

### Đóng gói bản phát hành

```bash
# Android APK
flutter build apk --release

# Web
flutter build web --release

# Windows
flutter build windows --release

# iOS (chạy trên macOS có Xcode)
flutter build ios --release
```

### Backend Proxy cho MindFlow AI (Tùy chọn)
Xem hướng dẫn triển khai **Node.js** hoặc **Cloudflare Workers** tại [`backend/README.md`](backend/README.md).

---

## Liên kết

- **Website:** [https://alpha-bet.pages.dev](https://alpha-bet.pages.dev)
- **GitHub:** [https://github.com/ngkyann/Theta](https://github.com/ngkyann/Theta)

## Giấy phép

Dự án được phát hành theo giấy phép **MIT License** — xem chi tiết tại file [LICENSE](LICENSE).

Copyright © 2026 [ngkyann](https://alpha-bet.pages.dev).
