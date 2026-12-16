import 'package:flutter/material.dart';

/// Categories for tracked entertainment or distraction apps.
enum AppCategory {
  shortVideo('Video ngắn', Icons.smart_display_rounded),
  social('Mạng xã hội', Icons.forum_outlined),
  video('Video & Giải trí', Icons.ondemand_video_rounded),
  games('Trò chơi', Icons.sports_esports_outlined),
  other('Khác', Icons.apps_rounded);

  const AppCategory(this.label, this.icon);
  final String label;
  final IconData icon;

  static AppCategory fromKey(String? key) => AppCategory.values.firstWhere(
        (c) => c.name == key,
        orElse: () => AppCategory.other,
      );

  /// Suggests a default category based on app name or package/process ID.
  static AppCategory suggestFor({
    required String name,
    required String packageName,
  }) {
    final combined = '${name.toLowerCase()} ${packageName.toLowerCase()}';
    if (_matchesAny(combined, ['tiktok', 'musically', 'shorts', 'reels', 'kwai', 'douyin'])) {
      return AppCategory.shortVideo;
    }
    if (_matchesAny(combined, ['facebook', 'instagram', 'threads', 'twitter', 'x.com', 'snapchat', 'reddit', 'zalo', 'messenger', 'discord'])) {
      return AppCategory.social;
    }
    if (_matchesAny(combined, ['youtube', 'netflix', 'twitch', 'bilibili', 'fptplay', 'vieon', 'spotify', 'disney'])) {
      return AppCategory.video;
    }
    if (_matchesAny(combined, ['game', 'steam', 'epicgames', 'riot', 'valorant', 'league', 'garena', 'pubg', 'roblox', 'minecraft', 'genshin', 'mihoyo', 'lienquan'])) {
      return AppCategory.games;
    }
    return AppCategory.other;
  }

  static bool _matchesAny(String source, List<String> needles) {
    for (final needle in needles) {
      if (source.contains(needle)) return true;
    }
    return false;
  }
}

/// Reminder mode for an app limit rule (kept compatible with Android native service).
enum AppRuleMode {
  untilTime(1, 'Đến giờ'),
  dailyDuration(2, 'Theo thời lượng');

  const AppRuleMode(this.code, this.label);
  final int code;
  final String label;

  static AppRuleMode fromCode(int? code) =>
      code == 2 ? AppRuleMode.dailyDuration : AppRuleMode.untilTime;
}

/// Per-app limit rule persisted for reminders and Android foreground monitoring.
class AppLimitRule {
  const AppLimitRule({
    required this.mode,
    required this.value,
  });

  final AppRuleMode mode;
  final String value; // HH:mm

  factory AppLimitRule.fromJson(Map<String, dynamic> json) => AppLimitRule(
        mode: AppRuleMode.fromCode(json['mode'] as int?),
        value: json['value'] as String? ?? '22:00',
      );

  Map<String, dynamic> toJson({
    required String name,
    required String packageName,
  }) =>
      {
        'name': name,
        'packageName': packageName,
        'mode': mode.code,
        'value': value,
      };
}

/// User-configured app tracked in Theta Habits.
class TrackedApp {
  const TrackedApp({
    required this.packageName,
    required this.displayName,
    required this.category,
    this.isTracked = true,
    this.isCustom = false,
    this.rule,
  });

  final String packageName;
  final String displayName;
  final AppCategory category;
  final bool isTracked;
  final bool isCustom;
  final AppLimitRule? rule;

  TrackedApp copyWith({
    String? displayName,
    AppCategory? category,
    bool? isTracked,
    bool? isCustom,
    AppLimitRule? rule,
    bool clearRule = false,
  }) =>
      TrackedApp(
        packageName: packageName,
        displayName: displayName ?? this.displayName,
        category: category ?? this.category,
        isTracked: isTracked ?? this.isTracked,
        isCustom: isCustom ?? this.isCustom,
        rule: clearRule ? null : (rule ?? this.rule),
      );

  factory TrackedApp.fromJson(Map<String, dynamic> json) {
    final hasRule = json['rule'] is Map<String, dynamic>;
    return TrackedApp(
      packageName: json['packageName'] as String? ?? '',
      displayName: json['displayName'] as String? ?? 'Ứng dụng',
      category: AppCategory.fromKey(json['category'] as String?),
      isTracked: json['isTracked'] as bool? ?? true,
      isCustom: json['isCustom'] as bool? ?? false,
      rule: hasRule
          ? AppLimitRule.fromJson(json['rule'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'packageName': packageName,
        'displayName': displayName,
        'category': category.name,
        'isTracked': isTracked,
        'isCustom': isCustom,
        if (rule != null)
          'rule': {
            'mode': rule!.mode.code,
            'value': rule!.value,
          },
      };
}
