import '../models/daily_progress.dart';
import '../models/learning_session.dart';
import '../models/tracked_app.dart';
import '../models/usage_daily.dart';
import 'date_utils.dart';

/// Aggregated statistics for one calendar day.
class DailyStatPoint {
  const DailyStatPoint({
    required this.dateKey,
    required this.label,
    required this.entertainmentMinutes,
    required this.studyMinutes,
  });

  final String dateKey;
  final String label;
  final int entertainmentMinutes;
  final int studyMinutes;
}

/// Top entertainment app summary across a date range.
class AppUsageSummary {
  const AppUsageSummary({
    required this.packageName,
    required this.displayName,
    required this.category,
    required this.totalMinutes,
    required this.openCount,
  });

  final String packageName;
  final String displayName;
  final AppCategory category;
  final int totalMinutes;
  final int openCount;
}

/// Pure on-device analytics report (no AI required).
class AnalyticsReport {
  const AnalyticsReport({
    required this.todayEntertainmentMinutes,
    required this.todayStudyMinutes,
    required this.sevenDayBaselineMinutes,
    required this.sevenDayAvgStudyMinutes,
    required this.previousSevenDayEntertainmentAvg,
    required this.entertainmentTrendPercent,
    required this.peakHour,
    required this.peakHourMinutes,
    required this.hourlyDistribution,
    required this.last7Days,
    required this.topApps7Days,
    required this.activeTrackedDaysCount,
    this.todayTotalPhoneMinutes = 0,
    this.studyPeakHour,
    this.studyPeakHourMinutes = 0,
    this.hourlyStudyDistribution = const [
      0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    ],
  });

  final int todayEntertainmentMinutes;
  final int todayStudyMinutes;
  final int todayTotalPhoneMinutes;
  final int sevenDayBaselineMinutes;
  final int sevenDayAvgStudyMinutes;
  final int previousSevenDayEntertainmentAvg;
  /// Negative means entertainment time decreased vs previous 7 days.
  final double? entertainmentTrendPercent;
  final int? peakHour;
  final int peakHourMinutes;
  final List<int> hourlyDistribution;
  final int? studyPeakHour;
  final int studyPeakHourMinutes;
  final List<int> hourlyStudyDistribution;
  final List<DailyStatPoint> last7Days;
  final List<AppUsageSummary> topApps7Days;
  final int activeTrackedDaysCount;
}

/// Computes local usage baselines, peak hours, and daily/weekly trends.
class AnalyticsEngine {
  const AnalyticsEngine();

  AnalyticsReport buildReport({
    required DateTime now,
    required List<UsageDaily> usageRecords,
    required Map<String, TrackedApp> trackedApps,
    required Map<String, DailyProgress> dailyProgress,
    List<LearningSession> sessions = const [],
  }) {
    final todayKey = ThetaDateUtils.toDateKey(now);
    final trailing14 = ThetaDateUtils.trailingDateKeys(now, 14);
    final last7Keys = trailing14.sublist(7);
    final prev7Keys = trailing14.sublist(0, 7);
    final last7Set = last7Keys.toSet();

    final trackedPackages = trackedApps.values
        .where((a) => a.isTracked)
        .map((a) => a.packageName)
        .toSet();
    final filterByTracked = trackedPackages.isNotEmpty;

    final dailyEntertainment = <String, int>{};
    var todayTotalPhoneMinutes = 0;
    final hourly = List<int>.filled(24, 0);
    final appMinutes7d = <String, int>{};
    final appOpens7d = <String, int>{};

    for (final record in usageRecords) {
      if (record.dateKey == todayKey) {
        todayTotalPhoneMinutes += record.totalMinutes;
      }
      if (filterByTracked && !trackedPackages.contains(record.packageName)) {
        continue;
      }
      dailyEntertainment[record.dateKey] =
          (dailyEntertainment[record.dateKey] ?? 0) + record.totalMinutes;

      if (last7Set.contains(record.dateKey)) {
        for (var h = 0; h < 24; h++) {
          hourly[h] += record.hourlyMinutes[h];
        }
        appMinutes7d[record.packageName] =
            (appMinutes7d[record.packageName] ?? 0) + record.totalMinutes;
        appOpens7d[record.packageName] =
            (appOpens7d[record.packageName] ?? 0) + record.openCount;
      }
    }

    // Compute hourly study distribution from completed sessions in last 7 days
    final studyHourly = List<int>.filled(24, 0);
    for (final s in sessions) {
      if (s.status == SessionStatus.cancelled || s.validMinutes <= 0) continue;
      if (!last7Set.contains(s.dateKey)) continue;
      final hour = s.endedAt.hour.clamp(0, 23);
      studyHourly[hour] += s.validMinutes;
    }

    int? studyPeakHour;
    var studyPeakMinutes = 0;
    for (var h = 0; h < 24; h++) {
      if (studyHourly[h] > studyPeakMinutes) {
        studyPeakMinutes = studyHourly[h];
        studyPeakHour = h;
      }
    }

    final points = <DailyStatPoint>[];
    var totalEntLast7 = 0;
    var activeEntDays = 0;
    var totalStudyLast7 = 0;

    for (final key in last7Keys) {
      final date = ThetaDateUtils.parseDateKey(key) ?? now;
      final ent = dailyEntertainment[key] ?? 0;
      final study = dailyProgress[key]?.studyMinutes ?? 0;
      if (ent > 0) activeEntDays++;
      totalEntLast7 += ent;
      totalStudyLast7 += study;
      points.add(DailyStatPoint(
        dateKey: key,
        label: ThetaDateUtils.shortWeekdayLabel(date),
        entertainmentMinutes: ent,
        studyMinutes: study,
      ));
    }

    var totalEntPrev7 = 0;
    var activePrevDays = 0;
    for (final key in prev7Keys) {
      final ent = dailyEntertainment[key] ?? 0;
      if (ent > 0) activePrevDays++;
      totalEntPrev7 += ent;
    }

    final baseline = activeEntDays > 0
        ? (totalEntLast7 / activeEntDays).round()
        : 0;
    final prevAvg = activePrevDays > 0
        ? (totalEntPrev7 / activePrevDays).round()
        : 0;

    double? trendPercent;
    if (prevAvg > 0 && activeEntDays > 0) {
      trendPercent = ((baseline - prevAvg) / prevAvg) * 100.0;
    }

    int? peakHour;
    var peakMinutes = 0;
    for (var h = 0; h < 24; h++) {
      if (hourly[h] > peakMinutes) {
        peakMinutes = hourly[h];
        peakHour = h;
      }
    }

    final topApps = appMinutes7d.entries
        .where((e) => e.value > 0)
        .map((e) {
          final app = trackedApps[e.key];
          return AppUsageSummary(
            packageName: e.key,
            displayName: app?.displayName ?? e.key,
            category: app?.category ??
                AppCategory.suggestFor(name: e.key, packageName: e.key),
            totalMinutes: e.value,
            openCount: appOpens7d[e.key] ?? 0,
          );
        })
        .toList()
      ..sort((a, b) => b.totalMinutes.compareTo(a.totalMinutes));

    return AnalyticsReport(
      todayEntertainmentMinutes: dailyEntertainment[todayKey] ?? 0,
      todayStudyMinutes: dailyProgress[todayKey]?.studyMinutes ?? 0,
      todayTotalPhoneMinutes: todayTotalPhoneMinutes,
      sevenDayBaselineMinutes: baseline,
      sevenDayAvgStudyMinutes: (totalStudyLast7 / 7).round(),
      previousSevenDayEntertainmentAvg: prevAvg,
      entertainmentTrendPercent: trendPercent,
      peakHour: peakHour,
      peakHourMinutes: peakMinutes,
      hourlyDistribution: hourly,
      studyPeakHour: studyPeakHour,
      studyPeakHourMinutes: studyPeakMinutes,
      hourlyStudyDistribution: studyHourly,
      last7Days: points,
      topApps7Days: topApps,
      activeTrackedDaysCount: activeEntDays,
    );
  }
}
