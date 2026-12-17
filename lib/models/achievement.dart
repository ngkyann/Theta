import 'package:flutter/material.dart';

/// Static definition of a private personal milestone badge.
class AchievementDefinition {
  const AchievementDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.targetValue,
    required this.bonusPoints,
    this.isHidden = false,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final int targetValue;
  final int bonusPoints;
  final bool isHidden;
}

/// Persisted unlock state and progress for an achievement.
class AchievementState {
  const AchievementState({
    required this.id,
    required this.progress,
    required this.unlocked,
    this.unlockedAt,
  });

  final String id;
  final int progress;
  final bool unlocked;
  final DateTime? unlockedAt;

  factory AchievementState.fromJson(Map<String, dynamic> json) =>
      AchievementState(
        id: json['id'] as String? ?? '',
        progress: (json['progress'] as num?)?.toInt() ?? 0,
        unlocked: json['unlocked'] as bool? ?? false,
        unlockedAt: DateTime.tryParse(json['unlockedAt'] as String? ?? ''),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'progress': progress,
        'unlocked': unlocked,
        if (unlockedAt != null) 'unlockedAt': unlockedAt!.toIso8601String(),
      };
}
