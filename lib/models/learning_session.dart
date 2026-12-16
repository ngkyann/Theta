/// Completion state of a recorded learning session.
enum SessionStatus {
  completed('Hoàn thành'),
  interrupted('Tạm dừng / Gián đoạn'),
  cancelled('Đã hủy');

  const SessionStatus(this.label);
  final String label;

  static SessionStatus fromKey(String? key) => SessionStatus.values.firstWhere(
        (s) => s.name == key,
        orElse: () => SessionStatus.completed,
      );
}

/// A recorded focus/learning session.
class LearningSession {
  const LearningSession({
    required this.id,
    required this.goalId,
    required this.title,
    required this.startedAt,
    required this.endedAt,
    required this.validMinutes,
    required this.status,
    required this.dateKey,
  });

  final String id;
  final String? goalId;
  final String title;
  final DateTime startedAt;
  final DateTime endedAt;
  final int validMinutes;
  final SessionStatus status;
  final String dateKey; // YYYY-MM-DD in local timezone

  factory LearningSession.fromJson(Map<String, dynamic> json) => LearningSession(
        id: json['id'] as String? ?? '',
        goalId: json['goalId'] as String?,
        title: json['title'] as String? ?? 'Phiên tập trung',
        startedAt: DateTime.tryParse(json['startedAt'] as String? ?? '') ??
            DateTime.now(),
        endedAt: DateTime.tryParse(json['endedAt'] as String? ?? '') ??
            DateTime.now(),
        validMinutes: (json['validMinutes'] as num?)?.toInt() ?? 0,
        status: SessionStatus.fromKey(json['status'] as String?),
        dateKey: json['dateKey'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        if (goalId != null) 'goalId': goalId,
        'title': title,
        'startedAt': startedAt.toIso8601String(),
        'endedAt': endedAt.toIso8601String(),
        'validMinutes': validMinutes,
        'status': status.name,
        'dateKey': dateKey,
      };
}

/// Persisted state for an in-progress focus timer to survive restarts.
class ActiveSessionDraft {
  const ActiveSessionDraft({
    required this.sessionId,
    required this.title,
    required this.startedAt,
    required this.lastResumedAt,
    required this.accumulatedSeconds,
    required this.isPaused,
    required this.countdownMode,
    required this.targetMinutes,
    required this.breakIntervalMinutes,
    this.goalId,
  });

  final String sessionId;
  final String? goalId;
  final String title;
  final DateTime startedAt;
  final DateTime lastResumedAt;
  final int accumulatedSeconds;
  final bool isPaused;
  final bool countdownMode;
  final int targetMinutes;
  final int breakIntervalMinutes;

  int elapsedSecondsAt(DateTime now) {
    if (isPaused) return accumulatedSeconds;
    final delta = now.difference(lastResumedAt).inSeconds;
    return accumulatedSeconds + (delta < 0 ? 0 : delta);
  }

  ActiveSessionDraft copyWith({
    DateTime? lastResumedAt,
    int? accumulatedSeconds,
    bool? isPaused,
    bool? countdownMode,
    int? targetMinutes,
    int? breakIntervalMinutes,
  }) =>
      ActiveSessionDraft(
        sessionId: sessionId,
        goalId: goalId,
        title: title,
        startedAt: startedAt,
        lastResumedAt: lastResumedAt ?? this.lastResumedAt,
        accumulatedSeconds: accumulatedSeconds ?? this.accumulatedSeconds,
        isPaused: isPaused ?? this.isPaused,
        countdownMode: countdownMode ?? this.countdownMode,
        targetMinutes: targetMinutes ?? this.targetMinutes,
        breakIntervalMinutes: breakIntervalMinutes ?? this.breakIntervalMinutes,
      );

  factory ActiveSessionDraft.fromJson(Map<String, dynamic> json) =>
      ActiveSessionDraft(
        sessionId: json['sessionId'] as String? ?? '',
        goalId: json['goalId'] as String?,
        title: json['title'] as String? ?? 'Phiên tập trung',
        startedAt: DateTime.tryParse(json['startedAt'] as String? ?? '') ??
            DateTime.now(),
        lastResumedAt:
            DateTime.tryParse(json['lastResumedAt'] as String? ?? '') ??
                DateTime.now(),
        accumulatedSeconds: (json['accumulatedSeconds'] as num?)?.toInt() ?? 0,
        isPaused: json['isPaused'] as bool? ?? false,
        countdownMode: json['countdownMode'] as bool? ?? true,
        targetMinutes: (json['targetMinutes'] as num?)?.toInt() ?? 25,
        breakIntervalMinutes:
            (json['breakIntervalMinutes'] as num?)?.toInt() ?? 25,
      );

  Map<String, dynamic> toJson() => {
        'sessionId': sessionId,
        if (goalId != null) 'goalId': goalId,
        'title': title,
        'startedAt': startedAt.toIso8601String(),
        'lastResumedAt': lastResumedAt.toIso8601String(),
        'accumulatedSeconds': accumulatedSeconds,
        'isPaused': isPaused,
        'countdownMode': countdownMode,
        'targetMinutes': targetMinutes,
        'breakIntervalMinutes': breakIntervalMinutes,
      };
}
