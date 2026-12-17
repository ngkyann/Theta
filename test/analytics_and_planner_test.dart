import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theta/data/local_store.dart';
import 'package:theta/domain/analytics_engine.dart';
import 'package:theta/domain/focus_coach_engine.dart';
import 'package:theta/domain/goal_planner.dart';
import 'package:theta/models/chat_message.dart';
import 'package:theta/models/daily_progress.dart';
import 'package:theta/models/learning_goal.dart';
import 'package:theta/models/reward_ledger.dart';
import 'package:theta/models/tracked_app.dart';
import 'package:theta/models/usage_daily.dart';
import 'package:theta/services/http_json_response.dart';

void main() {
  group('AnalyticsEngine & GoalPlanner', () {
    test('computes 7-day baseline, peak hour, and trend accurately', () {
      final now = DateTime(2026, 12, 15, 21, 0);
      final tracked = {
        'com.tiktok': const TrackedApp(
          packageName: 'com.tiktok',
          displayName: 'TikTok',
          category: AppCategory.shortVideo,
          isTracked: true,
        ),
        'com.work': const TrackedApp(
          packageName: 'com.work',
          displayName: 'Notes',
          category: AppCategory.other,
          isTracked: false,
        ),
      };

      final hours22 = List<int>.filled(24, 0)..[22] = 90;
      final hours21 = List<int>.filled(24, 0)..[21] = 30;
      final records = [
        // Last 7 days: Dec 14 (90m) + Dec 15 (30m) => avg = 60m across 2 active days
        UsageDaily(
          dateKey: '2026-12-14',
          packageName: 'com.tiktok',
          totalMinutes: 90,
          hourlyMinutes: hours22,
          openCount: 5,
        ),
        UsageDaily(
          dateKey: '2026-12-15',
          packageName: 'com.tiktok',
          totalMinutes: 30,
          hourlyMinutes: hours21,
          openCount: 2,
        ),
        // Untracked app must be excluded from entertainment baseline
        UsageDaily(
          dateKey: '2026-12-15',
          packageName: 'com.work',
          totalMinutes: 200,
        ),
        // Previous 7 days: Dec 06 => 120m => trend (60 - 120)/120 = -50%
        UsageDaily(
          dateKey: '2026-12-06',
          packageName: 'com.tiktok',
          totalMinutes: 120,
        ),
      ];

      final progress = {
        '2026-12-15': const DailyProgress(
          dateKey: '2026-12-15',
          studyMinutes: 45,
          minTargetMinutes: 15,
          goalMet: true,
        ),
      };

      final report = const AnalyticsEngine().buildReport(
        now: now,
        usageRecords: records,
        trackedApps: tracked,
        dailyProgress: progress,
      );

      expect(report.todayEntertainmentMinutes, 30);
      expect(report.todayStudyMinutes, 45);
      expect(report.sevenDayBaselineMinutes, 60);
      expect(report.peakHour, 22);
      expect(report.peakHourMinutes, 90);
      expect(report.entertainmentTrendPercent, closeTo(-50.0, 0.1));
      expect(report.topApps7Days.length, 1);
      expect(report.topApps7Days.first.openCount, 7);

      final proposal = const GoalPlanner().proposeFromBaseline(
        baselineEntertainmentMinutes: report.sevenDayBaselineMinutes,
        conversionRatio: 0.25,
        activeDaysCount: report.activeTrackedDaysCount,
      );
      expect(proposal.usedFallbackBaseline, isFalse);
      expect(proposal.proposedStudyMinutes, 15);
    });

    test('generateMicroPlan breaks 60 minutes into 12 steps with mid-break', () {
      final steps = const GoalPlanner().generateMicroPlan(
        topic: 'Nguyên hàm',
        subject: 'Toán',
        totalMinutes: 60,
        startHour: 19,
        startMinute: 0,
      );

      expect(steps.length, 12);
      expect(steps.first.timeRange, '19:00–19:05');
      expect(steps.last.timeRange, '19:55–20:00');
      final breaks = steps.where((s) => s.isBreak).toList();
      expect(breaks.length, 1);
      expect(breaks.first.index, 7);
      expect(breaks.first.title, 'Nghỉ ngắn');
      expect(breaks.first.points, 0);
      expect(steps.where((s) => !s.isBreak).length, 11);
      expect(steps.where((s) => !s.isBreak).every((s) => s.points == 10), isTrue);
    });

    test('generateRatioPlan splits duration according to 4/2/4 and 5/1/4 ratios', () {
      final plan424 = const GoalPlanner().generateRatioPlan(
        topic: 'Giải tích',
        subject: 'Toán',
        totalMinutes: 50,
        ratioParts: const [4, 2, 4],
      );
      expect(plan424.length, 3);
      expect(plan424[0].durationMinutes, 20);
      expect(plan424[0].isBreak, isFalse);
      expect(plan424[1].durationMinutes, 10);
      expect(plan424[1].isBreak, isTrue);
      expect(plan424[2].durationMinutes, 20);
      expect(plan424[2].isBreak, isFalse);

      final plan514 = const GoalPlanner().generateRatioPlan(
        topic: 'IELTS',
        subject: 'Tiếng Anh',
        totalMinutes: 60,
        ratioParts: const [5, 1, 4],
      );
      expect(plan514.length, 3);
      expect(plan514[0].durationMinutes, 30);
      expect(plan514[1].durationMinutes, 6);
      expect(plan514[2].durationMinutes, 24);
    });
  });

  group('LocalStore migration', () {
    test('migrates legacy theta_rules to v1 tracked apps', () async {
      SharedPreferences.setMockInitialValues({
        'theta_rules': jsonEncode([
          {
            'name': 'TikTok',
            'packageName': 'com.zhiliaoapp.musically',
            'mode': 2,
            'value': '00:45',
          },
        ]),
      });

      final store = await LocalStore.open();
      final apps = store.loadTrackedApps();

      expect(apps.containsKey('com.zhiliaoapp.musically'), isTrue);
      final migrated = apps['com.zhiliaoapp.musically']!;
      expect(migrated.displayName, 'TikTok');
      expect(migrated.category, AppCategory.shortVideo);
      expect(migrated.rule?.mode, AppRuleMode.dailyDuration);
      expect(migrated.rule?.value, '00:45');
    });
  });

  group('FocusCoachEngine proxy & BYOK rotation', () {
    const report = AnalyticsReport(
      todayEntertainmentMinutes: 40,
      todayStudyMinutes: 30,
      sevenDayBaselineMinutes: 60,
      sevenDayAvgStudyMinutes: 25,
      previousSevenDayEntertainmentAvg: 70,
      entertainmentTrendPercent: -14,
      peakHour: 19,
      peakHourMinutes: 45,
      hourlyDistribution: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 45, 0, 0, 0, 0],
      last7Days: [],
      topApps7Days: [],
      activeTrackedDaysCount: 3,
    );
    const streak = StreakSummary(
      currentStreak: 2,
      longestStreak: 2,
      todayCompleted: true,
      missedDays: 0,
      recoverableStreak: 0,
      recoveryCost: null,
      canRecover: false,
      lastCompletedDateKey: '2026-12-15',
      missedDateKeys: [],
    );

    test('parses structured proxy reply and suggestedPlan into micro-steps', () async {
      final now = DateTime(2026, 12, 15, 19, 0);
      var capturedUrl = '';
      Map<String, dynamic>? capturedPayload;

      final engine = FocusCoachEngine(
        httpPoster: ({required url, required payload, headers}) async {
          capturedUrl = url;
          capturedPayload = payload;
          return HttpJsonResponse(
            statusCode: 200,
            body: jsonEncode({
              'reply': 'Mình đã chia phần nguyên hàm thành 11 chặng học và 1 chặng nghỉ.',
              'modelUsed': 'gemini-3.5-flash-lite',
              'suggestedPlan': {
                'subject': 'Toán',
                'topic': 'Nguyên hàm',
                'totalMinutes': 60,
                'startHour': 19,
                'startMinute': 0,
              },
            }),
          );
        },
      );

      final msg = await engine.reply(
        userPrompt: 'Lập kế hoạch học nguyên hàm 60 phút',
        analytics: report,
        streak: streak,
        activeGoals: const <LearningGoal>[],
        settings: const UserSettings(
          aiConsentGranted: true,
          backendProxyUrl: 'https://example.workers.dev/chat',
        ),
        now: now,
      );

      expect(capturedUrl, 'https://example.workers.dev/chat');
      expect(capturedPayload?['prompt'], 'Lập kế hoạch học nguyên hàm 60 phút');
      expect(msg.text, contains('11 chặng học'));
      expect(msg.modelUsed, 'gemini-3.5-flash-lite');
      expect(msg.suggestedGoal, isNotNull);
      expect(msg.suggestedGoal!.subject, 'Toán');
      expect(msg.suggestedGoal!.steps.length, 12);
    });

    test('BYOK mode calls gemini-3.5-flash-lite and falls back cleanly on error', () async {
      final now = DateTime(2026, 12, 15, 20, 0);
      final requestedUrls = <String>[];

      final okEngine = FocusCoachEngine(
        httpPoster: ({required url, required payload, headers}) async {
          requestedUrls.add(url);
          expect(headers?['x-goog-api-key'], 'test-byok-key');
          return HttpJsonResponse(
            statusCode: 200,
            body: jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {
                        'text':
                            '{"reply": "Nguyên hàm của x^n là x^(n+1)/(n+1) + C (n != -1).", "suggestedPlan": null}',
                      },
                    ],
                  },
                },
              ],
            }),
          );
        },
      );

      final msg = await okEngine.reply(
        userPrompt: 'Công thức nguyên hàm cơ bản là gì?',
        analytics: report,
        streak: streak,
        activeGoals: const <LearningGoal>[],
        settings: const UserSettings(
          aiConsentGranted: true,
          byokApiKey: 'test-byok-key',
        ),
        now: now,
      );

      expect(requestedUrls.length, 1);
      expect(requestedUrls.first, contains('gemini-3.5-flash-lite'));
      expect(msg.modelUsed, 'gemini-3.5-flash-lite');
      expect(msg.text, contains('Nguyên hàm của x^n'));

      final errEngine = FocusCoachEngine(
        httpPoster: ({required url, required payload, headers}) async =>
            const HttpJsonResponse(statusCode: 429, body: 'Rate limit'),
      );
      final fallbackMsg = await errEngine.reply(
        userPrompt: 'Phân tích thống kê hôm nay',
        analytics: report,
        streak: streak,
        activeGoals: const <LearningGoal>[],
        settings: const UserSettings(
          aiConsentGranted: true,
          byokApiKey: 'test-byok-key',
        ),
        now: now,
      );
      expect(fallbackMsg.modelUsed, 'Ngoại tuyến');
      expect(fallbackMsg.text, contains('HTTP 429'));
    });
  });
}
