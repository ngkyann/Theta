import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../domain/analytics_engine.dart';
import '../domain/date_utils.dart';
import '../models/learning_goal.dart';
import '../state/theta_controller.dart';
import '../theme/app_theme.dart';
import 'usage_permission_guide_screen.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({
    super.key,
    required this.controller,
    required this.onNavigateTab,
    required this.onOpenFocus,
    required this.onOpenCoach,
  });

  final ThetaController controller;
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onOpenFocus;
  final VoidCallback onOpenCoach;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final now = DateTime.now();
    final report = controller.analytics;

    final liveStudyMins = (controller.todayStudyTotalSeconds / 60).round();
    final entMins = report.todayEntertainmentMinutes;
    final phoneUsageMins =
        math.max(report.todayTotalPhoneMinutes, entMins) + liveStudyMins;

    final elapsedTodayMins = now.hour * 60 + now.minute;
    final idleMins =
        (elapsedTodayMins - phoneUsageMins).clamp(0, 24 * 60);

    final scheduledToday =
        controller.goals.where((g) => g.isScheduledFor(now)).toList();
    final completedIds = controller.todayProgress.completedGoalIds.toSet();

    return RefreshIndicator(
      onRefresh: () => controller.refreshPlatformState(reloadApps: false),
      child: ResponsiveContainer(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
          children: [
            // Hero Card: Today's phone usage + 3 columns
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: p.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'SỬ DỤNG ĐIỆN THOẠI HÔM NAY',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: p.textSecondary,
                          ),
                        ),
                      ),
                      if (controller.isBackgroundMonitorActive)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: p.emeraldSoftBg,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: p.emerald,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Đang theo dõi',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: p.emerald,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    ThetaDateUtils.formatMinutes(phoneUsageMins),
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                      height: 1.05,
                      color: p.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _ThreeColMetric(
                          label: 'Giải trí',
                          value: ThetaDateUtils.formatMinutes(entMins),
                          color: p.amber,
                        ),
                      ),
                      Expanded(
                        child: _ThreeColMetric(
                          label: 'Học tập',
                          value: ThetaDateUtils.formatMinutes(liveStudyMins),
                          color: p.emerald,
                        ),
                      ),
                      Expanded(
                        child: _ThreeColMetric(
                          label: 'Giờ trống',
                          value: ThetaDateUtils.formatMinutes(idleMins),
                          color: p.sky,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (controller.capabilities.isAndroid && !controller.usageGranted) ...[
              const SizedBox(height: 12),
              Material(
                color: p.amberSoftBg,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            UsagePermissionGuideScreen(controller: controller),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.security_update_warning_rounded,
                          color: p.amber,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Bật quyền Usage Access để đo thời lượng trên Android',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: p.amber),
                      ],
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 14),

            // Quick Today's Goals
            Container(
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
                      const Expanded(
                        child: Text(
                          'Mục tiêu hôm nay',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => onNavigateTab(2),
                        child: Text(
                          scheduledToday.isEmpty ? 'Tạo mới' : 'Quản lý',
                        ),
                      ),
                    ],
                  ),
                  if (scheduledToday.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        'Chưa có mục tiêu hôm nay. Hoàn thành 1 mục tiêu để giữ chuỗi.',
                        style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                      ),
                    )
                  else
                    ...scheduledToday.take(4).map((goal) {
                      final isDone = completedIds.contains(goal.id);
                      return _QuickGoalRow(
                        goal: goal,
                        isDone: isDone,
                        onTap: () => onNavigateTab(2),
                        onComplete: isDone
                            ? null
                            : () async {
                                final pts = await controller
                                    .markGoalCompletedToday(goal);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      pts > 0
                                          ? 'Hoàn thành "${goal.title}" (+$pts điểm)!'
                                          : 'Đã hoàn thành "${goal.title}" hôm nay!',
                                    ),
                                  ),
                                );
                              },
                      );
                    }),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Quick 7-day Stats Bar Chart
            Material(
              color: p.surface,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                onTap: () => onNavigateTab(4),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Sơ đồ thống kê 7 ngày',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          _LegendDot(color: p.emerald, label: 'Học'),
                          const SizedBox(width: 10),
                          _LegendDot(color: p.amber, label: 'Giải trí'),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _HomeMiniBarChart(days: report.last7Days),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThreeColMetric extends StatelessWidget {
  const _ThreeColMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: p.textSecondary),
        ),
      ],
    );
  }
}

class _QuickGoalRow extends StatelessWidget {
  const _QuickGoalRow({
    required this.goal,
    required this.isDone,
    required this.onTap,
    required this.onComplete,
  });

  final LearningGoal goal;
  final bool isDone;
  final VoidCallback onTap;
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            GestureDetector(
              onTap: onComplete,
              child: Icon(
                isDone
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 22,
                color: isDone ? p.emerald : p.textSecondary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    goal.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      decoration: isDone ? TextDecoration.lineThrough : null,
                      color: isDone ? p.textSecondary : p.textPrimary,
                    ),
                  ),
                  Text(
                    '${goal.subject} · ${goal.targetMinutes} phút',
                    style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                  ),
                ],
              ),
            ),
            if (goal.preferredTime != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  goal.preferredTime!,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11.5, color: context.palette.textSecondary),
          ),
        ],
      );
}

class _HomeMiniBarChart extends StatelessWidget {
  const _HomeMiniBarChart({required this.days});
  final List<DailyStatPoint> days;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (days.isEmpty) return const SizedBox.shrink();

    var maxVal = 30;
    for (final d in days) {
      maxVal = math.max(maxVal, math.max(d.studyMinutes, d.entertainmentMinutes));
    }

    return SizedBox(
      height: 118,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: days.map((d) {
          final sRatio = d.studyMinutes / maxVal;
          final eRatio = d.entertainmentMinutes / maxVal;
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _MiniBar(ratio: sRatio, color: p.emerald),
                      const SizedBox(width: 3),
                      _MiniBar(ratio: eRatio, color: p.amber),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  d.label,
                  style: TextStyle(fontSize: 11, color: p.textSecondary),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _MiniBar extends StatelessWidget {
  const _MiniBar({required this.ratio, required this.color});
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
        heightFactor: ratio <= 0 ? 0.05 : ratio.clamp(0.08, 1.0),
        alignment: Alignment.bottomCenter,
        child: Container(
          width: 8,
          decoration: BoxDecoration(
            color: ratio <= 0 ? context.palette.surfaceElevated : color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      );
}
