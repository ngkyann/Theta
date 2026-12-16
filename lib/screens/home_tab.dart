import 'package:flutter/material.dart';

import '../domain/date_utils.dart';
import '../state/theta_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/mindflow_cards.dart';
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
    final tasks = controller.todayTaskCounts;
    final studyHms = ThetaDateUtils.formatHms(controller.todayStudyTotalSeconds);
    final points = controller.pointBalance;
    final streakDays = controller.streak.currentStreak;
    final activeDraft = controller.activeDraft;
    final report = controller.analytics;

    final habitSubtitle = report.todayEntertainmentMinutes > 0
        ? 'Hôm nay ${ThetaDateUtils.formatMinutes(report.todayEntertainmentMinutes)}'
        : 'Theo dõi video ngắn';

    String focusSubtitle = 'Đồng hồ học tập';
    if (activeDraft != null) {
      final elapsed = activeDraft.elapsedSecondsAt(DateTime.now());
      final shownSeconds = activeDraft.countdownMode
          ? (activeDraft.targetMinutes * 60 - elapsed)
              .clamp(0, activeDraft.targetMinutes * 60)
          : elapsed;
      focusSubtitle =
          '${activeDraft.isPaused ? 'Tạm dừng' : 'Đang chạy'} · ${ThetaDateUtils.formatHms(shownSeconds)}';
    }

    final isBrandNew = controller.goals.isEmpty &&
        controller.sessions.isEmpty &&
        controller.usageRecords.isEmpty;

    final streakTargetSeconds = controller.settings.dailyStreakMinMinutes * 60;
    final studyProgressRatio = streakTargetSeconds > 0
        ? (controller.todayStudyTotalSeconds / streakTargetSeconds).clamp(0.0, 1.0)
        : 0.0;

    Widget? contextualBanner;
    if (controller.capabilities.isAndroid && !controller.usageGranted) {
      contextualBanner = _AndroidPermissionBanner(
        onOpenGuide: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  UsagePermissionGuideScreen(controller: controller),
            ),
          );
        },
      );
    } else if (controller.streak.canRecover) {
      contextualBanner = _StreakRecoverBanner(
        recoverableStreak: controller.streak.recoverableStreak,
        missedDays: controller.streak.missedDays,
        cost: controller.streak.recoveryCost ?? 0,
        onTap: () => onNavigateTab(3),
      );
    } else if (!isBrandNew && report.peakHour != null) {
      contextualBanner = MindFlowPeakCard(
        peakHour: report.peakHour!,
        onCreatePlan: () => onNavigateTab(2),
      );
    }

    return RefreshIndicator(
      onRefresh: controller.refreshPlatformState,
      child: ResponsiveContainer(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            // Hero overview card (clean visual focus, no cluttered buttons)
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
                          'TỔNG QUAN HÔM NAY',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: p.textSecondary,
                          ),
                        ),
                      ),
                      if (activeDraft != null ||
                          controller.isBackgroundMonitorActive) ...[
                        const SizedBox(width: 8),
                        _StatusBadge(
                          label: activeDraft != null
                              ? 'Đang học'
                              : 'Đang theo dõi',
                          color: p.emerald,
                          bgColor: p.emeraldSoftBg,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    studyHms,
                    style: TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      height: 1.05,
                      color: p.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Thời gian học tập',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: p.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Mục tiêu ${controller.settings.dailyStreakMinMinutes}p/ngày',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: p.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: studyProgressRatio,
                      minHeight: 5,
                      color: p.emerald,
                      backgroundColor: p.surfaceElevated,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroMetric(
                          value: '${tasks.completed}/${tasks.total}',
                          label: 'Nhiệm vụ',
                          valueColor: p.emerald,
                        ),
                      ),
                      Expanded(
                        child: _HeroMetric(
                          value: '$points',
                          label: 'Điểm thưởng',
                          valueColor: p.textPrimary,
                        ),
                      ),
                      Expanded(
                        child: _HeroMetric(
                          value: '$streakDays ngày',
                          label: 'Chuỗi duy trì',
                          valueColor: p.amber,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (contextualBanner != null) ...[
              const SizedBox(height: 12),
              contextualBanner,
            ],

            const SizedBox(height: 12),

            // 2x2 Feature Grid with clean tinted icon badges
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _FeatureTile(
                      icon: Icons.smartphone_rounded,
                      iconColor: p.sky,
                      iconBg: p.skySoftBg,
                      title: 'Thói quen',
                      subtitle: habitSubtitle,
                      onTap: () => onNavigateTab(1),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FeatureTile(
                      icon: Icons.track_changes_rounded,
                      iconColor: p.emerald,
                      iconBg: p.emeraldSoftBg,
                      title: 'Mục tiêu',
                      subtitle: controller.activeGoals.isEmpty
                          ? 'Kế hoạch học tập'
                          : '${controller.activeGoals.length} kế hoạch',
                      onTap: () => onNavigateTab(2),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _FeatureTile(
                      icon: Icons.timer_outlined,
                      iconColor: p.emerald,
                      iconBg: p.emeraldSoftBg,
                      title: 'Tập trung',
                      subtitle: focusSubtitle,
                      highlight: activeDraft != null,
                      onTap: onOpenFocus,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FeatureTile(
                      icon: Icons.emoji_events_outlined,
                      iconColor: p.amber,
                      iconBg: p.amberSoftBg,
                      title: 'Thành tích',
                      subtitle: 'Điểm và huy hiệu',
                      onTap: () => onNavigateTab(3),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Full-width Progress Stats card
            _WideActionCard(
              icon: Icons.insights_rounded,
              iconColor: p.sky,
              iconBg: p.skySoftBg,
              title: 'Thống kê tiến độ',
              subtitle: 'Biểu đồ 7 ngày & khung giờ cao điểm',
              onTap: () => onNavigateTab(4),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.label,
    required this.color,
    required this.bgColor,
  });

  final String label;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      );
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.value,
    required this.label,
    required this.valueColor,
  });

  final String value;
  final String label;
  final Color valueColor;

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
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: valueColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: p.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.highlight = false,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: highlight ? p.emerald.withValues(alpha: 0.7) : p.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  color: highlight ? p.emerald : p.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WideActionCard extends StatelessWidget {
  const _WideActionCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 21, color: iconColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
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

class _AndroidPermissionBanner extends StatelessWidget {
  const _AndroidPermissionBanner({required this.onOpenGuide});

  final VoidCallback onOpenGuide;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.amberSoftBg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpenGuide,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.amber.withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              Icon(Icons.security_update_warning_rounded, color: p.amber),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cần bật quyền Usage Access',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Xem hướng dẫn bật quyền 3 bước',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.amber),
            ],
          ),
        ),
      ),
    );
  }
}

class _StreakRecoverBanner extends StatelessWidget {
  const _StreakRecoverBanner({
    required this.recoverableStreak,
    required this.missedDays,
    required this.cost,
    required this.onTap,
  });

  final int recoverableStreak;
  final int missedDays;
  final int cost;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.amberSoftBg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.amber.withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              Icon(Icons.local_fire_department_outlined, color: p.amber),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Bạn đã lỡ $missedDays ngày. Có thể khôi phục chuỗi $recoverableStreak ngày với $cost điểm hoặc bắt đầu chuỗi mới.',
                  style: TextStyle(fontSize: 12.5, color: p.textPrimary),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.amber),
            ],
          ),
        ),
      ),
    );
  }
}
