import 'package:flutter/material.dart';

import '../domain/date_utils.dart';
import '../domain/rewards_domain.dart';
import '../models/reward_ledger.dart';
import '../state/theta_controller.dart';
import '../theme/app_theme.dart';

class AchievementsTab extends StatelessWidget {
  const AchievementsTab({super.key, required this.controller});

  final ThetaController controller;

  Future<void> _confirmRecovery(BuildContext context) async {
    final streak = controller.streak;
    final cost = streak.recoveryCost;
    if (!streak.canRecover || cost == null) return;

    final balance = controller.pointBalance;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận khôi phục chuỗi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bạn đã bỏ lỡ ${streak.missedDays} ngày liên tiếp sau chuỗi ${streak.recoverableStreak} ngày.',
            ),
            const SizedBox(height: 10),
            Text(
              '• Phí khôi phục: $cost điểm\n'
              '• Số dư hiện tại: $balance điểm\n'
              '• Sau giao dịch: ${balance - cost} điểm',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            Text(
              'Theta không bao giờ tự trừ điểm. Bạn chỉ trả điểm khi xác nhận khôi phục.',
              style: TextStyle(
                fontSize: 12.5,
                color: ctx.palette.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Để sau'),
          ),
          FilledButton(
            onPressed: balance >= cost ? () => Navigator.pop(ctx, true) : null,
            child: Text('Khôi phục (-$cost điểm)'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final res = await controller.confirmRecoverStreak();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res.message)),
    );
  }

  void _showPricingSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        final p = ctx.palette;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bảng điểm khôi phục chuỗi (tùy chọn)',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                '100 điểm/ngày cơ bản cộng phụ phí 10 điểm mỗi bậc sau ngày đầu. Điểm chỉ kiếm được từ học tập, không mua bằng tiền.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              for (var d = 1; d <= 6; d++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('$d ngày bỏ lỡ liên tiếp'),
                      Text(
                        '${RewardsDomain.recoveryCost(d)} điểm',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: p.amber,
                        ),
                      ),
                    ],
                  ),
                ),
              const Divider(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Từ 7 ngày trở lên'),
                  Text(
                    'Không thể khôi phục',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final streak = controller.streak;
    final balance = controller.pointBalance;
    final earnedToday = controller.earnedPointsToday;
    final untilMidnight = ThetaDateUtils.timeUntilMidnight(DateTime.now());
    final hoursLeft = untilMidnight.inHours;
    final minsLeft = untilMidnight.inMinutes % 60;
    final todayProg = controller.todayProgress;

    return ResponsiveContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // Streak Summary Card
          Container(
            padding: const EdgeInsets.all(18),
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
                    Icon(
                      Icons.local_fire_department_rounded,
                      color: p.amber,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Chuỗi ${streak.currentStreak} ngày',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Xem bảng khôi phục',
                      onPressed: () => _showPricingSheet(context),
                      icon: const Icon(Icons.info_outline_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  streak.todayCompleted
                      ? 'Hôm nay đã đạt mốc tối thiểu (${todayProg.studyMinutes}/${todayProg.minTargetMinutes} phút).'
                      : 'Cần ${todayProg.minTargetMinutes} phút học hôm nay để giữ nhịp (đã học ${todayProg.studyMinutes}p).',
                  style: TextStyle(
                    fontSize: 13,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                _SevenDayStreakStrip(
                  progressMap: controller.dailyProgress,
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _MiniPill(
                      label: 'Kỷ lục: ${streak.longestStreak} ngày',
                      color: p.emerald,
                    ),
                    _MiniPill(
                      label: 'Chốt ngày 00:00 (còn ${hoursLeft}g ${minsLeft}p)',
                      color: p.textSecondary,
                    ),
                  ],
                ),
                if (streak.canRecover) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.amberSoftBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.amber.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bạn có thể khôi phục chuỗi ${streak.recoverableStreak} ngày (${streak.missedDays} ngày bỏ lỡ)',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Phí khôi phục: ${streak.recoveryCost} điểm. Hoặc bạn có thể bắt đầu chuỗi mới hoàn toàn miễn phí.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: p.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        FilledButton(
                          onPressed: () => _confirmRecovery(context),
                          child: Text('Khôi phục (${streak.recoveryCost} điểm)'),
                        ),
                      ],
                    ),
                  ),
                ] else if (streak.missedDays >= 7 &&
                    streak.recoverableStreak > 0) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Chuỗi trước đó đã cách từ 7 ngày trở lên nên không thể khôi phục. Hãy bắt đầu một hành trình mới nhẹ nhàng hôm nay!',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Reward Balance & Daily Cap Card
          Container(
            padding: const EdgeInsets.all(18),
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
                        'Điểm thưởng',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '$balance điểm',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: p.emerald,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Giới hạn nhận từ phiên học & mục tiêu hôm nay: $earnedToday / ${RewardsDomain.dailyEarnCap} điểm',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (earnedToday / RewardsDomain.dailyEarnCap)
                        .clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: p.surfaceElevated,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          const Text(
            'Huy hiệu cá nhân',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: RewardsDomain.definitions.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.25,
            ),
            itemBuilder: (context, index) {
              final def = RewardsDomain.definitions[index];
              final state = controller.achievements[def.id];
              final unlocked = state?.unlocked == true;
              final prog = state?.progress ?? 0;
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: unlocked ? p.emerald.withValues(alpha: 0.65) : p.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          def.icon,
                          size: 22,
                          color: unlocked ? p.emerald : p.textMuted,
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: unlocked ? p.emeraldSoftBg : p.surfaceElevated,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '+${def.bonusPoints}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: unlocked ? p.emerald : p.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      def.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Text(
                        def.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (prog / def.targetValue).clamp(0.0, 1.0),
                        minHeight: 4,
                        backgroundColor: p.surfaceElevated,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 18),
          const Text(
            'Lịch sử điểm (Ledger)',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.border),
            ),
            child: controller.ledger.isEmpty
                ? Text(
                    'Chưa có giao dịch điểm nào.',
                    style: TextStyle(
                      fontSize: 13,
                      color: p.textSecondary,
                    ),
                  )
                : Column(
                    children: controller.ledger
                        .take(15)
                        .map((tx) => _LedgerRow(tx: tx))
                        .toList(),
                  ),
          ),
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

class _MiniPill extends StatelessWidget {
  const _MiniPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: context.palette.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      );
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({required this.tx});
  final RewardTransaction tx;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final positive = tx.delta >= 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            positive ? Icons.add_circle_outline : Icons.remove_circle_outline,
            size: 18,
            color: positive ? p.emerald : p.amber,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.reason,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                Text(
                  '${tx.dateKey} · ${tx.type.label}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            positive ? '+${tx.delta}' : '${tx.delta}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: positive ? p.emerald : p.amber,
            ),
          ),
        ],
      ),
    );
  }
}
