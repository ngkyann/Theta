/// Daily study and streak progress record for one local calendar date.
class DailyProgress {
  const DailyProgress({
    required this.dateKey,
    required this.studyMinutes,
    required this.minTargetMinutes,
    required this.goalMet,
    this.completedGoalIds = const [],
    this.streakRecovered = false,
    this.streakSnapshot = 0,
  });

  final String dateKey; // YYYY-MM-DD in local timezone
  final int studyMinutes;
  final int minTargetMinutes;
  final bool goalMet;
  final List<String> completedGoalIds;
  final bool streakRecovered;
  final int streakSnapshot;

  bool get countsForStreak => goalMet || streakRecovered;

  DailyProgress copyWith({
    int? studyMinutes,
    int? minTargetMinutes,
    bool? goalMet,
    List<String>? completedGoalIds,
    bool? streakRecovered,
    int? streakSnapshot,
  }) =>
      DailyProgress(
        dateKey: dateKey,
        studyMinutes: studyMinutes ?? this.studyMinutes,
        minTargetMinutes: minTargetMinutes ?? this.minTargetMinutes,
        goalMet: goalMet ?? this.goalMet,
        completedGoalIds: completedGoalIds ?? this.completedGoalIds,
        streakRecovered: streakRecovered ?? this.streakRecovered,
        streakSnapshot: streakSnapshot ?? this.streakSnapshot,
      );

  factory DailyProgress.fromJson(Map<String, dynamic> json) {
    final rawIds = json['completedGoalIds'];
    return DailyProgress(
      dateKey: json['dateKey'] as String? ?? '',
      studyMinutes: (json['studyMinutes'] as num?)?.toInt() ?? 0,
      minTargetMinutes: (json['minTargetMinutes'] as num?)?.toInt() ?? 15,
      goalMet: json['goalMet'] as bool? ?? false,
      completedGoalIds:
          rawIds is List ? rawIds.map((e) => e.toString()).toList() : const [],
      streakRecovered: json['streakRecovered'] as bool? ?? false,
      streakSnapshot: (json['streakSnapshot'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'studyMinutes': studyMinutes,
        'minTargetMinutes': minTargetMinutes,
        'goalMet': goalMet,
        'completedGoalIds': completedGoalIds,
        'streakRecovered': streakRecovered,
        'streakSnapshot': streakSnapshot,
      };
}
