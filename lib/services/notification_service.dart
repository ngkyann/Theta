import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'platform_bridge.dart';

class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    tzdata.initializeTimeZones();
    final zone = await PlatformBridge.getTimeZone();
    if (zone != null && zone.isNotEmpty) {
      try {
        tz.setLocalLocation(tz.getLocation(zone));
      } catch (_) {
        // Keep timezone default if zone identifier is unrecognized.
      }
    }

    if (kIsWeb) {
      _initialized = false;
      return;
    }

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
      macOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
      linux: LinuxInitializationSettings(defaultActionName: 'Mở Theta'),
      windows: WindowsInitializationSettings(
        appName: 'Theta',
        appUserModelId: 'com.example.theta',
        guid: 'b9c4a6b3-4b92-4f42-9c71-8c1e72c9f101',
      ),
    );

    try {
      _initialized = await _plugin.initialize(settings) ?? true;
    } catch (_) {
      _initialized = false;
    }
  }

  /// Returns whether notifications are currently allowed on this platform.
  Future<bool> hasPermission() async {
    if (kIsWeb || !_initialized) return false;
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.areNotificationsEnabled() ?? true;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final perms = await ios?.checkPermissions();
      return perms?.isEnabled ?? false;
    }
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      final macos = _plugin.resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin>();
      final perms = await macos?.checkPermissions();
      return perms?.isEnabled ?? false;
    }
    return true;
  }

  /// Requests notification permission on platforms with runtime prompts.
  Future<bool> requestPermission() async {
    if (kIsWeb || !_initialized) return false;
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? true;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      final macos = _plugin.resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin>();
      return await macos?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return true;
  }

  NotificationDetails _details({
    String channelId = 'theta_reminders',
    String channelName = 'Nhắc nhở Theta',
    String channelDescription =
        'Thông báo nhắc giới hạn sử dụng và phiên học tập.',
  }) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
        macOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
        windows: const WindowsNotificationDetails(),
      );

  Future<void> showAlert({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.show(
        id & 0x7fffffff,
        title,
        body,
        _details(),
        payload: payload,
      );
    } catch (_) {}
  }

  Future<void> scheduleReminder({
    required int id,
    required String title,
    required String body,
    required DateTime at,
    String? payload,
  }) async {
    if (kIsWeb || !_initialized) return;
    final scheduled = tz.TZDateTime.from(at, tz.local);
    if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) return;
    if (defaultTargetPlatform == TargetPlatform.linux) {
      return;
    }
    try {
      await _plugin.zonedSchedule(
        id & 0x7fffffff,
        title,
        body,
        scheduled,
        _details(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );
    } catch (_) {}
  }

  Future<void> scheduleAppReminder({
    required String appName,
    required String packageName,
    required DateTime at,
  }) async {
    await scheduleReminder(
      id: packageName.hashCode,
      title: 'Đã đến giờ giới hạn · $appName',
      body:
          '$appName đã đến mốc thời gian bạn thiết lập. Hãy cân nhắc tạm nghỉ hoặc chuyển sang phiên học tập.',
      at: at,
      payload: packageName,
    );
  }

  Future<void> cancelReminder(String key) async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.cancel(key.hashCode & 0x7fffffff);
    } catch (_) {}
  }

  Future<void> cancelId(int id) async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.cancel(id & 0x7fffffff);
    } catch (_) {}
  }
}
