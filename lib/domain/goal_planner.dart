import '../models/learning_goal.dart';

/// Explainable goal proposal generated from entertainment baseline.
class GoalProposal {
  const GoalProposal({
    required this.baselineMinutes,
    required this.conversionRatio,
    required this.proposedStudyMinutes,
    required this.usedFallbackBaseline,
    required this.explanation,
  });

  final int baselineMinutes;
  final double conversionRatio;
  final int proposedStudyMinutes;
  final bool usedFallbackBaseline;
  final String explanation;

  LearningGoal toGoal({
    required String id,
    required DateTime now,
    String title = 'Học tập chuyển đổi từ giải trí',
    String subject = 'Kỹ năng & Kiến thức',
    List<int> scheduleDays = const [1, 2, 3, 4, 5, 6, 7],
    String? preferredTime,
    List<LearningStep> steps = const [],
  }) =>
      LearningGoal(
        id: id,
        title: title,
        subject: subject,
        targetMinutes: proposedStudyMinutes,
        scheduleDays: scheduleDays,
        source: GoalSource.autoSuggested,
        status: GoalStatus.active,
        createdAt: now,
        preferredTime: preferredTime,
        conversionRatio: conversionRatio,
        steps: steps,
      );
}

/// Generates transparent, user-approved learning goal suggestions and 5-minute micro-task plans.
class GoalPlanner {
  const GoalPlanner();

  /// Builds a goal suggestion from [baselineEntertainmentMinutes] and [conversionRatio].
  /// Never persists or applies the goal automatically.
  GoalProposal proposeFromBaseline({
    required int baselineEntertainmentMinutes,
    required double conversionRatio,
    int activeDaysCount = 0,
  }) {
    final safeRatio = conversionRatio.clamp(0.10, 0.80);
    final pct = (safeRatio * 100).round();

    final usedFallback = baselineEntertainmentMinutes <= 0;
    final effectiveBaseline = usedFallback ? 60 : baselineEntertainmentMinutes;
    final rawMinutes = (effectiveBaseline * safeRatio).round();
    final roundedMinutes = _roundFriendlyMinutes(rawMinutes).clamp(10, 180);

    final explanation = usedFallback
        ? 'Chưa có đủ dữ liệu giải trí gần đây, nên Theta tạm ước tính mốc nhẹ $effectiveBaseline phút/ngày và đề xuất $pct% ($roundedMinutes phút học/ngày). Bạn có thể tự chỉnh trước khi lưu.'
        : 'Trung bình giải trí ($activeDaysCount ngày có dữ liệu): $effectiveBaseline phút/ngày. Chuyển $pct% thời gian đó sẽ thành $roundedMinutes phút học tập có chủ đích mỗi ngày.';

    return GoalProposal(
      baselineMinutes: effectiveBaseline,
      conversionRatio: safeRatio,
      proposedStudyMinutes: roundedMinutes,
      usedFallbackBaseline: usedFallback,
      explanation: explanation,
    );
  }

  /// Splits [totalMinutes] into alternating Study - Break - Study blocks
  /// according to [ratioParts] (each unit = 10% of [totalMinutes], summing to 10).
  /// For example `[4, 2, 4]` on 50m -> Học 20p -> Nghỉ 10p -> Học 20p.
  List<LearningStep> generateRatioPlan({
    required String topic,
    required String subject,
    required int totalMinutes,
    List<int> ratioParts = const [4, 2, 4],
    int startHour = 19,
    int startMinute = 0,
    String idPrefix = 'ratio',
  }) {
    final safeTotal = totalMinutes.clamp(10, 240);
    final validParts = ratioParts.where((p) => p > 0).toList();
    final parts = validParts.isEmpty ? const [4, 2, 4] : validParts;
    final partSum = parts.fold<int>(0, (sum, p) => sum + p).clamp(1, 100);

    final steps = <LearningStep>[];
    var cursorMinutes = startHour * 60 + startMinute;
    var allocated = 0;
    var studyPartNum = 0;

    for (var i = 0; i < parts.length; i++) {
      final isBreak = i.isOdd; // 0: Học, 1: Nghỉ, 2: Học, ...
      final isLast = i == parts.length - 1;
      final duration = isLast
          ? (safeTotal - allocated).clamp(1, safeTotal)
          : ((safeTotal * parts[i]) / partSum).round().clamp(1, safeTotal - (parts.length - 1 - i));
      allocated += duration;

      final rangeStart = _formatClock(cursorMinutes);
      cursorMinutes += duration;
      final rangeEnd = _formatClock(cursorMinutes);

      String title;
      if (isBreak) {
        title = 'Nghỉ giải lao ($duration phút)';
      } else {
        studyPartNum++;
        final cleanTopic = topic.trim().isEmpty ? subject : topic.trim();
        title = parts.length == 1
            ? '$cleanTopic ($duration phút)'
            : 'Học phần $studyPartNum · $cleanTopic ($duration phút)';
      }

      steps.add(
        LearningStep(
          id: '${idPrefix}_${i + 1}',
          index: i + 1,
          timeRange: '$rangeStart–$rangeEnd',
          title: title,
          durationMinutes: duration,
          points: isBreak ? 0 : (duration * 2).clamp(10, 200),
          isBreak: isBreak,
        ),
      );
    }
    return steps;
  }

  /// Splits [totalMinutes] into 5-minute micro-tasks (+10 điểm each) with a 5-minute
  /// mid-session break (`Nghỉ ngắn`) when [totalMinutes] >= 35.
  List<LearningStep> generateMicroPlan({
    required String topic,
    required String subject,
    required int totalMinutes,
    int startHour = 19,
    int startMinute = 0,
    String idPrefix = 'step',
  }) {
    final safeTotal = totalMinutes.clamp(5, 180);
    final slotCount = (safeTotal / 5).ceil().clamp(1, 36);
    final includeBreak = slotCount >= 7; // >= 35 mins gets a break slot right in the middle
    final breakIndex = includeBreak ? (slotCount ~/ 2) : -1;

    final templates = _stepTemplatesFor(topic: topic, subject: subject);
    final steps = <LearningStep>[];
    var cursorMinutes = startHour * 60 + startMinute;
    var templateCursor = 0;

    for (var i = 0; i < slotCount; i++) {
      final isBreak = i == breakIndex;
      final duration = (i == slotCount - 1 && safeTotal % 5 != 0)
          ? (safeTotal % 5)
          : 5;
      final rangeStart = _formatClock(cursorMinutes);
      cursorMinutes += duration;
      final rangeEnd = _formatClock(cursorMinutes);

      String stepTitle;
      if (isBreak) {
        stepTitle = 'Nghỉ ngắn';
      } else {
        stepTitle = templates[templateCursor % templates.length];
        if (templateCursor >= templates.length) {
          stepTitle = '$stepTitle (phần ${templateCursor - templates.length + 2})';
        }
        templateCursor++;
      }

      steps.add(
        LearningStep(
          id: '${idPrefix}_${i + 1}',
          index: i + 1,
          timeRange: '$rangeStart–$rangeEnd',
          title: stepTitle,
          durationMinutes: duration,
          points: isBreak ? 0 : 10,
          isBreak: isBreak,
        ),
      );
    }
    return steps;
  }

  List<String> _stepTemplatesFor({
    required String topic,
    required String subject,
  }) {
    final cleanTopic = topic.trim().isEmpty ? 'nội dung trọng tâm' : topic.trim();
    final lower = '$topic $subject'.toLowerCase();
    if (lower.contains('nguyên hàm')) {
      return const [
        'Tìm hiểu khái niệm nguyên hàm',
        'Ghi nhớ công thức cơ bản',
        'Trả lời 2 câu hỏi nhận biết',
        'Tìm hiểu tính chất nguyên hàm',
        'Làm bài tập áp dụng tính chất',
        'Nhận diện dạng bài cơ bản',
        'Tìm hiểu phương pháp giải bài tập',
        'Thực hành một bài tập',
        'Làm bài tập vận dụng',
        'Kiểm tra kiến thức đã học',
        'Tổng kết và củng cố',
      ];
    }
    return [
      'Xem tổng quan mục tiêu $cleanTopic',
      'Đọc khái niệm cốt lõi của $cleanTopic',
      'Ghi chú ý chính & công thức quan trọng',
      'Trả lời nhanh 2 câu hỏi kiểm tra hiểu bài',
      'Làm ví dụ mẫu đầu tiên',
      'Tự giải bài tập thực hành cơ bản',
      'Soát lỗi và ghi nhớ mẹo làm nhanh',
      'Thực hành bài tập nâng mức vừa',
      'Ôn lại điểm dễ nhầm lẫn',
      'Hệ thống hóa sơ đồ tóm tắt',
      'Tổng kết và tự đánh giá sau phiên',
    ];
  }

  String _formatClock(int totalMinutes) {
    final wrapped = totalMinutes % (24 * 60);
    final hh = (wrapped ~/ 60).toString().padLeft(2, '0');
    final mm = (wrapped % 60).toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  int _roundFriendlyMinutes(int minutes) {
    if (minutes <= 15) return minutes;
    return ((minutes + 2) ~/ 5) * 5;
  }
}
