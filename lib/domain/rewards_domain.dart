import 'package:flutter/material.dart';

import '../models/achievement.dart';
import '../models/daily_progress.dart';
import '../models/learning_goal.dart';
import '../models/learning_session.dart';
import '../models/reward_ledger.dart';
import '../models/tracked_app.dart';
import 'analytics_engine.dart';
import 'date_utils.dart';

/// Result of attempting to credit points into the reward ledger.
class LedgerMutationResult {
  const LedgerMutationResult({
    required this.ledger,
    required this.addedTransaction,
    required this.awardedPoints,
  });

  final List<RewardTransaction> ledger;
  final RewardTransaction? addedTransaction;
  final int awardedPoints;
}

/// Single source of truth for streak, reward ledger, recovery pricing, and achievements.
class RewardsDomain {
  const RewardsDomain();

  /// Daily earning cap for routine sessions and daily goals to keep points balanced.
  static const int dailyEarnCap = 200;
  static const int pointsPerStudyMinute = 2;
  static const int dailyGoalBonusPoints = 25;

  /// Exact streak recovery price table from KIEN_TRUC_VA_Y_TUONG.md:
  /// - 1 day: 100
  /// - 2 days: 220
  /// - 3 days: 350
  /// - 4 days: 490
  /// - 5 days: 640
  /// - 6 days: 800
  /// - >= 7 days: null (cannot recover)
  static int? recoveryCost(int missedDays) {
    if (missedDays < 1 || missedDays > 6) return null;
    final surchargeSteps = (missedDays * (missedDays + 1)) ~/ 2 - 1;
    return 100 * missedDays + 10 * surchargeSteps;
  }

  static int balanceFromLedger(List<RewardTransaction> ledger) =>
      ledger.fold<int>(0, (sum, tx) => sum + tx.delta);

  static int earnedTodayFromRoutine(
    List<RewardTransaction> ledger,
    String dateKey,
  ) =>
      ledger
          .where((tx) =>
              tx.dateKey == dateKey &&
              (tx.type == RewardTransactionType.earnSession ||
                  tx.type == RewardTransactionType.earnGoal) &&
              tx.delta > 0)
          .fold<int>(0, (sum, tx) => sum + tx.delta);

  /// Idempotently awards points for a routine study action respecting [dailyEarnCap].
  LedgerMutationResult awardRoutinePoints({
    required List<RewardTransaction> ledger,
    required String transactionId,
    required String dateKey,
    required RewardTransactionType type,
    required int requestedPoints,
    required String reason,
    required DateTime now,
  }) {
    if (requestedPoints <= 0 || ledger.any((t) => t.id == transactionId)) {
      return LedgerMutationResult(
        ledger: ledger,
        addedTransaction: null,
        awardedPoints: 0,
      );
    }

    final earnedToday = earnedTodayFromRoutine(ledger, dateKey);
    final remaining = (dailyEarnCap - earnedToday).clamp(0, dailyEarnCap);
    final granted = requestedPoints.clamp(0, remaining);
    if (granted <= 0) {
      return LedgerMutationResult(
        ledger: ledger,
        addedTransaction: null,
        awardedPoints: 0,
      );
    }

    final tx = RewardTransaction(
      id: transactionId,
      dateKey: dateKey,
      type: type,
      delta: granted,
      reason: reason,
      createdAt: now,
    );
    return LedgerMutationResult(
      ledger: [tx, ...ledger],
      addedTransaction: tx,
      awardedPoints: granted,
    );
  }

  /// Idempotently awards one-time achievement bonus points.
  LedgerMutationResult awardAchievementBonus({
    required List<RewardTransaction> ledger,
    required String achievementId,
    required int points,
    required String title,
    required DateTime now,
  }) {
    final txId = 'achievement_$achievementId';
    if (points <= 0 || ledger.any((t) => t.id == txId)) {
      return LedgerMutationResult(
        ledger: ledger,
        addedTransaction: null,
        awardedPoints: 0,
      );
    }
    final tx = RewardTransaction(
      id: txId,
      dateKey: ThetaDateUtils.toDateKey(now),
      type: RewardTransactionType.earnAchievement,
      delta: points,
      reason: 'Thành tích: $title',
      createdAt: now,
    );
    return LedgerMutationResult(
      ledger: [tx, ...ledger],
      addedTransaction: tx,
      awardedPoints: points,
    );
  }

  /// Computes current streak, longest streak, and streak recovery eligibility.
  StreakSummary summarizeStreak({
    required Map<String, DailyProgress> progressMap,
    required DateTime now,
  }) {
    final today = ThetaDateUtils.dateOnly(now);
    final todayKey = ThetaDateUtils.toDateKey(today);
    final todayCompleted = progressMap[todayKey]?.countsForStreak == true;

    final longest = _computeLongestStreak(progressMap);

    // Count consecutive active days ending today (if today done) or yesterday.
    var currentStreak = 0;
    var cursor = todayCompleted
        ? today
        : today.subtract(const Duration(days: 1));
    while (true) {
      final key = ThetaDateUtils.toDateKey(cursor);
      if (progressMap[key]?.countsForStreak == true) {
        currentStreak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    if (currentStreak > 0) {
      final lastDate = todayCompleted
          ? today
          : today.subtract(const Duration(days: 1));
      final lastKey = ThetaDateUtils.toDateKey(lastDate);
      final startKey = ThetaDateUtils.toDateKey(
        lastDate.subtract(Duration(days: currentStreak - 1)),
      );
      return StreakSummary(
        currentStreak: currentStreak,
        longestStreak: longest > currentStreak ? longest : currentStreak,
        todayCompleted: todayCompleted,
        missedDays: 0,
        recoverableStreak: 0,
        recoveryCost: null,
        canRecover: false,
        lastCompletedDateKey: lastKey,
        missedDateKeys: const [],
        streakStartedDateKey: startKey,
      );
    }

    // Streak is currently 0; inspect if a previous streak broke recently (< 7 missed days).
    final pastCompletedDates = progressMap.values
        .where((p) => p.countsForStreak)
        .map((p) => ThetaDateUtils.parseDateKey(p.dateKey))
        .whereType<DateTime>()
        .where((d) => d.isBefore(today))
        .toList()
      ..sort();

    if (pastCompletedDates.isEmpty) {
      return StreakSummary(
        currentStreak: 0,
        longestStreak: longest,
        todayCompleted: todayCompleted,
        missedDays: 0,
        recoverableStreak: 0,
        recoveryCost: null,
        canRecover: false,
        lastCompletedDateKey: null,
        missedDateKeys: const [],
      );
    }

    final lastDate = pastCompletedDates.last;
    final lastKey = ThetaDateUtils.toDateKey(lastDate);
    final gapDays = today.difference(lastDate).inDays;
    final missedDays = (gapDays - 1).clamp(0, 9999);
    final cost = recoveryCost(missedDays);

    var previousStreak = 0;
    var scan = lastDate;
    while (progressMap[ThetaDateUtils.toDateKey(scan)]?.countsForStreak == true) {
      previousStreak++;
      scan = scan.subtract(const Duration(days: 1));
    }

    final missedKeys = <String>[];
    if (missedDays >= 1 && missedDays <= 6) {
      for (var i = 1; i <= missedDays; i++) {
        missedKeys.add(ThetaDateUtils.toDateKey(lastDate.add(Duration(days: i))));
      }
    }

    return StreakSummary(
      currentStreak: 0,
      longestStreak: longest,
      todayCompleted: todayCompleted,
      missedDays: missedDays,
      recoverableStreak: previousStreak,
      recoveryCost: cost,
      canRecover: cost != null && previousStreak > 0,
      lastCompletedDateKey: lastKey,
      missedDateKeys: missedKeys,
      streakStartedDateKey: null,
    );
  }

  static String monthKeyOf(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  /// Grants +1 monthly free pass when entering a new calendar month (max 2 held).
  StreakWallet syncMonthlyGift(StreakWallet? existing, DateTime now) {
    final mKey = monthKeyOf(now);
    if (existing == null || existing.monthKey.isEmpty) {
      return StreakWallet(monthKey: mKey, savedPasses: 1);
    }
    if (existing.monthKey == mKey) return existing;
    return StreakWallet(
      monthKey: mKey,
      savedPasses:
          (existing.savedPasses + 1).clamp(0, StreakWallet.maxSavedPasses),
      recoveriesUsedThisMonth: 0,
      purchasesThisMonth: 0,
    );
  }

  /// Purchases +1 pass into [StreakWallet] (500 pts first buy of month, else 1000).
  ({
    bool success,
    String message,
    StreakWallet wallet,
    List<RewardTransaction> ledger,
  }) buyRecoveryPass({
    required StreakWallet wallet,
    required List<RewardTransaction> ledger,
    required DateTime now,
  }) {
    final synced = syncMonthlyGift(wallet, now);
    if (!synced.canBuyPass) {
      return (
        success: false,
        message: 'Chỉ có thể tích trữ tối đa ${StreakWallet.maxSavedPasses} lượt khôi phục.',
        wallet: synced,
        ledger: ledger,
      );
    }
    final price = synced.nextBuyPrice;
    final balance = balanceFromLedger(ledger);
    if (balance < price) {
      return (
        success: false,
        message: 'Cần $price điểm thưởng (hiện có $balance điểm).',
        wallet: synced,
        ledger: ledger,
      );
    }

    final tx = RewardTransaction(
      id: 'buy_pass_${now.microsecondsSinceEpoch}',
      dateKey: ThetaDateUtils.toDateKey(now),
      type: RewardTransactionType.spendRecovery,
      delta: -price,
      reason: 'Mua lượt khôi phục chuỗi',
      createdAt: now,
    );
    final updatedWallet = synced.copyWith(
      savedPasses: synced.savedPasses + 1,
      purchasesThisMonth: synced.purchasesThisMonth + 1,
      clearNote: true,
    );
    return (
      success: true,
      message: 'Đã mua 1 lượt khôi phục (-$price điểm).',
      wallet: updatedWallet,
      ledger: [tx, ...ledger],
    );
  }

  /// Applies monthly wallet recovery:
  /// - Uses held [StreakWallet.savedPasses] first
  /// - Otherwise auto-buys emergency pass at +50% (750 pts first buy/month, else 1500)
  /// - Capped at 3 recoveries per calendar month.
  ({
    bool recovered,
    String? message,
    StreakWallet wallet,
    List<RewardTransaction> ledger,
    Map<String, DailyProgress> progressMap,
  }) recoverWithWallet({
    required StreakWallet wallet,
    required List<RewardTransaction> ledger,
    required Map<String, DailyProgress> progressMap,
    required DateTime now,
  }) {
    final synced = syncMonthlyGift(wallet, now);
    final summary = summarizeStreak(progressMap: progressMap, now: now);
    if (summary.currentStreak > 0 || summary.missedDays <= 0) {
      return (
        recovered: false,
        message: null,
        wallet: synced,
        ledger: ledger,
        progressMap: progressMap,
      );
    }

    final missed = summary.missedDays;
    if (missed > synced.remainingRecoveriesThisMonth ||
        summary.missedDateKeys.length != missed) {
      return (
        recovered: false,
        message: null,
        wallet: synced,
        ledger: ledger,
        progressMap: progressMap,
      );
    }

    // Simulate cost & pass consumption for all missed days in this gap.
    var tempPasses = synced.savedPasses;
    var tempPurchases = synced.purchasesThisMonth;
    var totalEmergencyCost = 0;
    var passesConsumed = 0;
    var emergencyBuys = 0;

    for (var i = 0; i < missed; i++) {
      if (tempPasses > 0) {
        tempPasses--;
        passesConsumed++;
      } else {
        final price = tempPurchases == 0
            ? StreakWallet.firstEmergencyPrice
            : StreakWallet.regularEmergencyPrice;
        totalEmergencyCost += price;
        tempPurchases++;
        emergencyBuys++;
      }
    }

    final balance = balanceFromLedger(ledger);
    if (balance < totalEmergencyCost) {
      return (
        recovered: false,
        message:
            'Cần $totalEmergencyCost điểm để tự động mua khôi phục khẩn cấp (hiện có $balance điểm).',
        wallet: synced,
        ledger: ledger,
        progressMap: progressMap,
      );
    }

    final updatedProgress = Map<String, DailyProgress>.from(progressMap);
    for (final key in summary.missedDateKeys) {
      final existing = updatedProgress[key];
      updatedProgress[key] = existing != null
          ? existing.copyWith(streakRecovered: true)
          : DailyProgress(
              dateKey: key,
              studyMinutes: 0,
              minTargetMinutes: 10,
              goalMet: false,
              streakRecovered: true,
            );
    }

    var updatedLedger = List<RewardTransaction>.from(ledger);
    if (totalEmergencyCost > 0) {
      final txId =
          'auto_recover_${summary.lastCompletedDateKey}_${summary.missedDateKeys.last}';
      if (!updatedLedger.any((t) => t.id == txId)) {
        updatedLedger = [
          RewardTransaction(
            id: txId,
            dateKey: ThetaDateUtils.toDateKey(now),
            type: RewardTransactionType.spendRecovery,
            delta: -totalEmergencyCost,
            reason: 'Tự động khôi phục chuỗi khẩn cấp ($missed ngày)',
            createdAt: now,
          ),
          ...updatedLedger,
        ];
      }
    }

    final noteParts = <String>[
      if (passesConsumed > 0) 'đã dùng $passesConsumed lượt khôi phục',
      if (emergencyBuys > 0)
        'đã tự động mua khẩn cấp (-$totalEmergencyCost điểm)',
    ];
    final note =
        'Tự động giữ chuỗi ${summary.recoverableStreak} ngày: ${noteParts.join(', ')}.';

    final updatedWallet = synced.copyWith(
      savedPasses: tempPasses,
      recoveriesUsedThisMonth: synced.recoveriesUsedThisMonth + missed,
      purchasesThisMonth: tempPurchases,
      lastAutoRecoveryNote: note,
    );

    return (
      recovered: true,
      message: note,
      wallet: updatedWallet,
      ledger: updatedLedger,
      progressMap: updatedProgress,
    );
  }

  /// Executes a user-confirmed streak recovery transaction idempotently.
  ({
    bool success,
    String message,
    List<RewardTransaction> ledger,
    Map<String, DailyProgress> progressMap,
  }) recoverStreak({
    required List<RewardTransaction> ledger,
    required Map<String, DailyProgress> progressMap,
    required DateTime now,
    required int defaultMinTargetMinutes,
  }) {
    final summary = summarizeStreak(progressMap: progressMap, now: now);
    final cost = summary.recoveryCost;
    if (!summary.canRecover || cost == null || summary.missedDateKeys.isEmpty) {
      return (
        success: false,
        message: summary.missedDays >= 7
            ? 'Đã bỏ lỡ từ 7 ngày trở lên nên không thể khôi phục chuỗi cũ.'
            : 'Hiện không có chuỗi nào cần khôi phục.',
        ledger: ledger,
        progressMap: progressMap,
      );
    }

    final txId =
        'streak_recover_${summary.lastCompletedDateKey}_${summary.missedDateKeys.last}';
    if (ledger.any((t) => t.id == txId)) {
      return (
        success: false,
        message: 'Chuỗi này đã được khôi phục trước đó.',
        ledger: ledger,
        progressMap: progressMap,
      );
    }

    final balance = balanceFromLedger(ledger);
    if (balance < cost) {
      return (
        success: false,
        message:
            'Cần $cost điểm để khôi phục ${summary.missedDays} ngày bỏ lỡ (hiện có $balance điểm).',
        ledger: ledger,
        progressMap: progressMap,
      );
    }

    final updatedProgress = Map<String, DailyProgress>.from(progressMap);
    for (final key in summary.missedDateKeys) {
      final existing = updatedProgress[key];
      updatedProgress[key] = existing != null
          ? existing.copyWith(streakRecovered: true)
          : DailyProgress(
              dateKey: key,
              studyMinutes: 0,
              minTargetMinutes: defaultMinTargetMinutes,
              goalMet: false,
              streakRecovered: true,
            );
    }

    final tx = RewardTransaction(
      id: txId,
      dateKey: ThetaDateUtils.toDateKey(now),
      type: RewardTransactionType.spendRecovery,
      delta: -cost,
      reason: 'Khôi phục chuỗi ${summary.missedDays} ngày bỏ lỡ',
      createdAt: now,
    );

    return (
      success: true,
      message:
          'Đã khôi phục chuỗi ${summary.recoverableStreak} ngày (-$cost điểm).',
      ledger: [tx, ...ledger],
      progressMap: updatedProgress,
    );
  }

  int _computeLongestStreak(Map<String, DailyProgress> progressMap) {
    final completedDates = progressMap.values
        .where((p) => p.countsForStreak)
        .map((p) => ThetaDateUtils.parseDateKey(p.dateKey))
        .whereType<DateTime>()
        .toList()
      ..sort();
    if (completedDates.isEmpty) return 0;

    var best = 1;
    var run = 1;
    for (var i = 1; i < completedDates.length; i++) {
      final diff = completedDates[i].difference(completedDates[i - 1]).inDays;
      if (diff == 1) {
        run++;
        if (run > best) best = run;
      } else if (diff > 1) {
        run = 1;
      }
    }
    return best;
  }

  static const List<AchievementDefinition> definitions = [
    // Starter achievements (visible guide to using Theta)
    AchievementDefinition(
      id: 'first_rule',
      title: 'Đặt giới hạn đầu tiên',
      description: 'Vào tab Thói quen và đặt giới hạn thời gian cho 1 ứng dụng.',
      icon: Icons.smartphone_rounded,
      targetValue: 1,
      bonusPoints: 20,
    ),
    AchievementDefinition(
      id: 'first_goal',
      title: 'Tạo mục tiêu đầu tiên',
      description: 'Tạo 1 mục tiêu học tập trong tab Mục tiêu.',
      icon: Icons.track_changes_rounded,
      targetValue: 1,
      bonusPoints: 20,
    ),
    AchievementDefinition(
      id: 'first_session',
      title: 'Hoàn thành Giờ học',
      description: 'Hoàn thành ít nhất 1 chặng học hoặc 1 phiên Tập trung.',
      icon: Icons.play_circle_outline_rounded,
      targetValue: 1,
      bonusPoints: 20,
    ),
    AchievementDefinition(
      id: 'goal_crusher',
      title: 'Chinh phục mục tiêu',
      description: 'Hoàn thành 1 mục tiêu học tập trong ngày.',
      icon: Icons.task_alt_rounded,
      targetValue: 1,
      bonusPoints: 25,
    ),
    AchievementDefinition(
      id: 'streak_3',
      title: 'Nhịp điệu 3 ngày',
      description: 'Duy trì chuỗi hoàn thành mục tiêu 3 ngày liên tiếp.',
      icon: Icons.local_fire_department_outlined,
      targetValue: 3,
      bonusPoints: 35,
    ),

    // Hidden achievements (revealed only once unlocked)
    AchievementDefinition(
      id: 'study_60m',
      title: 'Một giờ tập trung',
      description: 'Tích lũy tổng cộng 60 phút học tập.',
      icon: Icons.hourglass_top_rounded,
      targetValue: 60,
      bonusPoints: 30,
      isHidden: true,
    ),
    AchievementDefinition(
      id: 'study_300m',
      title: 'Bền bỉ 5 giờ',
      description: 'Tích lũy tổng cộng 300 phút học tập.',
      icon: Icons.workspace_premium_outlined,
      targetValue: 300,
      bonusPoints: 60,
      isHidden: true,
    ),
    AchievementDefinition(
      id: 'streak_7',
      title: 'Tuần lễ kỷ luật',
      description: 'Duy trì chuỗi học tập 7 ngày liên tiếp.',
      icon: Icons.military_tech_outlined,
      targetValue: 7,
      bonusPoints: 80,
      isHidden: true,
    ),
    AchievementDefinition(
      id: 'streak_30',
      title: 'Bậc thầy kỷ luật',
      description: 'Duy trì chuỗi học tập 30 ngày liên tiếp.',
      icon: Icons.auto_awesome_rounded,
      targetValue: 30,
      bonusPoints: 200,
      isHidden: true,
    ),
    AchievementDefinition(
      id: 'baseline_reducer',
      title: 'Giảm giải trí 20%',
      description: 'Giảm thời gian giải trí hôm nay ít nhất 20% so với TB 7 ngày.',
      icon: Icons.trending_down_rounded,
      targetValue: 1,
      bonusPoints: 40,
      isHidden: true,
    ),
  ];

  /// Evaluates all private personal achievements idempotently and grants one-time bonuses.
  ({
    Map<String, AchievementState> states,
    List<RewardTransaction> ledger,
    List<AchievementDefinition> newlyUnlocked,
  }) evaluateAchievements({
    required Map<String, AchievementState> currentStates,
    required List<RewardTransaction> ledger,
    required List<LearningSession> sessions,
    required List<LearningGoal> goals,
    required Map<String, DailyProgress> progressMap,
    required AnalyticsReport analytics,
    required StreakSummary streak,
    required DateTime now,
    Map<String, TrackedApp> trackedApps = const {},
  }) {
    final completedSessions =
        sessions.where((s) => s.status != SessionStatus.cancelled).length;
    final totalStudyMinutes =
        sessions.fold<int>(0, (sum, s) => sum + s.validMinutes);
    final completedGoalsDays =
        progressMap.values.where((p) => p.completedGoalIds.isNotEmpty).length;
    final rulesCount = trackedApps.values.where((a) => a.rule != null).length;
    final baselineReduced = analytics.sevenDayBaselineMinutes >= 20 &&
            analytics.todayEntertainmentMinutes > 0 &&
            analytics.todayEntertainmentMinutes <=
                (analytics.sevenDayBaselineMinutes * 0.8).floor()
        ? 1
        : 0;

    final metricById = <String, int>{
      'first_rule': rulesCount,
      'first_goal': goals.length,
      'first_session': completedSessions,
      'goal_crusher': completedGoalsDays,
      'streak_3': streak.longestStreak,
      'study_60m': totalStudyMinutes,
      'study_300m': totalStudyMinutes,
      'streak_7': streak.longestStreak,
      'streak_30': streak.longestStreak,
      'baseline_reducer': baselineReduced,
    };

    final updatedStates = Map<String, AchievementState>.from(currentStates);
    var updatedLedger = ledger;
    final newlyUnlocked = <AchievementDefinition>[];

    for (final def in definitions) {
      final prev = updatedStates[def.id];
      final rawProgress = metricById[def.id] ?? 0;
      final clamped = rawProgress.clamp(0, def.targetValue);
      final alreadyUnlocked = prev?.unlocked == true;
      final unlockedNow = !alreadyUnlocked && rawProgress >= def.targetValue;

      updatedStates[def.id] = AchievementState(
        id: def.id,
        progress: alreadyUnlocked ? def.targetValue : clamped,
        unlocked: alreadyUnlocked || unlockedNow,
        unlockedAt: prev?.unlockedAt ?? (unlockedNow ? now : null),
      );

      if (unlockedNow) {
        newlyUnlocked.add(def);
        final res = awardAchievementBonus(
          ledger: updatedLedger,
          achievementId: def.id,
          points: def.bonusPoints,
          title: def.title,
          now: now,
        );
        updatedLedger = res.ledger;
      }
    }

    return (
      states: updatedStates,
      ledger: updatedLedger,
      newlyUnlocked: newlyUnlocked,
    );
  }
}
