import 'package:flutter/material.dart';

import '../domain/date_utils.dart';
import '../models/reward_ledger.dart';
import '../state/theta_controller.dart';
import '../theme/app_theme.dart';

Future<void> showStreakSheet(
  BuildContext context,
  ThetaController controller,
) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _StreakSheetBody(controller: controller),
    );

class _StreakSheetBody extends StatelessWidget {
  const _StreakSheetBody({required this.controller});

  final ThetaController controller;

  String _formatDateVi(String? dateKey) {
    if (dateKey == null || dateKey.isEmpty) return 'Chưa bắt đầu';
    final d = ThetaDateUtils.parseDateKey(dateKey);
    if (d == null) return dateKey;
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final p = context.palette;
          final streak = controller.streak;
          final wallet = controller.streakWallet;
          final balance = controller.pointBalance;
          final buyPrice = wallet.nextBuyPrice;
          final canBuy = wallet.canBuyPass && balance >= buyPrice;
          final canManualRecover = streak.currentStreak == 0 &&
              streak.missedDays > 0 &&
              streak.missedDays <= wallet.remainingRecoveriesThisMonth;

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: p.amberSoftBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.local_fire_department_rounded,
                          color: p.amber,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Chuỗi học tập',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Hoàn thành ít nhất 1 mục tiêu mỗi ngày (≥ 10p)',
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 3 streak metrics
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      children: [
                        _InfoRow(
                          label: 'Bắt đầu từ ngày',
                          value: _formatDateVi(streak.streakStartedDateKey),
                        ),
                        const Divider(height: 16),
                        _InfoRow(
                          label: 'Chuỗi hiện tại',
                          value: '${streak.currentStreak} ngày',
                          valueColor: p.amber,
                        ),
                        const Divider(height: 16),
                        _InfoRow(
                          label: 'Chuỗi cao nhất từng đạt',
                          value: '${streak.longestStreak} ngày',
                          valueColor: p.emerald,
                        ),
                      ],
                    ),
                  ),

                  if (wallet.lastAutoRecoveryNote != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.emeraldSoftBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: p.emerald.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.shield_rounded, color: p.emerald, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              wallet.lastAutoRecoveryNote!,
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Recovery Passes Section
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.shield_outlined, color: p.sky, size: 20),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Khôi phục chuỗi',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: p.skySoftBg,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                '${wallet.savedPasses}/${StreakWallet.maxSavedPasses} lượt',
                                style: TextStyle(
                                  color: p.sky,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '• Tặng sẵn 1 lượt mỗi tháng (tích tối đa 2 lượt).\n'
                          '• Đã dùng trong tháng: ${wallet.recoveriesUsedThisMonth}/${StreakWallet.maxMonthlyRecoveries} lần.\n'
                          '• Khi mất chuỗi nếu hết lượt giữ sẵn sẽ tự động mua khẩn cấp với giá +50% (${wallet.nextEmergencyPrice} điểm) nếu đủ điểm.',
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textSecondary,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.tonalIcon(
                            onPressed: canBuy
                                ? () async {
                                    final res = await controller
                                        .buyStreakRecoveryPass();
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(res.message)),
                                    );
                                  }
                                : null,
                            icon: const Icon(Icons.add_moderator_outlined,
                                size: 18),
                            label: Text(
                              !wallet.canBuyPass
                                  ? 'Đã đạt tối đa 2 lượt tích trữ'
                                  : wallet.purchasesThisMonth == 0
                                      ? 'Mua thêm lượt (ưu đãi $buyPrice điểm)'
                                      : 'Mua thêm lượt ($buyPrice điểm)',
                            ),
                          ),
                        ),
                        if (canManualRecover) ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () async {
                                final res =
                                    await controller.confirmRecoverStreak();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(res.message)),
                                );
                              },
                              icon: const Icon(Icons.restore_rounded, size: 18),
                              label: Text(
                                'Khôi phục ${streak.missedDays} ngày đã lỡ',
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 13, color: p.textSecondary),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: valueColor ?? p.textPrimary,
          ),
        ),
      ],
    );
  }
}
