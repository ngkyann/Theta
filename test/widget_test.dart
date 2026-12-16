import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theta/main.dart';
import 'package:theta/state/theta_controller.dart';

void main() {
  testWidgets('ThetaApp renders Theta home and navigates 5 tabs', (
    tester,
  ) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({
      'theta_notification_intro_seen': true,
      'theta_usage_intro_seen': true,
      'theta_first_run_privacy_seen': true,
    });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('theta/apps'),
      (call) async {
        switch (call.method) {
          case 'getPlatformCapabilities':
            return {
              'platform': 'android',
              'supportsInstalledApps': true,
              'supportsForegroundTracking': true,
              'supportsBackgroundService': true,
              'supportsLocalNotifications': true,
            };
          case 'hasUsageAccess':
            return false;
          case 'getApps':
          case 'getDailyUsage':
            return <dynamic>[];
          default:
            return null;
        }
      },
    );

    final controller = ThetaController();
    await tester.runAsync(() => controller.initialize());

    await tester.pumpWidget(ThetaApp(controller: controller));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Home screen matches Theta layout
    expect(find.text('Theta'), findsOneWidget);
    expect(find.text('FOCUS RESET'), findsNothing);
    expect(find.text('TỔNG QUAN HÔM NAY'), findsOneWidget);
    expect(find.text('Thời gian học tập'), findsOneWidget);
    expect(find.text('Thói quen'), findsWidgets);
    expect(find.text('Mục tiêu'), findsWidgets);
    expect(find.text('Tập trung'), findsOneWidget);
    expect(find.text('Thành tích'), findsWidgets);
    expect(find.text('Thống kê tiến độ'), findsOneWidget);

    // Navigate to Thói quen tab via bottom nav icon
    await tester.tap(find.byIcon(Icons.smartphone_rounded).last);
    await tester.pumpAndSettle();
    expect(find.text('Theo dõi thói quen giải trí'), findsOneWidget);

    // Navigate to Mục tiêu tab
    await tester.tap(find.byIcon(Icons.track_changes_rounded).last);
    await tester.pumpAndSettle();
    expect(find.text('Kế hoạch học tập của bạn'), findsOneWidget);

    // Navigate to Thành tích tab
    await tester.tap(find.byIcon(Icons.emoji_events_outlined).last);
    await tester.pumpAndSettle();
    expect(find.text('Huy hiệu cá nhân'), findsOneWidget);

    // Navigate to Thống kê tab (verify redesigned stats layout)
    await tester.tap(find.byIcon(Icons.bar_chart_rounded).last);
    await tester.pumpAndSettle();
    expect(find.text('CÂN BẰNG HÔM NAY'), findsOneWidget);
    expect(find.text('Xu hướng 7 ngày gần nhất'), findsOneWidget);
    expect(find.text('Khung giờ cao điểm'), findsOneWidget);

    // Open MindFlow AI and navigate to API Key guide & setup screen
    await tester.tap(find.byIcon(Icons.smart_toy_outlined).first);
    await tester.pumpAndSettle();
    expect(find.text('MindFlow AI'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.key_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Cài đặt Gemini API Key'), findsOneWidget);
    expect(find.text('Cách lấy API Key miễn phí từ Google'), findsOneWidget);
    expect(find.text('https://aistudio.google.com/apikey'), findsOneWidget);

    await tester.ensureVisible(
      find.widgetWithText(TextField, 'Google AI Studio API Key'),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Google AI Studio API Key'),
      'dummy-byok-key',
    );
    await tester.ensureVisible(find.text('Lưu không cần xác thực trước'));
    await tester.tap(find.text('Lưu không cần xác thực trước'));
    await tester.pumpAndSettle();

    expect(controller.settings.aiConsentGranted, isTrue);
    expect(controller.settings.byokApiKey, 'dummy-byok-key');

    // Return to main shell and verify Light / Dark ThemeMode switching in Settings
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_outlined).first);
    await tester.pumpAndSettle();
    expect(find.text('Chế độ hiển thị'), findsOneWidget);

    await tester.tap(find.text('Sáng'));
    await tester.pumpAndSettle();
    expect(controller.settings.themeMode, 'light');
    expect(
      Theme.of(tester.element(find.text('Chế độ hiển thị'))).brightness,
      Brightness.light,
    );

    await tester.tap(find.text('Tối'));
    await tester.pumpAndSettle();
    expect(controller.settings.themeMode, 'dark');
    expect(
      Theme.of(tester.element(find.text('Chế độ hiển thị'))).brightness,
      Brightness.dark,
    );

    // Toggle background monitor setting and open 3-step Usage Access guide
    await tester.tap(find.text('Chạy nền theo dõi ứng dụng'));
    await tester.pumpAndSettle();
    expect(controller.settings.backgroundMonitorEnabled, isFalse);

    await tester.tap(find.text('Hướng dẫn bật quyền Usage Access'));
    await tester.pumpAndSettle();
    expect(
      find.text('Vào quyền truy cập thông tin sử dụng và bật'),
      findsOneWidget,
    );
    expect(
      find.text('NẾU bị chặn: Vào Thông tin ứng dụng và bật Cho phép'),
      findsOneWidget,
    );
    expect(find.text('Mở Thông tin ứng dụng Theta'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Quay lại Quyền truy cập sử dụng và mở lên'),
      300,
    );
    expect(
      find.text('Quay lại Quyền truy cập sử dụng và mở lên'),
      findsOneWidget,
    );

    // Return to Settings and verify test/demo feature is removed & Privacy Policy opens
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Nạp dữ liệu mẫu (Test UI/UX)'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Chính sách bảo mật & Quyền riêng tư'),
      300,
    );
    await tester.tap(find.text('Chính sách bảo mật & Quyền riêng tư'));
    await tester.pumpAndSettle();

    expect(find.text('Bảo mật & Pháp lý'), findsOneWidget);
    expect(find.text('Chính sách bảo mật'), findsOneWidget);
    expect(find.text('Điều khoản sử dụng'), findsOneWidget);
    expect(
      find.text('Cam kết bảo mật dữ liệu tại thiết bị'),
      findsOneWidget,
    );

    // Return to Settings and verify User Guide screen
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Hướng dẫn sử dụng Theta'),
      -300,
    );
    await tester.tap(find.text('Hướng dẫn sử dụng Theta'));
    await tester.pumpAndSettle();
    expect(find.text('Hướng dẫn sử dụng'), findsOneWidget);
    expect(find.text('1. Theo dõi thói quen & Giới hạn'), findsOneWidget);
    expect(find.text('2. Mục tiêu & Chặng 5 phút'), findsOneWidget);

    controller.dispose();
  });

  testWidgets(
      'First launch requests notification permission immediately and shows privacy dialog',
      (tester) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('theta/apps'),
      (call) async {
        switch (call.method) {
          case 'getPlatformCapabilities':
            return {
              'platform': 'android',
              'supportsInstalledApps': true,
              'supportsForegroundTracking': true,
              'supportsBackgroundService': true,
              'supportsLocalNotifications': true,
            };
          case 'hasUsageAccess':
            return false;
          case 'getApps':
          case 'getDailyUsage':
            return <dynamic>[];
          default:
            return null;
        }
      },
    );

    final controller = ThetaController();
    await tester.runAsync(() => controller.initialize());

    await tester.pumpWidget(ThetaApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Chính sách bảo mật Theta'), findsOneWidget);
    expect(
      find.text('Quyền theo dõi ứng dụng (Usage Access)'),
      findsOneWidget,
    );
    expect(find.text('Cấp quyền'), findsOneWidget);

    await tester.tap(find.text('Để sau'));
    await tester.pumpAndSettle();
    expect(find.text('Chính sách bảo mật Theta'), findsNothing);

    // Pull-to-refresh runs smoothly without hanging
    await tester.runAsync(() => controller.refreshPlatformState());

    controller.dispose();
  });
}
