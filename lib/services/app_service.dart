import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/installed_app.dart';
import 'platform_bridge.dart';

class AppService {
  static const List<InstalledApp> entertainmentPresets = [
    InstalledApp(name: 'TikTok', packageName: 'preset.tiktok'),
    InstalledApp(name: 'YouTube', packageName: 'preset.youtube'),
    InstalledApp(name: 'Facebook', packageName: 'preset.facebook'),
    InstalledApp(name: 'Instagram', packageName: 'preset.instagram'),
    InstalledApp(name: 'Threads', packageName: 'preset.threads'),
    InstalledApp(name: 'Trò chơi / Gaming', packageName: 'preset.games'),
  ];

  /// Loads launchable/running apps from the native platform when supported.
  /// Falls back cleanly to an empty list on platforms without OS app discovery.
  Future<List<InstalledApp>> getLaunchableApps() async {
    if (kIsWeb) return const [];
    try {
      final result =
          await PlatformBridge.channel.invokeListMethod<dynamic>('getApps');
      final apps = (result ?? [])
          .whereType<Map<dynamic, dynamic>>()
          .map(InstalledApp.fromMap)
          .where((a) => a.packageName.isNotEmpty)
          .toList();
      apps.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      return apps;
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }
}
