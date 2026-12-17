/// Origin of a learning goal.
enum GoalSource {
  manual('Thủ công'),
  autoSuggested('Đề xuất tự động');

  const GoalSource(this.label);
  final String label;

  static GoalSource fromKey(String? key) =>
      key == 'autoSuggested' ? GoalSource.autoSuggested : GoalSource.manual;
}

/// Lifecycle status of a learning goal.
enum GoalStatus {
  active('Đang áp dụng'),
  paused('Tạm dừng'),
  archived('Đã lưu trữ');

  const GoalStatus(this.label);
  final String label;

  static GoalStatus fromKey(String? key) => GoalStatus.values.firstWhere(
        (s) => s.name == key,
        orElse: () => GoalStatus.active,
      );
}

/// User-defined checkable sub-task inside a learning goal.
class LearningSubTask {
  const LearningSubTask({
    required this.id,
    required this.title,
    this.completed = false,
  });

  final String id;
  final String title;
  final bool completed;

  LearningSubTask copyWith({String? title, bool? completed}) =>
      LearningSubTask(
        id: id,
        title: title ?? this.title,
        completed: completed ?? this.completed,
      );

  factory LearningSubTask.fromJson(Map<String, dynamic> json) =>
      LearningSubTask(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        completed: json['completed'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'completed': completed,
      };
}

/// A 5-minute (or ratio-based) study or break block inside a learning goal plan.
class LearningStep {
  const LearningStep({
    required this.id,
    required this.index,
    required this.timeRange,
    required this.title,
    this.durationMinutes = 5,
    this.points = 10,
    this.isBreak = false,
    this.completed = false,
  });

  final String id;
  final int index;
  final String timeRange;
  final String title;
  final int durationMinutes;
  final int points;
  final bool isBreak;
  final bool completed;

  LearningStep copyWith({
    String? timeRange,
    String? title,
    int? durationMinutes,
    int? points,
    bool? isBreak,
    bool? completed,
  }) =>
      LearningStep(
        id: id,
        index: index,
        timeRange: timeRange ?? this.timeRange,
        title: title ?? this.title,
        durationMinutes: durationMinutes ?? this.durationMinutes,
        points: points ?? this.points,
        isBreak: isBreak ?? this.isBreak,
        completed: completed ?? this.completed,
      );

  factory LearningStep.fromJson(Map<String, dynamic> json) => LearningStep(
        id: json['id'] as String? ?? '',
        index: (json['index'] as num?)?.toInt() ?? 1,
        timeRange: json['timeRange'] as String? ?? '',
        title: json['title'] as String? ?? 'Nhiệm vụ học tập',
        durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 5,
        points: (json['points'] as num?)?.toInt() ?? 10,
        isBreak: json['isBreak'] as bool? ?? false,
        completed: json['completed'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'index': index,
        'timeRange': timeRange,
        'title': title,
        'durationMinutes': durationMinutes,
        'points': points,
        'isBreak': isBreak,
        'completed': completed,
      };
}

/// A user-approved learning goal (either manual or accepted from auto-conversion).
class LearningGoal {
  const LearningGoal({
    required this.id,
    required this.title,
    required this.subject,
    required this.targetMinutes,
    required this.scheduleDays,
    required this.source,
    required this.status,
    required this.createdAt,
    this.preferredTime,
    this.conversionRatio,
    this.steps = const [],
    this.subTasks = const [],
    this.ratioPattern = '4/2/4',
  });

  final String id;
  final String title;
  final String subject;
  final int targetMinutes;
  /// ISO weekday numbers: 1 = Monday .. 7 = Sunday.
  final List<int> scheduleDays;
  final GoalSource source;
  final GoalStatus status;
  final DateTime createdAt;
  final String? preferredTime; // Optional HH:mm study time
  final double? conversionRatio;
  final List<LearningStep> steps;
  final List<LearningSubTask> subTasks;
  final String ratioPattern;

  bool isScheduledFor(DateTime date) =>
      status == GoalStatus.active && scheduleDays.contains(date.weekday);

  int get completedStudyStepsCount =>
      steps.where((s) => !s.isBreak && s.completed).length;

  int get totalStudyStepsCount => steps.where((s) => !s.isBreak).length;

  int get completedAllStepsCount => steps.where((s) => s.completed).length;

  int get completedSubTasksCount => subTasks.where((t) => t.completed).length;

  LearningGoal copyWith({
    String? title,
    String? subject,
    int? targetMinutes,
    List<int>? scheduleDays,
    GoalSource? source,
    GoalStatus? status,
    String? preferredTime,
    bool clearPreferredTime = false,
    double? conversionRatio,
    List<LearningStep>? steps,
    List<LearningSubTask>? subTasks,
    String? ratioPattern,
  }) =>
      LearningGoal(
        id: id,
        title: title ?? this.title,
        subject: subject ?? this.subject,
        targetMinutes: targetMinutes ?? this.targetMinutes,
        scheduleDays: scheduleDays ?? this.scheduleDays,
        source: source ?? this.source,
        status: status ?? this.status,
        createdAt: createdAt,
        preferredTime:
            clearPreferredTime ? null : (preferredTime ?? this.preferredTime),
        conversionRatio: conversionRatio ?? this.conversionRatio,
        steps: steps ?? this.steps,
        subTasks: subTasks ?? this.subTasks,
        ratioPattern: ratioPattern ?? this.ratioPattern,
      );

  factory LearningGoal.fromJson(Map<String, dynamic> json) {
    final rawDays = json['scheduleDays'];
    final days = rawDays is List
        ? rawDays.map((e) => (e as num).toInt()).toList()
        : <int>[1, 2, 3, 4, 5, 6, 7];
    final rawSteps = json['steps'];
    final steps = rawSteps is List
        ? rawSteps
            .whereType<Map<String, dynamic>>()
            .map(LearningStep.fromJson)
            .toList()
        : const <LearningStep>[];
    final rawSubTasks = json['subTasks'];
    final subTasks = rawSubTasks is List
        ? rawSubTasks
            .whereType<Map<String, dynamic>>()
            .map(LearningSubTask.fromJson)
            .toList()
        : const <LearningSubTask>[];
    return LearningGoal(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Mục tiêu học tập',
      subject: json['subject'] as String? ?? 'Tự học',
      targetMinutes: (json['targetMinutes'] as num?)?.toInt() ?? 30,
      scheduleDays: days.isEmpty ? [1, 2, 3, 4, 5, 6, 7] : days,
      source: GoalSource.fromKey(json['source'] as String?),
      status: GoalStatus.fromKey(json['status'] as String?),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      preferredTime: json['preferredTime'] as String?,
      conversionRatio: (json['conversionRatio'] as num?)?.toDouble(),
      steps: steps,
      subTasks: subTasks,
      ratioPattern: json['ratioPattern'] as String? ?? '4/2/4',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subject': subject,
        'targetMinutes': targetMinutes,
        'scheduleDays': scheduleDays,
        'source': source.name,
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
        if (preferredTime != null) 'preferredTime': preferredTime,
        if (conversionRatio != null) 'conversionRatio': conversionRatio,
        if (steps.isNotEmpty) 'steps': steps.map((s) => s.toJson()).toList(),
        if (subTasks.isNotEmpty)
          'subTasks': subTasks.map((t) => t.toJson()).toList(),
        'ratioPattern': ratioPattern,
      };
}
