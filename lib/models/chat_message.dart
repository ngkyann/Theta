import 'learning_goal.dart';

/// Suggested learning goal proposed by MindFlow AI / Focus Coach (requires user confirmation).
class SuggestedGoalAction {
  const SuggestedGoalAction({
    required this.title,
    required this.subject,
    required this.targetMinutes,
    this.preferredTime,
    this.steps = const [],
    this.applied = false,
  });

  final String title;
  final String subject;
  final int targetMinutes;
  final String? preferredTime;
  final List<LearningStep> steps;
  final bool applied;

  SuggestedGoalAction copyWith({bool? applied}) => SuggestedGoalAction(
        title: title,
        subject: subject,
        targetMinutes: targetMinutes,
        preferredTime: preferredTime,
        steps: steps,
        applied: applied ?? this.applied,
      );

  factory SuggestedGoalAction.fromJson(Map<String, dynamic> json) {
    final rawSteps = json['steps'];
    return SuggestedGoalAction(
      title: json['title'] as String? ?? 'Mục tiêu học tập',
      subject: json['subject'] as String? ?? 'Tự học',
      targetMinutes: (json['targetMinutes'] as num?)?.toInt() ?? 25,
      preferredTime: json['preferredTime'] as String?,
      steps: rawSteps is List
          ? rawSteps
              .whereType<Map<String, dynamic>>()
              .map(LearningStep.fromJson)
              .toList()
          : const [],
      applied: json['applied'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'subject': subject,
        'targetMinutes': targetMinutes,
        if (preferredTime != null) 'preferredTime': preferredTime,
        if (steps.isNotEmpty) 'steps': steps.map((s) => s.toJson()).toList(),
        'applied': applied,
      };
}

/// Message in the local Focus Coach / MindFlow AI chat conversation.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.createdAt,
    this.suggestedGoal,
    this.modelUsed,
  });

  final String id;
  final bool isUser;
  final String text;
  final DateTime createdAt;
  final SuggestedGoalAction? suggestedGoal;
  final String? modelUsed;

  ChatMessage copyWith({SuggestedGoalAction? suggestedGoal}) => ChatMessage(
        id: id,
        isUser: isUser,
        text: text,
        createdAt: createdAt,
        suggestedGoal: suggestedGoal ?? this.suggestedGoal,
        modelUsed: modelUsed,
      );

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'] as String? ?? '',
        isUser: json['isUser'] as bool? ?? false,
        text: json['text'] as String? ?? '',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        suggestedGoal: json['suggestedGoal'] is Map<String, dynamic>
            ? SuggestedGoalAction.fromJson(
                json['suggestedGoal'] as Map<String, dynamic>)
            : null,
        modelUsed: json['modelUsed'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'isUser': isUser,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
        if (suggestedGoal != null) 'suggestedGoal': suggestedGoal!.toJson(),
        if (modelUsed != null) 'modelUsed': modelUsed,
      };
}

/// User settings stored locally in Theta.
class UserSettings {
  const UserSettings({
    this.dailyStreakMinMinutes = 15,
    this.defaultConversionRatio = 0.25,
    this.breakRemindersEnabled = true,
    this.breakIntervalMinutes = 25,
    this.aiConsentGranted = false,
    this.backendProxyUrl = '',
    this.byokApiKey = '',
    this.themeMode = 'system',
    this.backgroundMonitorEnabled = true,
  });

  final int dailyStreakMinMinutes;
  final double defaultConversionRatio;
  final bool breakRemindersEnabled;
  final int breakIntervalMinutes;
  final bool aiConsentGranted;
  final String backendProxyUrl;
  final String byokApiKey;
  /// 'system', 'light', or 'dark'.
  final String themeMode;
  final bool backgroundMonitorEnabled;

  UserSettings copyWith({
    int? dailyStreakMinMinutes,
    double? defaultConversionRatio,
    bool? breakRemindersEnabled,
    int? breakIntervalMinutes,
    bool? aiConsentGranted,
    String? backendProxyUrl,
    String? byokApiKey,
    String? themeMode,
    bool? backgroundMonitorEnabled,
  }) =>
      UserSettings(
        dailyStreakMinMinutes:
            dailyStreakMinMinutes ?? this.dailyStreakMinMinutes,
        defaultConversionRatio:
            defaultConversionRatio ?? this.defaultConversionRatio,
        breakRemindersEnabled:
            breakRemindersEnabled ?? this.breakRemindersEnabled,
        breakIntervalMinutes: breakIntervalMinutes ?? this.breakIntervalMinutes,
        aiConsentGranted: aiConsentGranted ?? this.aiConsentGranted,
        backendProxyUrl: backendProxyUrl ?? this.backendProxyUrl,
        byokApiKey: byokApiKey ?? this.byokApiKey,
        themeMode: themeMode ?? this.themeMode,
        backgroundMonitorEnabled:
            backgroundMonitorEnabled ?? this.backgroundMonitorEnabled,
      );

  factory UserSettings.fromJson(Map<String, dynamic> json) => UserSettings(
        dailyStreakMinMinutes:
            (json['dailyStreakMinMinutes'] as num?)?.toInt() ?? 15,
        defaultConversionRatio:
            (json['defaultConversionRatio'] as num?)?.toDouble() ?? 0.25,
        breakRemindersEnabled: json['breakRemindersEnabled'] as bool? ?? true,
        breakIntervalMinutes:
            (json['breakIntervalMinutes'] as num?)?.toInt() ?? 25,
        aiConsentGranted: json['aiConsentGranted'] as bool? ?? false,
        backendProxyUrl: json['backendProxyUrl'] as String? ?? '',
        byokApiKey: json['byokApiKey'] as String? ?? '',
        themeMode: json['themeMode'] as String? ?? 'system',
        backgroundMonitorEnabled:
            json['backgroundMonitorEnabled'] as bool? ?? true,
      );

  Map<String, dynamic> toJson() => {
        'dailyStreakMinMinutes': dailyStreakMinMinutes,
        'defaultConversionRatio': defaultConversionRatio,
        'breakRemindersEnabled': breakRemindersEnabled,
        'breakIntervalMinutes': breakIntervalMinutes,
        'aiConsentGranted': aiConsentGranted,
        'backendProxyUrl': backendProxyUrl,
        'byokApiKey': byokApiKey,
        'themeMode': themeMode,
        'backgroundMonitorEnabled': backgroundMonitorEnabled,
      };
}
