# Theta — Kiến trúc và ý tưởng phát triển

> Định hướng mới: Theta (trải nghiệm có thể mang tên **Focus Reset**) giúp người dùng nhận ra thời gian dành cho ứng dụng giải trí, chuyển một phần thời gian đó thành mục tiêu học tập, và duy trì động lực bằng streak, điểm thưởng và trợ lý AI. Tài liệu phân biệt kiến trúc đang có với kiến trúc mục tiêu.

## 1. Tầm nhìn sản phẩm

Theta hướng tới việc giúp người dùng chuyển một phần thời gian giải trí trên điện thoại thành thời gian học tập có chủ đích. Ứng dụng đo lường thói quen, cho người dùng thấy thời điểm và ứng dụng chiếm nhiều thời gian, rồi đề xuất hoặc cho phép tự lập mục tiêu học tập vừa sức. Trọng tâm là tạo động lực tích cực, không phải khóa ứng dụng hay phán xét người dùng.

### Đối tượng và nhu cầu

- Người muốn hiểu mình đang dành bao nhiêu thời gian cho TikTok, Facebook, YouTube, trò chơi và các ứng dụng giải trí khác.
- Người muốn biến một phần thời gian giải trí thành thời gian học tập, theo kế hoạch tự đặt hoặc mục tiêu được gợi ý tự động.
- Người cần công cụ riêng tư, động viên nhẹ nhàng và giúp duy trì thói quen lâu dài.

## 2. Chức năng hiện có

- Liệt kê ứng dụng Android có launcher activity; không yêu cầu quyền truy vấn toàn bộ gói ứng dụng.
- Tìm ứng dụng theo tên hoặc package name.
- Thiết lập quy tắc riêng cho từng ứng dụng theo một trong hai chế độ:
  - **Đến giờ:** nhắc khi đã đến giờ cấu hình và ứng dụng đó đang ở foreground.
  - **Theo thời lượng:** nhắc khi tổng thời gian foreground trong ngày đạt ngưỡng đã đặt.
- Lưu các quy tắc trên thiết bị bằng `SharedPreferences`.
- Xin quyền Usage Access và quyền thông báo thông qua luồng giải thích trong ứng dụng và trang Cài đặt Android.
- Theo dõi sự kiện sử dụng bằng Android foreground service; phát thông báo khi quy tắc khớp.

Theta không đọc nội dung màn hình, tin nhắn hay mật khẩu. Phiên bản hiện tại nhắc nhở; chưa có chức năng chặn ứng dụng.

## 3. Kiến trúc hiện tại trong repository

### Sơ đồ thành phần

```mermaid
flowchart TD
    UI[Flutter UI\nHomeScreen và màn hình cấu hình] --> APP[AppService]
    UI --> MON[UsageMonitorService wrapper]
    UI --> NOTIF[NotificationService]
    UI --> PREFS[(SharedPreferences\ntheta_rules và trạng thái hướng dẫn)]
    APP -->|MethodChannel theta/apps\ngetApps| NATIVE[Android MainActivity]
    MON -->|MethodChannel theta/apps\nquyền, lưu cấu hình, start/stop| NATIVE
    NOTIF -->|flutter_local_notifications\nkhởi tạo và quyền| ANDROID[Android APIs]
    NATIVE -->|tìm launcher apps| PKG[PackageManager]
    NATIVE -->|khởi động / dừng| SERVICE[UsageMonitorService\nKotlin foreground service]
    SERVICE -->|UsageEvents| USAGE[Android Usage Stats]
    SERVICE -->|notification| ANDROID
    SERVICE --> CONFIG[(Cấu hình monitor native)]
```

### Các lớp chính

| Thành phần                                | Trách nhiệm                                                                                                        |
| ----------------------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| `lib/main.dart`                           | Khởi tạo binding, các service Flutter và `MaterialApp`.                                                            |
| `lib/screens/home_screen.dart`            | Tải danh sách ứng dụng và quy tắc đã lưu, hiển thị giao diện, xử lý onboarding quyền, sửa quy tắc và lưu cấu hình. |
| `lib/models/installed_app.dart`           | Mô hình dữ liệu ứng dụng: tên, package name và icon.                                                               |
| `lib/services/app_service.dart`           | Gọi native bridge để lấy danh sách ứng dụng có thể mở.                                                             |
| `lib/services/usage_monitor_service.dart` | Wrapper Dart cho các thao tác Usage Access và điều khiển monitor Android.                                          |
| `lib/services/notification_service.dart`  | Khởi tạo plugin thông báo, thiết lập múi giờ và kiểm tra/xin quyền thông báo; có thêm API lên lịch thông báo.      |
| `MainActivity.kt`                         | Cài đặt MethodChannel `theta/apps`, truy vấn ứng dụng và chuyển tiếp các lệnh liên quan đến monitor.               |
| `UsageMonitorService.kt`                  | Theo dõi ứng dụng foreground, tính thời lượng sử dụng, so khớp quy tắc và gửi notification.                        |
| `AndroidManifest.xml`                     | Khai báo quyền, khả năng hiển thị package phù hợp và foreground service Android.                                   |

### Luồng dữ liệu chính

1. Khi khởi động, Flutter khởi tạo các service và mở màn hình chính.
2. Màn hình chính gọi native method `getApps` và kiểm tra quyền Usage Access; đồng thời đọc `theta_rules` từ `SharedPreferences`.
3. Người dùng chọn ứng dụng và lưu chế độ cùng giá trị giới hạn. Quy tắc có các trường `name`, `packageName`, `mode`, `value`.
4. Ứng dụng lưu danh sách quy tắc cục bộ. Nếu đã có Usage Access, Flutter gửi cấu hình qua MethodChannel để Android bắt đầu hoặc cập nhật foreground service. Nếu chưa có quyền, cấu hình vẫn được lưu nhưng việc theo dõi chưa hoạt động.
5. Service Android sử dụng Usage Events để xác định ứng dụng foreground và kiểm tra quy tắc. Khi đạt điều kiện, service tạo notification.
6. Khi người dùng quay lại ứng dụng sau khi mở Cài đặt, Flutter kiểm tra lại quyền; nếu quyền vừa được cấp thì khởi động monitor với cấu hình hiện có.

## 4. Dữ liệu và ranh giới nền tảng

- Quy tắc do Flutter lưu có định danh ứng dụng bằng `packageName`; khi tải lại, chỉ khôi phục quy tắc cho ứng dụng hiện còn được hệ thống liệt kê.
- Cấu hình monitor cũng được chuyển sang phía Android để service có thể hoạt động ngoài vòng đời màn hình Flutter.
- MethodChannel hiện được triển khai cho Android. Các tính năng khám phá ứng dụng và theo dõi foreground phụ thuộc API Android, vì vậy không nên xem chúng là tính năng đa nền tảng chỉ vì giao diện dùng Flutter.
- Theo dõi cần quyền Usage Access; gửi thông báo cần quyền thông báo phù hợp với phiên bản Android.
- Foreground service có thể chịu ảnh hưởng từ chính sách pin, Doze và cách từng nhà sản xuất quản lý tiến trình. Cần kiểm thử trên thiết bị thật.

## 5. Định hướng sản phẩm mục tiêu

### Trang chủ theo ý tưởng đính kèm

Trang chủ tập trung vào tổng quan hôm nay, các lối vào tính năng và thanh điều hướng 5 mục: **Trang chủ**, **Thói quen**, **Mục tiêu**, **Thành tích**, **Thống kê**. Thẻ tổng quan có thể hiển thị thời gian học hôm nay, số nhiệm vụ hoàn thành, điểm thưởng và streak. Số liệu trong ảnh chỉ là minh họa, chưa phải dữ liệu hiện có.

### Theo dõi và phân tích ứng dụng giải trí

- Người dùng chọn ứng dụng muốn theo dõi như TikTok, Facebook, YouTube, trò chơi; danh mục mặc định chỉ là gợi ý và có thể sửa.
- Ghi nhận thời lượng theo ứng dụng/ngày, giờ cao điểm, khung giờ thường xuyên, số lần mở nếu nền tảng cung cấp, cùng xu hướng ngày/tuần.
- So sánh với lịch sử của chính người dùng, không mặc định dùng bảng xếp hạng xã hội.
- Không thu thập nội dung bên trong ứng dụng, tin nhắn hay mật khẩu. Nêu rõ dữ liệu và giới hạn độ chính xác của Android Usage Stats.

### Mục tiêu học tập tự động hoặc thủ công

- **Tự động:** tính baseline giải trí (ví dụ trung bình 7 ngày gần nhất), đề xuất chuyển tỷ lệ do người dùng chọn thành mục tiêu học tập. Người dùng xem và chấp nhận/chỉnh sửa; không tự ý áp mục tiêu.
- **Thủ công:** người dùng chọn môn/chủ đề, số phút, lịch học và ngày áp dụng; có thể sửa hoặc xóa.
- Phiên học ghi nhận thời lượng và trạng thái hoàn thành. MVP có thể dựa trên xác nhận của người dùng, không tuyên bố xác minh họ đã học nội dung gì.
- Nhắc bắt đầu/kết thúc phiên và nghỉ giữa phiên theo lựa chọn của người dùng.

### Streak, reward points và khôi phục streak

- **Streak:** tăng khi hoàn thành điều kiện học tập tối thiểu do người dùng đặt trong ngày. Dùng múi giờ thiết bị và hiển thị rõ thời điểm chốt ngày.
- **Điểm thưởng:** cấp theo hành động học tập hoàn thành; giới hạn/ngày và lịch sử giao dịch để chống cộng trùng.
- **Khôi phục streak:**

| Số ngày bỏ lỡ liên tiếp |                 Giá |
| ----------------------: | ------------------: |
|                       1 |            100 điểm |
|                       2 |            220 điểm |
|                       3 |            350 điểm |
|                       4 |            490 điểm |
|                       5 |            640 điểm |
|                       6 |            800 điểm |
|          7 ngày trở lên | Không thể khôi phục |

Diễn giải theo ví dụ: 100 điểm/ngày cơ bản, cộng phụ phí tăng 10 điểm mỗi bậc sau ngày đầu (ngày 2 thêm 20, ngày 3 thêm 30, ...). Với `1 ≤ d ≤ 6`, giá là `100d + 10 × (2 + 3 + ... + d)`. Ngày thứ 7 trở đi mất quyền khôi phục. Cần xác nhận đây là đúng ý nghĩa của “thuế” trước khi triển khai.

- Điểm không mua bằng tiền trong MVP; không trừ điểm đã kiếm nếu người dùng không chọn khôi phục. Luôn yêu cầu xác nhận trước giao dịch.

### Thành tích

Ghi nhận các mốc cá nhân như hoàn thành phiên học đầu tiên, đạt mục tiêu tuần, giảm thời gian giải trí so với baseline cá nhân hoặc duy trì streak. Ưu tiên huy hiệu riêng tư, không phạt và không so sánh tiêu cực.

## 6. Kiến trúc mục tiêu đề xuất

```mermaid
flowchart TD
    UI[Flutter UI\nTrang chủ và 5 mục] --> DOMAIN[Use cases\nMục tiêu, phiên học, streak, điểm]
    UI --> REPO[Repositories]
    DOMAIN --> REPO
    REPO --> LOCAL[(Cơ sở dữ liệu cục bộ\nquy tắc, sự kiện, mục tiêu, ledger)]
    REPO --> PLATFORM[Platform adapters]
    PLATFORM --> BRIDGE[MethodChannel / plugin]
    BRIDGE --> ANDROID[Android Usage Stats\nforeground service và notifications]
    ANDROID --> INGEST[Chuẩn hóa sự kiện sử dụng theo ngày]
    INGEST --> ANALYTICS[Analytics cục bộ\ngiờ cao điểm, xu hướng, baseline]
    ANALYTICS --> PLANNER[Goal planner\ntự động đề xuất hoặc thủ công]
    PLANNER --> DOMAIN
    UI --> CHAT[Chat assistant]
    CHAT --> CONTEXT[Ngữ cảnh tối thiểu\ntóm tắt và mục tiêu]
    CONTEXT --> BACKEND[Backend proxy của Theta\nxác thực, hạn mức, bảo vệ bí mật]
    BACKEND --> GOOGLE[Google AI Studio / Gemini API]
```

### Các lớp logic cần tách

1. **Presentation:** màn hình Trang chủ, Thói quen, Mục tiêu, Thành tích, Thống kê và Chat; UI gọi use case, không tự tính điểm.
2. **Usage tracking adapter:** phần Android hiện có thu thập thời gian foreground; chuẩn hóa thành dữ liệu theo ứng dụng/ngày, xử lý sự kiện trùng, qua ngày và múi giờ.
3. **Analytics:** tính thời lượng theo app, giờ cao điểm, khung giờ thường xuyên, trung bình trượt 7 ngày và xu hướng. Thống kê cơ bản không cần AI.
4. **Goal planner:** nhận baseline và tỷ lệ chuyển đổi người dùng chọn, sinh đề xuất có giải thích. Mục tiêu thủ công và tự động dùng chung mô hình dữ liệu.
5. **Learning session tracker:** bắt đầu/tạm dừng/kết thúc phiên học, ghi thời lượng và trạng thái; xử lý phiên bị gián đoạn/thiết bị khởi động lại.
6. **Rewards domain:** một nguồn sự thật cho streak, số dư và ledger. Giao dịch cấp/trừ điểm phải idempotent để không ghi nhận hai lần.
7. **Persistence:** `SharedPreferences` hiện tại phù hợp cấu hình nhỏ; sự kiện theo ngày, phiên học và lịch sử điểm nên dùng cơ sở dữ liệu cục bộ có schema/version migration. Chưa cần tài khoản hoặc cloud sync cho MVP.
8. **AI boundary:** chat gọi backend proxy; chỉ gửi phần tóm tắt cần thiết, không gửi log thô, tên ứng dụng hay lịch sử đầy đủ nếu câu hỏi không cần.

### Mô hình dữ liệu khái niệm

| Thực thể           | Trường gợi ý                                                     | Ghi chú                                           |
| ------------------ | ---------------------------------------------------------------- | ------------------------------------------------- |
| `TrackedApp`       | package name, tên hiển thị, danh mục, đang theo dõi              | Danh mục người dùng có thể sửa.                   |
| `UsageDaily`       | ngày địa phương, package name, tổng phút, phân bố theo khung giờ | Ưu tiên tổng hợp thay vì lưu lịch sử thô lâu dài. |
| `LearningGoal`     | tiêu đề, môn/chủ đề, phút mục tiêu, lịch, nguồn tạo, trạng thái  | Nguồn là thủ công hoặc đề xuất tự động.           |
| `LearningSession`  | mục tiêu, bắt đầu/kết thúc, phút hợp lệ, trạng thái              | Xử lý phiên gián đoạn và thao tác trùng.          |
| `DailyProgress`    | ngày, điều kiện đạt, số phút học, streak snapshot                | Một bản ghi/ngày theo múi giờ người dùng.         |
| `RewardLedger`     | id giao dịch, ngày, loại, số điểm +/- , lý do                    | Không chỉ lưu số dư; giúp kiểm toán và sửa lỗi.   |
| `Achievement`      | mã thành tích, thời điểm mở khóa, tiến độ                        | Mở khóa idempotent, không cấp thưởng trùng.       |
| `ChatConversation` | tin nhắn, thời điểm, tùy chọn xóa                                | Mặc định lưu cục bộ hoặc chỉ trong phiên.         |

## 7. AI assistant và quản lý API key

- Trợ lý chat có thể diễn giải thống kê, chia nhỏ mục tiêu học và gợi ý lịch. Không tự thay đổi mục tiêu, điểm hoặc streak nếu chưa được người dùng xác nhận.
- Chỉ gửi ngữ cảnh tối thiểu khi cần; xin đồng ý trước khi gửi dữ liệu ra dịch vụ AI, cho phép xóa lịch sử và thông báo dữ liệu có thể được xử lý bởi nhà cung cấp.

## 8. Lưu ý về trạng thái mã nguồn

README hiện mô tả MVP cũ (lên lịch một thông báo trong tương lai, không theo dõi foreground), nhưng phần triển khai hiện tại đã có quy tắc giới hạn, Usage Access và Android monitor service. Nên cập nhật [README.md](README.md) để tài liệu hướng dẫn phản ánh đúng ứng dụng.

`NotificationService.scheduleAppReminder()` là API lên lịch thông báo riêng; luồng cấu hình giới hạn đang dùng monitor Android để phát cảnh báo khi điều kiện được đạt. Cần xác nhận lại API lên lịch này có còn cần thiết không trước khi mở rộng, tránh duy trì hai luồng nhắc nhở khó hiểu.

## 9. Lộ trình đề xuất

1. **Nền tảng tin cậy:** hoàn thiện Usage Access/service, chọn danh mục ứng dụng, lưu dữ liệu theo ngày, xử lý qua ngày và kiểm thử trên thiết bị thật.
2. **Thống kê và mục tiêu:** xây tổng quan/giờ cao điểm, lịch sử học tập, mục tiêu thủ công và gợi ý tự động có thể chấp nhận/chỉnh sửa.
3. **Động lực:** thêm streak, reward ledger, khôi phục streak theo bảng giá đã chốt và thành tích; kiểm thử ngày bỏ lỡ, hết điểm, khôi phục trùng và đổi múi giờ.
4. **Trợ lý AI:** chỉ triển khai sau khi có backend proxy, quản lý key an toàn, hạn mức chi phí và chính sách đồng ý/xóa dữ liệu.

## 10. Nguyên tắc sản phẩm

- **Riêng tư mặc định:** thống kê và mục tiêu xử lý trên thiết bị; chỉ gửi tóm tắt tối thiểu cho AI khi người dùng chủ động sử dụng và đồng ý.
- **Minh bạch quyền:** giải thích mục đích từng quyền trước khi mở Cài đặt hệ thống.
- **Không gây xấu hổ:** streak/điểm là động lực tùy chọn; không dùng thông điệp trừng phạt hoặc ép mua khôi phục.
- **Không tuyên bố quá mức:** phân biệt rõ giữa theo dõi, thống kê, nhắc nhở và chặn; hiện tại Theta chưa chặn ứng dụng.
- **Android-first:** ưu tiên độ tin cậy trên Android trước khi mở rộng nền tảng.

## 11. Tài liệu mã nguồn liên quan

- [README.md](README.md)
- [pubspec.yaml](pubspec.yaml)
- [lib/main.dart](lib/main.dart)
- [lib/screens/home_screen.dart](lib/screens/home_screen.dart)
- [lib/models/installed_app.dart](lib/models/installed_app.dart)
- [lib/services/app_service.dart](lib/services/app_service.dart)
- [lib/services/usage_monitor_service.dart](lib/services/usage_monitor_service.dart)
- [lib/services/notification_service.dart](lib/services/notification_service.dart)
- [AndroidManifest.xml](android/app/src/main/AndroidManifest.xml)
- [MainActivity.kt](android/app/src/main/kotlin/com/example/theta/MainActivity.kt)
- [UsageMonitorService.kt](android/app/src/main/kotlin/com/example/theta/UsageMonitorService.kt)
