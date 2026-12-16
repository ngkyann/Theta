import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/usage_daily.dart';
import 'platform_bridge.dart';

class ForegroundAppSnapshot {
  const ForegroundAppSnapshot({
    required this.packageName,
    required this.name,
    this.title = '',
  });

  final String packageName;
  final String name;
  final String title;
}

class UsageMonitorService {
  UsageMonitorService._();
  static final instance = UsageMonitorService._();

  Future<void> initialize() async {}

  Future<bool> hasUsageAccess() async {
    if (kIsWeb) return false;
    try {
      return await PlatformBridge.channel
              .invokeMethod<bool>('hasUsageAccess') ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> openUsageAccessSettings() async {
    if (kIsWeb) return;
    try {
      await PlatformBridge.channel
          .invokeMethod<void>('openUsageAccessSettings');
    } on MissingPluginException {
      // Unsupported on this platform.
    }
  }

  Future<void> openAppDetailsSettings() async {
    if (kIsWeb) return;
    try {
      await PlatformBridge.channel
          .invokeMethod<void>('openAppDetailsSettings');
    } on MissingPluginException {
      // Unsupported on this platform.
    }
  }

  Future<void> saveAndStart(List<Map<String, dynamic>> configs) async {
    if (kIsWeb) return;
    try {
      await PlatformBridge.channel.invokeMethod<void>(
        'saveAndStartMonitor',
        {'configs': jsonEncode(configs)},
      );
    } on MissingPluginException {
      // Desktop / iOS monitors run in Dart or use scheduled notifications.
    }
  }

  Future<void> stop() async {
    if (kIsWeb) return;
    try {
      await PlatformBridge.channel.invokeMethod<void>('stopMonitor');
    } on MissingPluginException {
      // No-op on platforms without native background service.
    }
  }

  Future<List<UsageDaily>> queryNativeDailyUsage({int days = 7}) async {
    if (kIsWeb) return const [];
    try {
      final raw = await PlatformBridge.channel.invokeListMethod<dynamic>(
        'getDailyUsage',
        {'days': days},
      );
      if (raw == null) return const [];
      return raw
          .whereType<Map<dynamic, dynamic>>()
          .map((item) => UsageDaily.fromJson(Map<String, dynamic>.from(item)))
          .where((u) => u.dateKey.isNotEmpty && u.packageName.isNotEmpty)
          .toList();
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }

  Future<ForegroundAppSnapshot?> getForegroundApp() async {
    if (kIsWeb) return null;
    try {
      final raw = await PlatformBridge.channel
          .invokeMapMethod<dynamic, dynamic>('getForegroundApp');
      if (raw == null) return null;
      final pkg = raw['packageName'] as String? ?? '';
      if (pkg.isEmpty) return null;
      return ForegroundAppSnapshot(
        packageName: pkg,
        name: raw['name'] as String? ?? pkg,
        title: raw['title'] as String? ?? '',
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
