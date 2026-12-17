import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theta/main.dart';
import 'package:theta/state/theta_controller.dart';

void main() {
  void mockPlatformChannel() {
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
  }

  testWidgets('ThetaApp renders streamlined Theta UI across all 5 tabs', (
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
    mockPlatformChannel();

    final controller = ThetaController();
    await tester.runAsync(() => controller.initialize());

    await tester.pumpWidget(ThetaApp(controller: controller));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Top bar shows Theta + streak + points + settings, NO Focus Reset
    expect(find.text('Theta'), findsOneWidget);
    expect(find.text('FOCUS RESET'), findsNothing);

    // Home shows phone usage hero + 3 columns + Today's goals + 7-day chart
    expect(find.text('SỬ DỤNG ĐIỆN THOẠI HÔM NAY'), findsOneWidget);
    expect(find.text('Giải trí'), findsWidgets);
    expect(find.text('Học tập'), findsWidgets);
    expect(find.text('Giờ trống'), findsOneWidget);
    expect(find.text('Mục tiêu hôm nay'), findsOneWidget);
    expect(find.text('Sơ đồ thống kê 7 ngày'), findsOneWidget);

    // Tapping Streak in Top Bar opens Streak Menu
    await tester.tap(find.byIcon(Icons.local_fire_department_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Chuỗi học tập'), findsOneWidget);
    expect(find.text('Bắt đầu từ ngày'), findsOneWidget);
    expect(find.text('Chuỗi hiện tại'), findsOneWidget);
    expect(find.text('Chuỗi cao nhất từng đạt'), findsOneWidget);
    expect(find.text('Khôi phục chuỗi'), findsOneWidget);
    await tester.tapAt(const Offset(20, 40));
    await tester.pumpAndSettle();

    // Tab 2: Thói quen (2 columns: Giờ học hôm nay + Giải trí hôm nay, NO TB 7 ngày)
    await tester.tap(find.byIcon(Icons.smartphone_rounded).last);
    await tester.pumpAndSettle();
    expect(find.text('Giờ học hôm nay'), findsOneWidget);
    expect(find.text('Giải trí hôm nay'), findsOneWidget);
    expect(find.text('TB 7 ngày'), findsNothing);

    // Tab 3: Mục tiêu (Tạo mục tiêu + Tạo nhanh, no đề xuất card)
    await tester.tap(find.byIcon(Icons.track_changes_rounded).last);
    await tester.pumpAndSettle();
    expect(find.text('Tạo mục tiêu học tập'), findsOneWidget);
    expect(find.text('Đề xuất từ thời gian giải trí'), findsNothing);

    // Tab 4: Thành tích (Thành tích cơ bản + Thành tựu ẩn counter, no Lịch sử điểm)
    await tester.tap(find.byIcon(Icons.emoji_events_outlined).last);
    await tester.pumpAndSettle();
    expect(find.text('Thành tích cơ bản'), findsOneWidget);
    expect(find.text('Lịch sử điểm'), findsNothing);
    await tester.drag(find.text('Thành tích cơ bản'), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.textContaining('Thành tựu ẩn đã mở:'), findsOneWidget);

    // Tab 5: Thống kê
    await tester.tap(find.byIcon(Icons.bar_chart_rounded).last);
    await tester.pumpAndSettle();
    expect(find.text('CÂN BẰNG HÔM NAY'), findsOneWidget);
    expect(find.text('Xu hướng 7 ngày gần nhất'), findsOneWidget);

    // Floating AI Bubble -> MindFlow AI
    await tester.tap(find.text('AI'));
    await tester.pumpAndSettle();
    expect(find.text('MindFlow AI'), findsOneWidget);

    // Return to main shell and verify SettingsScreen + ApiKeySetupScreen
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_outlined).first);
    await tester.pumpAndSettle();
    expect(find.text('MỤC TIÊU CHUỖI & PHIÊN HỌC'), findsNothing);
    expect(find.text('Hướng dẫn sử dụng Theta'), findsOneWidget);

    await tester.tap(find.text('Cài đặt Gemini API Key miễn phí'));
    await tester.pumpAndSettle();
    expect(find.text('Cài đặt Gemini API Key'), findsOneWidget);
    await tester.ensureVisible(find.text('Lưu không cần xác thực trước'));
    await tester.tap(find.text('Lưu không cần xác thực trước'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Chính sách bảo mật & Quyền riêng tư'),
      300,
    );
    expect(find.text('Chính sách bảo mật & Quyền riêng tư'), findsOneWidget);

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
    mockPlatformChannel();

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

    await tester.runAsync(() => controller.refreshPlatformState());

    controller.dispose();
  });
}
