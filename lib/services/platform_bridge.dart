import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Describes what tracking and notification features the current OS supports.
class PlatformCapabilities {
  const PlatformCapabilities({
    required this.platformName,
    required this.supportsInstalledApps,
    required this.supportsForegroundTracking,
    required this.supportsBackgroundService,
    required this.supportsLocalNotifications,
  });

  final String platformName;
  final bool supportsInstalledApps;
  final bool supportsForegroundTracking;
  final bool supportsBackgroundService;
  final bool supportsLocalNotifications;

  bool get isAndroid => platformName == 'android';
  bool get isWindows => platformName == 'windows';
  bool get isIos => platformName == 'ios';

  String get trackingTransparencySummary {
    if (isAndroid) {
      return 'Android hỗ trợ đọc UsageStats (cần cấp quyền Usage Access) và theo dõi nền bằng Foreground Service. Theta không đọc nội dung màn hình, tin nhắn hay mật khẩu.';
    }
    if (isWindows) {
      return 'Windows hỗ trợ liệt kê ứng dụng đang chạy/đã cài và theo dõi cửa sổ foreground trong lúc Theta đang mở. Dữ liệu chỉ lưu cục bộ trên máy bạn.';
    }
    if (isIos) {
      return 'Trên iOS, hệ điều hành giới hạn ứng dụng bên thứ ba đọc danh sách app và thời gian sử dụng nền nếu chưa có Screen Time Family Controls. Bạn có thể theo dõi thói quen qua ghi nhận nhanh và nhắc nhở thông báo cục bộ.';
    }
    return 'Nền tảng này hỗ trợ ghi nhận thói quen thủ công, mục tiêu học tập, đồng hồ tập trung, streak và thống kê cục bộ.';
  }

  static PlatformCapabilities fallbackForCurrentTarget() {
    if (kIsWeb) {
      return const PlatformCapabilities(
        platformName: 'web',
        supportsInstalledApps: false,
        supportsForegroundTracking: false,
        supportsBackgroundService: false,
        supportsLocalNotifications: false,
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return const PlatformCapabilities(
          platformName: 'android',
          supportsInstalledApps: true,
          supportsForegroundTracking: true,
          supportsBackgroundService: true,
          supportsLocalNotifications: true,
        );
      case TargetPlatform.windows:
        return const PlatformCapabilities(
          platformName: 'windows',
          supportsInstalledApps: true,
          supportsForegroundTracking: true,
          supportsBackgroundService: false,
          supportsLocalNotifications: true,
        );
      case TargetPlatform.iOS:
        return const PlatformCapabilities(
          platformName: 'ios',
          supportsInstalledApps: false,
          supportsForegroundTracking: false,
          supportsBackgroundService: false,
          supportsLocalNotifications: true,
        );
      case TargetPlatform.macOS:
        return const PlatformCapabilities(
          platformName: 'macos',
          supportsInstalledApps: false,
          supportsForegroundTracking: false,
          supportsBackgroundService: false,
          supportsLocalNotifications: true,
        );
      case TargetPlatform.linux:
        return const PlatformCapabilities(
          platformName: 'linux',
          supportsInstalledApps: false,
          supportsForegroundTracking: false,
          supportsBackgroundService: false,
          supportsLocalNotifications: true,
        );
      case TargetPlatform.fuchsia:
        return const PlatformCapabilities(
          platformName: 'fuchsia',
          supportsInstalledApps: false,
          supportsForegroundTracking: false,
          supportsBackgroundService: false,
          supportsLocalNotifications: false,
        );
    }
  }
}

/// Safe wrapper over the `theta/apps` MethodChannel across all platforms.
class PlatformBridge {
  PlatformBridge._();
  static const MethodChannel channel = MethodChannel('theta/apps');

  static Future<PlatformCapabilities> getCapabilities() async {
    final fallback = PlatformCapabilities.fallbackForCurrentTarget();
    if (kIsWeb) return fallback;
    try {
      final raw = await channel.invokeMapMethod<String, dynamic>(
        'getPlatformCapabilities',
      );
      if (raw == null) return fallback;
      return PlatformCapabilities(
        platformName: raw['platform'] as String? ?? fallback.platformName,
        supportsInstalledApps: raw['supportsInstalledApps'] as bool? ??
            fallback.supportsInstalledApps,
        supportsForegroundTracking:
            raw['supportsForegroundTracking'] as bool? ??
                fallback.supportsForegroundTracking,
        supportsBackgroundService: raw['supportsBackgroundService'] as bool? ??
            fallback.supportsBackgroundService,
        supportsLocalNotifications:
            raw['supportsLocalNotifications'] as bool? ??
                fallback.supportsLocalNotifications,
      );
    } on MissingPluginException {
      return fallback;
    } on PlatformException {
      return fallback;
    }
  }

  static Future<String?> getTimeZone() async {
    if (kIsWeb) return null;
    try {
      return await channel.invokeMethod<String>('getTimeZone');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
