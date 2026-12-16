import 'package:flutter/material.dart';

import '../models/achievement.dart';
import '../models/daily_progress.dart';
import '../models/learning_goal.dart';
import '../models/learning_session.dart';
import '../models/reward_ledger.dart';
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
      final lastKey = todayCompleted
          ? todayKey
          : ThetaDateUtils.toDateKey(today.subtract(const Duration(days: 1)));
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
    AchievementDefinition(
      id: 'first_session',
      title: 'Bước khởi đầu',
      description: 'Hoàn thành phiên học tập đầu tiên.',
      icon: Icons.play_circle_outline_rounded,
      targetValue: 1,
      bonusPoints: 20,
    ),
    AchievementDefinition(
      id: 'study_60m',
      title: 'Một giờ tập trung',
      description: 'Tích lũy tổng cộng 60 phút học tập.',
      icon: Icons.hourglass_top_rounded,
      targetValue: 60,
      bonusPoints: 30,
    ),
    AchievementDefinition(
      id: 'study_300m',
      title: 'Bền bỉ 5 giờ',
      description: 'Tích lũy tổng cộng 300 phút học tập.',
      icon: Icons.workspace_premium_outlined,
      targetValue: 300,
      bonusPoints: 60,
    ),
    AchievementDefinition(
      id: 'streak_3',
      title: 'Nhịp điệu 3 ngày',
      description: 'Duy trì chuỗi học tập 3 ngày liên tiếp.',
      icon: Icons.local_fire_department_outlined,
      targetValue: 3,
      bonusPoints: 35,
    ),
    AchievementDefinition(
      id: 'streak_7',
      title: 'Tuần lễ kỷ luật',
      description: 'Duy trì chuỗi học tập 7 ngày liên tiếp.',
      icon: Icons.military_tech_outlined,
      targetValue: 7,
      bonusPoints: 80,
    ),
    AchievementDefinition(
      id: 'goal_crusher',
      title: 'Hoàn thành mục tiêu',
      description: 'Đạt ít nhất 1 mục tiêu học tập trong ngày.',
      icon: Icons.task_alt_rounded,
      targetValue: 1,
      bonusPoints: 25,
    ),
    AchievementDefinition(
      id: 'planner_pro',
      title: 'Chuyển đổi thông minh',
      description: 'Chấp nhận mục tiêu từ gợi ý thời gian giải trí.',
      icon: Icons.auto_awesome_outlined,
      targetValue: 1,
      bonusPoints: 20,
    ),
    AchievementDefinition(
      id: 'baseline_reducer',
      title: 'Giảm giải trí 20%',
      description: 'Giảm thời gian giải trí hôm nay ít nhất 20% so với baseline 7 ngày.',
      icon: Icons.trending_down_rounded,
      targetValue: 1,
      bonusPoints: 40,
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
  }) {
    final completedSessions =
        sessions.where((s) => s.status != SessionStatus.cancelled).length;
    final totalStudyMinutes =
        sessions.fold<int>(0, (sum, s) => sum + s.validMinutes);
    final completedGoalsDays =
        progressMap.values.where((p) => p.completedGoalIds.isNotEmpty).length;
    final autoGoalsCount =
        goals.where((g) => g.source == GoalSource.autoSuggested).length;
    final baselineReduced = analytics.sevenDayBaselineMinutes >= 20 &&
            analytics.todayEntertainmentMinutes > 0 &&
            analytics.todayEntertainmentMinutes <=
                (analytics.sevenDayBaselineMinutes * 0.8).floor()
        ? 1
        : 0;

    final metricById = <String, int>{
      'first_session': completedSessions,
      'study_60m': totalStudyMinutes,
      'study_300m': totalStudyMinutes,
      'streak_3': streak.longestStreak,
      'streak_7': streak.longestStreak,
      'goal_crusher': completedGoalsDays,
      'planner_pro': autoGoalsCount,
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
