import 'package:flutter/material.dart';

import '../models/learning_goal.dart';
import '../theme/app_theme.dart';

/// Displays a structured 5-minute micro-task plan matching Light & Dark themes.
class MicroPlanCard extends StatelessWidget {
  const MicroPlanCard({
    super.key,
    required this.subject,
    required this.topic,
    required this.totalMinutes,
    required this.steps,
    this.onStepTap,
    this.trailingAction,
    this.footer,
  });

  final String subject;
  final String topic;
  final int totalMinutes;
  final List<LearningStep> steps;
  final ValueChanged<LearningStep>? onStepTap;
  final Widget? trailingAction;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final startClock =
        steps.isNotEmpty ? steps.first.timeRange.split('–').first : '19:00';
    final endClock =
        steps.isNotEmpty ? steps.last.timeRange.split('–').last : '20:00';
    final doneCount = steps.where((s) => s.completed).length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'KẾ HOẠCH HỌC ${subject.toUpperCase()}',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: p.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: p.emeraldSoftBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$totalMinutes phút',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: p.emerald,
                  ),
                ),
              ),
              if (trailingAction != null) trailingAction!,
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Chủ đề: $topic · $startClock–$endClock',
            style: TextStyle(
              fontSize: 13,
              color: p.textSecondary,
            ),
          ),
          if (doneCount > 0) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: doneCount / steps.length,
                minHeight: 5,
                color: p.emerald,
                backgroundColor: p.surfaceElevated,
              ),
            ),
          ],
          const SizedBox(height: 12),
          ...List.generate(steps.length, (i) {
            final step = steps[i];
            final isLast = i == steps.length - 1;
            return Column(
              children: [
                _MicroStepRow(
                  step: step,
                  onTap: onStepTap == null ? null : () => onStepTap!(step),
                ),
                if (!isLast) Divider(height: 12, color: p.border.withValues(alpha: 0.55)),
              ],
            );
          }),
          if (footer != null) ...[
            const SizedBox(height: 14),
            footer!,
          ],
        ],
      ),
    );
  }
}

class _MicroStepRow extends StatelessWidget {
  const _MicroStepRow({
    required this.step,
    this.onTap,
  });

  final LearningStep step;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final completed = step.completed;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: completed ? p.emeraldSoftBg : p.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: completed ? p.emerald.withValues(alpha: 0.7) : p.border,
                ),
              ),
              child: completed
                  ? Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: p.emerald,
                    )
                  : Text(
                      '${step.index}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: p.textSecondary,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.timeRange,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: p.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    step.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: completed ? p.textSecondary : p.textPrimary,
                      decoration: completed
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (step.isBreak)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.border),
                ),
                child: Text(
                  completed ? 'Đã nghỉ' : 'Giải lao',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: completed ? p.emerald : p.textSecondary,
                  ),
                ),
              )
            else
              Text(
                completed ? '✓ +${step.points}' : '+${step.points} điểm',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: completed ? p.textSecondary : p.emerald,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Stage 4 celebration dialog shown immediately when a micro-task completes.
Future<void> showInstantRewardDialog(
  BuildContext context, {
  required int pointsAwarded,
  required int completedSteps,
  required int totalSteps,
  required bool isBreak,
}) =>
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final p = ctx.palette;
        return Dialog(
          backgroundColor: p.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: p.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isBreak
                      ? Icons.coffee_outlined
                      : Icons.emoji_events_outlined,
                  size: 36,
                  color: p.amber,
                ),
                const SizedBox(height: 12),
                Text(
                  isBreak
                      ? 'Bạn đã hoàn thành giải lao!'
                      : 'Bạn đã hoàn thành nhiệm vụ!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                  ),
                ),
                if (!isBreak) ...[
                  const SizedBox(height: 8),
                  Text(
                    '+$pointsAwarded điểm',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: p.emerald,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  'Đã hoàn thành $completedSteps/$totalSteps chặng học tập.',
                  style: TextStyle(
                    fontSize: 13,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: totalSteps > 0
                        ? (completedSteps / totalSteps).clamp(0.0, 1.0)
                        : 1.0,
                    minHeight: 8,
                    color: p.emerald,
                    backgroundColor: p.surfaceElevated,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '"Bạn đã tiến thêm một bước trong mục tiêu hôm nay!"',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: const Text('Tiếp tục'),
                ),
              ],
            ),
          ),
        );
      },
    );

/// Stage 5 end-of-plan summary report matching `Báo cáo từ MindFlow AI`.
Future<void> showPlanSummaryDialog(
  BuildContext context, {
  required String subject,
  required int completedStudyTasks,
  required int totalStudyTasks,
  required int studyMinutes,
  required int breakMinutes,
  required int totalPoints,
}) =>
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final p = ctx.palette;
        return Dialog(
          backgroundColor: p.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: p.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tổng kết buổi học',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                _SummaryBullet(
                  'Số nhiệm vụ hoàn thành: $completedStudyTasks/$totalStudyTasks nhiệm vụ học tập.',
                ),
                _SummaryBullet('Thời gian học tập: $studyMinutes phút.'),
                _SummaryBullet('Thời gian nghỉ: $breakMinutes phút.'),
                _SummaryBullet('Điểm thưởng nhận được: $totalPoints điểm.'),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.surfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.smart_toy_outlined,
                            size: 18,
                            color: p.emerald,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Báo cáo từ MindFlow AI',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '"Bạn đã hoàn thành mục tiêu học $subject hôm nay. Bạn đã chia nhỏ một nội dung khá dài thành nhiều nhiệm vụ và hoàn thành từng bước. Ngày mai, mình sẽ tiếp tục hỗ trợ bạn xây dựng kế hoạch phù hợp với tiến độ hiện tại."',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                  ),
                  child: const Text('Hoàn tất'),
                ),
              ],
            ),
          ),
        );
      },
    );

class _SummaryBullet extends StatelessWidget {
  const _SummaryBullet(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '•  ',
              style: TextStyle(
                color: context.palette.emerald,
                fontWeight: FontWeight.w800,
              ),
            ),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(fontSize: 13.5, height: 1.35),
              ),
            ),
          ],
        ),
      );
}

/// Stage 1 proactive peak-hour card (`MindFlow AI`).
class MindFlowPeakCard extends StatelessWidget {
  const MindFlowPeakCard({
    super.key,
    required this.peakHour,
    required this.onCreatePlan,
  });

  final int peakHour;
  final VoidCallback onCreatePlan;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final nextHour = (peakHour + 1) % 24;
    final fromLabel = '${peakHour}h';
    final toLabel = '${nextHour}h';

    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onCreatePlan,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: p.emeraldSoftBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.smart_toy_outlined,
                  size: 19,
                  color: p.emerald,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gợi ý giờ cao điểm ($fromLabel–$toLabel)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Thử đổi khung giờ giải trí $fromLabel–$toLabel thành một phiên học chia chặng 5 phút nhé.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Flow model card matching `Mô hình lý thuyết` screenshot (`Mục tiêu lớn` -> `Hoàn thành mục tiêu học tập`).
class MindFlowCycleCard extends StatelessWidget {
  const MindFlowCycleCard({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          _CycleBox(
            title: 'Mục tiêu lớn',
            subtitle: 'Đặt chủ đề & tổng thời gian học phù hợp',
            fill: p.cycleGoalBg,
            borderColor: p.cycleGoalBorder,
          ),
          const _CycleArrow(),
          _CycleBox(
            title: 'Chia nhỏ mục tiêu',
            subtitle: 'Nhiều nhiệm vụ 5 phút dễ bắt đầu',
            fill: p.cycleGoalBg,
            borderColor: p.cycleGoalBorder,
          ),
          const _CycleArrow(),
          _CycleBox(
            title: 'Hoàn thành từng nhiệm vụ',
            subtitle: 'Nhận phản hồi và điểm thưởng tức thì',
            fill: p.cycleStepBg,
            borderColor: p.cycleStepBorder,
          ),
          const _CycleArrow(),
          _CycleBox(
            title: 'Duy trì động lực',
            subtitle: 'Tiếp tục thực hiện nhiệm vụ tiếp theo',
            fill: p.cycleStepBg,
            borderColor: p.cycleStepBorder,
          ),
          const _CycleArrow(),
          _CycleBox(
            title: 'Hoàn thành mục tiêu học tập',
            subtitle: 'Hình thành thói quen học tập tích cực',
            fill: p.cycleDoneBg,
            borderColor: p.cycleDoneBorder,
          ),
        ],
      ),
    );
  }
}

class _CycleBox extends StatelessWidget {
  const _CycleBox({
    required this.title,
    required this.subtitle,
    required this.fill,
    required this.borderColor,
  });

  final String title;
  final String subtitle;
  final Color fill;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CycleArrow extends StatelessWidget {
  const _CycleArrow();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Icon(
          Icons.arrow_downward_rounded,
          size: 16,
          color: context.palette.textMuted,
        ),
      );
}
