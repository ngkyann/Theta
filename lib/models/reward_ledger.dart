/// Type of point transaction in the reward ledger.
enum RewardTransactionType {
  earnSession('Phiên học tập'),
  earnGoal('Hoàn thành mục tiêu'),
  earnAchievement('Mở khóa thành tích'),
  spendRecovery('Khôi phục chuỗi');

  const RewardTransactionType(this.label);
  final String label;

  static RewardTransactionType fromKey(String? key) =>
      RewardTransactionType.values.firstWhere(
        (t) => t.name == key,
        orElse: () => RewardTransactionType.earnSession,
      );
}

/// Immutable ledger entry. Balance is derived by summing all entries.
class RewardTransaction {
  const RewardTransaction({
    required this.id,
    required this.dateKey,
    required this.type,
    required this.delta,
    required this.reason,
    required this.createdAt,
  });

  final String id;
  final String dateKey; // YYYY-MM-DD
  final RewardTransactionType type;
  final int delta; // Positive = earned, Negative = spent
  final String reason;
  final DateTime createdAt;

  factory RewardTransaction.fromJson(Map<String, dynamic> json) =>
      RewardTransaction(
        id: json['id'] as String? ?? '',
        dateKey: json['dateKey'] as String? ?? '',
        type: RewardTransactionType.fromKey(json['type'] as String?),
        delta: (json['delta'] as num?)?.toInt() ?? 0,
        reason: json['reason'] as String? ?? '',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateKey': dateKey,
        'type': type.name,
        'delta': delta,
        'reason': reason,
        'createdAt': createdAt.toIso8601String(),
      };
}

/// Summary of the user's current streak and whether recovery is available.
class StreakSummary {
  const StreakSummary({
    required this.currentStreak,
    required this.longestStreak,
    required this.todayCompleted,
    required this.missedDays,
    required this.recoverableStreak,
    required this.recoveryCost,
    required this.canRecover,
    required this.lastCompletedDateKey,
    required this.missedDateKeys,
  });

  final int currentStreak;
  final int longestStreak;
  final bool todayCompleted;
  final int missedDays;
  final int recoverableStreak;
  final int? recoveryCost;
  final bool canRecover;
  final String? lastCompletedDateKey;
  final List<String> missedDateKeys;
}
