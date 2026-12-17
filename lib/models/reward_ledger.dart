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
    this.streakStartedDateKey,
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
  final String? streakStartedDateKey;
}

/// Monthly streak recovery wallet:
/// - 1 free pass gifted each month
/// - Hold at most 2 passes concurrently
/// - Buy extra pass: 500 pts (first buy of month) or 1000 pts
/// - Auto emergency buy when missing without a pass: +50% (750 or 1500 pts)
/// - At most 3 recoveries allowed per calendar month
class StreakWallet {
  const StreakWallet({
    required this.monthKey,
    this.savedPasses = 1,
    this.recoveriesUsedThisMonth = 0,
    this.purchasesThisMonth = 0,
    this.lastAutoRecoveryNote,
  });

  static const int maxSavedPasses = 2;
  static const int maxMonthlyRecoveries = 3;
  static const int firstBuyPrice = 500;
  static const int regularBuyPrice = 1000;
  static const int firstEmergencyPrice = 750;
  static const int regularEmergencyPrice = 1500;

  final String monthKey; // YYYY-MM
  final int savedPasses; // 0..2
  final int recoveriesUsedThisMonth; // 0..3
  final int purchasesThisMonth;
  final String? lastAutoRecoveryNote;

  int get nextBuyPrice =>
      purchasesThisMonth == 0 ? firstBuyPrice : regularBuyPrice;

  int get nextEmergencyPrice =>
      purchasesThisMonth == 0 ? firstEmergencyPrice : regularEmergencyPrice;

  bool get canBuyPass => savedPasses < maxSavedPasses;

  int get remainingRecoveriesThisMonth =>
      (maxMonthlyRecoveries - recoveriesUsedThisMonth)
          .clamp(0, maxMonthlyRecoveries);

  StreakWallet copyWith({
    String? monthKey,
    int? savedPasses,
    int? recoveriesUsedThisMonth,
    int? purchasesThisMonth,
    String? lastAutoRecoveryNote,
    bool clearNote = false,
  }) =>
      StreakWallet(
        monthKey: monthKey ?? this.monthKey,
        savedPasses: savedPasses ?? this.savedPasses,
        recoveriesUsedThisMonth:
            recoveriesUsedThisMonth ?? this.recoveriesUsedThisMonth,
        purchasesThisMonth: purchasesThisMonth ?? this.purchasesThisMonth,
        lastAutoRecoveryNote: clearNote
            ? null
            : (lastAutoRecoveryNote ?? this.lastAutoRecoveryNote),
      );

  factory StreakWallet.fromJson(Map<String, dynamic> json) => StreakWallet(
        monthKey: json['monthKey'] as String? ?? '',
        savedPasses: ((json['savedPasses'] as num?)?.toInt() ?? 1)
            .clamp(0, maxSavedPasses),
        recoveriesUsedThisMonth:
            ((json['recoveriesUsedThisMonth'] as num?)?.toInt() ?? 0)
                .clamp(0, maxMonthlyRecoveries),
        purchasesThisMonth: (json['purchasesThisMonth'] as num?)?.toInt() ?? 0,
        lastAutoRecoveryNote: json['lastAutoRecoveryNote'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'monthKey': monthKey,
        'savedPasses': savedPasses,
        'recoveriesUsedThisMonth': recoveriesUsedThisMonth,
        'purchasesThisMonth': purchasesThisMonth,
        if (lastAutoRecoveryNote != null)
          'lastAutoRecoveryNote': lastAutoRecoveryNote,
      };
}
