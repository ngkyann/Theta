import 'package:flutter/material.dart';

import '../domain/date_utils.dart';
import '../domain/rewards_domain.dart';
import '../state/theta_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/streak_sheet.dart';

class AchievementsTab extends StatelessWidget {
  const AchievementsTab({super.key, required this.controller});

  final ThetaController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final streak = controller.streak;
    final starterDefs =
        RewardsDomain.definitions.where((d) => !d.isHidden).toList();
    final hiddenDefs =
        RewardsDomain.definitions.where((d) => d.isHidden).toList();
    final unlockedHidden = hiddenDefs
        .where((d) => controller.achievements[d.id]?.unlocked == true)
        .toList();

    return ResponsiveContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
        children: [
          // Compact Streak banner linking to full Streak menu
          Material(
            color: p.surface,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: () => showStreakSheet(context, controller),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.local_fire_department_rounded,
                          color: p.amber,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Chuỗi ${streak.currentStreak} ngày',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          'Kỷ lục ${streak.longestStreak} ngày',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.emerald,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: p.textSecondary,
                          size: 18,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      streak.todayCompleted
                          ? 'Hôm nay đã hoàn thành mục tiêu giữ chuỗi.'
                          : 'Hoàn thành 1 mục tiêu hôm nay để kéo dài chuỗi.',
                      style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    _SevenDayStreakStrip(progressMap: controller.dailyProgress),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 18),
          const Text(
            'Thành tích cơ bản',
            style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Hoàn thành các bước dưới đây để làm quen với Theta.',
            style: TextStyle(fontSize: 12.5, color: p.textSecondary),
          ),
          const SizedBox(height: 10),
          ...starterDefs.map((def) {
            final state = controller.achievements[def.id];
            final unlocked = state?.unlocked == true;
            final prog = state?.progress ?? 0;
            final ratio = def.targetValue > 0
                ? (prog / def.targetValue).clamp(0.0, 1.0)
                : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: unlocked
                        ? p.emerald.withValues(alpha: 0.6)
                        : p.border,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: unlocked ? p.emeraldSoftBg : p.surfaceElevated,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        def.icon,
                        size: 20,
                        color: unlocked ? p.emerald : p.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  def.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              Text(
                                unlocked ? 'Hoàn thành' : '+${def.bonusPoints}đ',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: unlocked ? p.emerald : p.amber,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            def.description,
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: unlocked ? 1.0 : ratio,
                              minHeight: 5,
                              color: p.emerald,
                              backgroundColor: p.surfaceElevated,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Icon(Icons.lock_outline_rounded, size: 18, color: p.sky),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Thành tựu ẩn đã mở: ${unlockedHidden.length} / ${hiddenDefs.length}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (unlockedHidden.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...unlockedHidden.map(
              (def) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.amber.withValues(alpha: 0.55)),
                  ),
                  child: Row(
                    children: [
                      Icon(def.icon, color: p.amber, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              def.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              def.description,
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '+${def.bonusPoints}đ',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: p.amber,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SevenDayStreakStrip extends StatelessWidget {
  const _SevenDayStreakStrip({required this.progressMap});

  final Map<String, dynamic> progressMap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final today = ThetaDateUtils.dateOnly(DateTime.now());
    final days = List.generate(
      7,
      (i) => today.subtract(Duration(days: 6 - i)),
    );

    return Row(
      children: days.map((d) {
        final key = ThetaDateUtils.toDateKey(d);
        final prog = progressMap[key];
        final isToday = d.year == today.year &&
            d.month == today.month &&
            d.day == today.day;
        final met = prog?.goalMet == true;
        final recovered = !met && prog?.streakRecovered == true;

        Color fill = p.surfaceElevated;
        Color border = p.border;
        Widget icon = Text(
          '${d.day}',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: isToday ? p.textPrimary : p.textMuted,
          ),
        );

        if (met) {
          fill = p.emeraldSoftBg;
          border = p.emerald.withValues(alpha: 0.7);
          icon = Icon(Icons.check_rounded, size: 16, color: p.emerald);
        } else if (recovered) {
          fill = p.amberSoftBg;
          border = p.amber.withValues(alpha: 0.7);
          icon = Icon(Icons.refresh_rounded, size: 15, color: p.amber);
        } else if (isToday) {
          border = p.emerald.withValues(alpha: 0.45);
        }

        return Expanded(
          child: Column(
            children: [
              Text(
                ThetaDateUtils.shortWeekdayLabel(d),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                  color: isToday ? p.textPrimary : p.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: fill,
                  shape: BoxShape.circle,
                  border: Border.all(color: border),
                ),
                child: icon,
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
