import 'package:flutter_test/flutter_test.dart';
import 'package:theta/domain/analytics_engine.dart';
import 'package:theta/domain/date_utils.dart';
import 'package:theta/domain/rewards_domain.dart';
import 'package:theta/models/achievement.dart';
import 'package:theta/models/daily_progress.dart';
import 'package:theta/models/learning_goal.dart';
import 'package:theta/models/learning_session.dart';
import 'package:theta/models/reward_ledger.dart';

void main() {
  const rewards = RewardsDomain();

  group('Streak recovery pricing table', () {
    test('matches exact table for 1..6 days and disables 7+ days', () {
      expect(RewardsDomain.recoveryCost(0), isNull);
      expect(RewardsDomain.recoveryCost(1), 100);
      expect(RewardsDomain.recoveryCost(2), 220);
      expect(RewardsDomain.recoveryCost(3), 350);
      expect(RewardsDomain.recoveryCost(4), 490);
      expect(RewardsDomain.recoveryCost(5), 640);
      expect(RewardsDomain.recoveryCost(6), 800);
      expect(RewardsDomain.recoveryCost(7), isNull);
      expect(RewardsDomain.recoveryCost(10), isNull);
    });
  });

  group('RewardLedger idempotency and daily cap', () {
    test('prevents duplicate transactions and respects daily cap', () {
      final now = DateTime(2026, 12, 15, 10, 0);
      final dateKey = ThetaDateUtils.toDateKey(now);

      final first = rewards.awardRoutinePoints(
        ledger: const [],
        transactionId: 'sess_1',
        dateKey: dateKey,
        type: RewardTransactionType.earnSession,
        requestedPoints: 150,
        reason: 'Học 75 phút',
        now: now,
      );
      expect(first.awardedPoints, 150);
      expect(RewardsDomain.balanceFromLedger(first.ledger), 150);

      // Duplicate transaction ID must not add points again.
      final duplicate = rewards.awardRoutinePoints(
        ledger: first.ledger,
        transactionId: 'sess_1',
        dateKey: dateKey,
        type: RewardTransactionType.earnSession,
        requestedPoints: 150,
        reason: 'Học 75 phút',
        now: now,
      );
      expect(duplicate.awardedPoints, 0);
      expect(duplicate.ledger.length, 1);

      // Next reward on same day is clamped to remaining daily cap (200 - 150 = 50).
      final capped = rewards.awardRoutinePoints(
        ledger: first.ledger,
        transactionId: 'sess_2',
        dateKey: dateKey,
        type: RewardTransactionType.earnSession,
        requestedPoints: 80,
        reason: 'Học 40 phút',
        now: now,
      );
      expect(capped.awardedPoints, 50);
      expect(RewardsDomain.balanceFromLedger(capped.ledger), 200);
    });
  });

  group('Streak & recovery flow', () {
    test('detects recoverable missed days and prevents double charging', () {
      final now = DateTime(2026, 12, 15, 20, 0);
      // Active on Dec 11 and Dec 12 -> missed Dec 13 and Dec 14 (2 days => 220 pts).
      final progress = <String, DailyProgress>{
        '2026-12-11': const DailyProgress(
          dateKey: '2026-12-11',
          studyMinutes: 20,
          minTargetMinutes: 15,
          goalMet: true,
        ),
        '2026-12-12': const DailyProgress(
          dateKey: '2026-12-12',
          studyMinutes: 25,
          minTargetMinutes: 15,
          goalMet: true,
        ),
      };

      final summary = rewards.summarizeStreak(progressMap: progress, now: now);
      expect(summary.currentStreak, 0);
      expect(summary.missedDays, 2);
      expect(summary.recoverableStreak, 2);
      expect(summary.recoveryCost, 220);
      expect(summary.canRecover, isTrue);

      // Insufficient points -> blocked, no points deducted.
      final lowBalanceLedger = [
        RewardTransaction(
          id: 'seed',
          dateKey: '2026-12-12',
          type: RewardTransactionType.earnSession,
          delta: 100,
          reason: 'Seed',
          createdAt: now,
        ),
      ];
      final failRes = rewards.recoverStreak(
        ledger: lowBalanceLedger,
        progressMap: progress,
        now: now,
        defaultMinTargetMinutes: 15,
      );
      expect(failRes.success, isFalse);
      expect(RewardsDomain.balanceFromLedger(failRes.ledger), 100);

      // Sufficient points -> restores streak and deducts 220.
      final richLedger = [
        RewardTransaction(
          id: 'seed_rich',
          dateKey: '2026-12-12',
          type: RewardTransactionType.earnSession,
          delta: 300,
          reason: 'Seed',
          createdAt: now,
        ),
      ];
      final okRes = rewards.recoverStreak(
        ledger: richLedger,
        progressMap: progress,
        now: now,
        defaultMinTargetMinutes: 15,
      );
      expect(okRes.success, isTrue);
      expect(RewardsDomain.balanceFromLedger(okRes.ledger), 80);

      final restoredSummary = rewards.summarizeStreak(
        progressMap: okRes.progressMap,
        now: now,
      );
      expect(restoredSummary.currentStreak, 4);
      expect(restoredSummary.canRecover, isFalse);
    });

    test('blocks recovery when missed >= 7 days', () {
      final now = DateTime(2026, 12, 15, 20, 0);
      final progress = <String, DailyProgress>{
        '2026-12-07': const DailyProgress(
          dateKey: '2026-12-07',
          studyMinutes: 20,
          minTargetMinutes: 15,
          goalMet: true,
        ),
      };
      final summary = rewards.summarizeStreak(progressMap: progress, now: now);
      expect(summary.missedDays, 7);
      expect(summary.recoveryCost, isNull);
      expect(summary.canRecover, isFalse);
    });
  });

  group('Achievements evaluation', () {
    test('unlocks achievements once and grants bonus idempotently', () {
      final now = DateTime(2026, 12, 15, 21, 0);
      final sessions = [
        LearningSession(
          id: 's1',
          goalId: null,
          title: 'Đọc sách',
          startedAt: now.subtract(const Duration(minutes: 60)),
          endedAt: now,
          validMinutes: 60,
          status: SessionStatus.completed,
          dateKey: '2026-12-15',
        ),
      ];
      const report = AnalyticsReport(
        todayEntertainmentMinutes: 0,
        todayStudyMinutes: 60,
        sevenDayBaselineMinutes: 0,
        sevenDayAvgStudyMinutes: 8,
        previousSevenDayEntertainmentAvg: 0,
        entertainmentTrendPercent: null,
        peakHour: null,
        peakHourMinutes: 0,
        hourlyDistribution: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        last7Days: [],
        topApps7Days: [],
        activeTrackedDaysCount: 0,
      );
      const streak = StreakSummary(
        currentStreak: 1,
        longestStreak: 1,
        todayCompleted: true,
        missedDays: 0,
        recoverableStreak: 0,
        recoveryCost: null,
        canRecover: false,
        lastCompletedDateKey: '2026-12-15',
        missedDateKeys: [],
      );

      final first = rewards.evaluateAchievements(
        currentStates: const <String, AchievementState>{},
        ledger: const [],
        sessions: sessions,
        goals: const <LearningGoal>[],
        progressMap: const <String, DailyProgress>{},
        analytics: report,
        streak: streak,
        now: now,
      );

      expect(first.newlyUnlocked.map((e) => e.id), containsAll(['first_session', 'study_60m']));
      final balanceAfterFirst = RewardsDomain.balanceFromLedger(first.ledger);
      expect(balanceAfterFirst, 50); // 20 + 30

      // Re-evaluating does not double-grant achievement bonuses.
      final second = rewards.evaluateAchievements(
        currentStates: first.states,
        ledger: first.ledger,
        sessions: sessions,
        goals: const <LearningGoal>[],
        progressMap: const <String, DailyProgress>{},
        analytics: report,
        streak: streak,
        now: now,
      );
      expect(second.newlyUnlocked, isEmpty);
      expect(RewardsDomain.balanceFromLedger(second.ledger), balanceAfterFirst);
    });
  });

  group('Monthly StreakWallet & emergency +50% recovery', () {
    test('gifts 1 pass/month up to max 2, supports 500/1000 buy and 750/1500 auto-recovery', () {
      final now = DateTime(2026, 12, 15, 20, 0);
      var wallet = rewards.syncMonthlyGift(null, now);
      expect(wallet.savedPasses, 1);
      expect(wallet.nextBuyPrice, 500);
      expect(wallet.nextEmergencyPrice, 750);

      // Buy 2nd pass for 500 (first purchase this month)
      final seedLedger = [
        RewardTransaction(
          id: 'seed_wallet',
          dateKey: '2026-12-12',
          type: RewardTransactionType.earnGoal,
          delta: 3000,
          reason: 'Seed',
          createdAt: now,
        ),
      ];
      final buyRes = rewards.buyRecoveryPass(
        wallet: wallet,
        ledger: seedLedger,
        now: now,
      );
      expect(buyRes.success, isTrue);
      expect(buyRes.wallet.savedPasses, 2);
      expect(buyRes.wallet.purchasesThisMonth, 1);
      expect(buyRes.wallet.nextBuyPrice, 1000);
      expect(buyRes.wallet.nextEmergencyPrice, 1500);
      expect(RewardsDomain.balanceFromLedger(buyRes.ledger), 2500);

      // Cannot exceed max 2 saved passes
      final cappedBuy = rewards.buyRecoveryPass(
        wallet: buyRes.wallet,
        ledger: buyRes.ledger,
        now: now,
      );
      expect(cappedBuy.success, isFalse);

      // Entering next month gifts +1 pass, capped at max 2, resets monthly counts
      final janNow = DateTime(2027, 1, 2, 10, 0);
      final janWallet = rewards.syncMonthlyGift(buyRes.wallet, janNow);
      expect(janWallet.savedPasses, 2);
      expect(janWallet.purchasesThisMonth, 0);
      expect(janWallet.recoveriesUsedThisMonth, 0);

      // Miss yesterday with 0 held passes -> auto-buys emergency pass at 750 pts (+50% of 500)
      final emptyPassWallet = janWallet.copyWith(savedPasses: 0);
      final progress = <String, DailyProgress>{
        '2026-12-31': const DailyProgress(
          dateKey: '2026-12-31',
          studyMinutes: 10,
          minTargetMinutes: 10,
          goalMet: true,
        ),
      };
      final autoRes = rewards.recoverWithWallet(
        wallet: emptyPassWallet,
        ledger: buyRes.ledger,
        progressMap: progress,
        now: janNow,
      );
      expect(autoRes.recovered, isTrue);
      expect(autoRes.wallet.recoveriesUsedThisMonth, 1);
      expect(autoRes.wallet.purchasesThisMonth, 1);
      expect(RewardsDomain.balanceFromLedger(autoRes.ledger), 2500 - 750);
    });
  });
}
