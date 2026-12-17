import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../domain/analytics_engine.dart';
import '../domain/date_utils.dart';
import '../state/theta_controller.dart';
import '../theme/app_theme.dart';

class StatsTab extends StatelessWidget {
  const StatsTab({super.key, required this.controller});

  final ThetaController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final report = controller.analytics;
    final trend = report.entertainmentTrendPercent;

    final todayStudy = report.todayStudyMinutes;
    final todayEnt = report.todayEntertainmentMinutes;
    final todaySum = todayStudy + todayEnt;
    final studyShare = todaySum > 0 ? todayStudy / todaySum : 0.5;

    final String trendBadgeText;
    final Color trendColor;
    final Color trendBg;
    if (trend == null) {
      trendBadgeText = 'Tuần đầu tiên';
      trendColor = p.sky;
      trendBg = p.skySoftBg;
    } else if (trend <= 0) {
      trendBadgeText = '${trend.round()}% giải trí';
      trendColor = p.emerald;
      trendBg = p.emeraldSoftBg;
    } else {
      trendBadgeText = '+${trend.round()}% giải trí';
      trendColor = p.amber;
      trendBg = p.amberSoftBg;
    }

    final peakText = report.peakHour == null
        ? 'Chưa có dữ liệu'
        : '${report.peakHour.toString().padLeft(2, '0')}:00–${((report.peakHour! + 1) % 24).toString().padLeft(2, '0')}:00';

    return ResponsiveContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
        children: [
          // Today Study vs Entertainment Balance Hero Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'CÂN BẰNG HÔM NAY',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: trendBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        trendBadgeText,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: trendColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _SplitHeadlineMetric(
                        label: 'Học tập',
                        value: ThetaDateUtils.formatMinutes(todayStudy),
                        color: p.emerald,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 36,
                      color: p.border,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _SplitHeadlineMetric(
                        label: 'Giải trí',
                        value: ThetaDateUtils.formatMinutes(todayEnt),
                        color: p.amber,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    height: 8,
                    child: todaySum == 0
                        ? Container(color: p.surfaceElevated)
                        : Row(
                            children: [
                              if (todayStudy > 0)
                                Expanded(
                                  flex: math.max(1, (studyShare * 100).round()),
                                  child: Container(color: p.emerald),
                                ),
                              if (todayEnt > 0)
                                Expanded(
                                  flex: math.max(
                                      1, ((1 - studyShare) * 100).round()),
                                  child: Container(color: p.amber),
                                ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _MiniKpiChip(
                        icon: Icons.speed_rounded,
                        label: 'TB giải trí (7 ngày)',
                        value: ThetaDateUtils.formatMinutes(
                          report.sevenDayBaselineMinutes,
                        ),
                        accent: p.amber,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MiniKpiChip(
                        icon: Icons.school_outlined,
                        label: 'TB học / ngày',
                        value: ThetaDateUtils.formatMinutes(
                          report.sevenDayAvgStudyMinutes,
                        ),
                        accent: p.emerald,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // 7-day Study vs Entertainment Chart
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
                        'Xu hướng 7 ngày gần nhất',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _LegendDot(color: p.emerald, label: 'Học tập'),
                    const SizedBox(width: 12),
                    _LegendDot(color: p.amber, label: 'Giải trí'),
                  ],
                ),
                const SizedBox(height: 16),
                _SevenDayBarChart(days: report.last7Days),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Peak Hours Breakdown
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
                        'Khung giờ cao điểm',
                        style: TextStyle(
                          fontSize: 16,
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
                        color: p.amberSoftBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        peakText,
                        style: TextStyle(
                          fontSize: 12,
                          color: p.amber,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (report.peakHour != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${ThetaDateUtils.formatMinutes(report.peakHourMinutes)} trong 7 ngày gần nhất',
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                ],
                const SizedBox(height: 16),
                _HourlyBarChart(
                  hourlyMinutes: report.hourlyDistribution,
                  peakHour: report.peakHour,
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('00h', style: TextStyle(fontSize: 11, color: p.textMuted)),
                    Text('06h', style: TextStyle(fontSize: 11, color: p.textMuted)),
                    Text('12h', style: TextStyle(fontSize: 11, color: p.textMuted)),
                    Text('18h', style: TextStyle(fontSize: 11, color: p.textMuted)),
                    Text('23h', style: TextStyle(fontSize: 11, color: p.textMuted)),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Top Entertainment Apps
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
                const Text(
                  'Ứng dụng dùng nhiều (7 ngày)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                if (report.topApps7Days.isEmpty)
                  Text(
                    'Chưa có dữ liệu sử dụng. Bật Usage Access hoặc ghi nhận ở tab Thói quen.',
                    style: TextStyle(
                      fontSize: 13,
                      color: p.textSecondary,
                      height: 1.4,
                    ),
                  )
                else
                  ...report.topApps7Days.take(8).toList().asMap().entries.map(
                    (entry) {
                      final rank = entry.key + 1;
                      final item = entry.value;
                      final maxMins = report.topApps7Days.first.totalMinutes;
                      final totalMinsAll = report.topApps7Days.fold<int>(
                        0,
                        (sum, e) => sum + e.totalMinutes,
                      );
                      final ratio =
                          maxMins > 0 ? item.totalMinutes / maxMins : 0.0;
                      final pct = totalMinsAll > 0
                          ? ((item.totalMinutes / totalMinsAll) * 100).round()
                          : 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: rank <= 3
                                    ? p.amberSoftBg
                                    : p.surfaceElevated,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                item.category.icon,
                                size: 16,
                                color: rank <= 3 ? p.amber : p.textSecondary,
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
                                          '${item.displayName} · ${item.category.label}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${ThetaDateUtils.formatMinutes(item.totalMinutes)} ($pct%)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: p.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(5),
                                    child: LinearProgressIndicator(
                                      value: ratio,
                                      minHeight: 6,
                                      color: p.amber,
                                      backgroundColor: p.surfaceElevated,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SplitHeadlineMetric extends StatelessWidget {
  const _SplitHeadlineMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: context.palette.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: context.palette.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      );
}

class _MiniKpiChip extends StatelessWidget {
  const _MiniKpiChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: accent),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: p.textSecondary),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: context.palette.textSecondary,
            ),
          ),
        ],
      );
}

class _SevenDayBarChart extends StatefulWidget {
  const _SevenDayBarChart({required this.days});
  final List<DailyStatPoint> days;

  @override
  State<_SevenDayBarChart> createState() => _SevenDayBarChartState();
}

class _SevenDayBarChartState extends State<_SevenDayBarChart> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final days = widget.days;
    if (days.isEmpty) return const SizedBox.shrink();

    final activeIdx = (_selectedIndex ?? (days.length - 1))
        .clamp(0, days.length - 1);
    final selected = days[activeIdx];

    var maxValue = 30;
    for (final d in days) {
      maxValue =
          math.max(maxValue, math.max(d.studyMinutes, d.entertainmentMinutes));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 164,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${maxValue}p',
                      style: TextStyle(fontSize: 10.5, color: p.textMuted),
                    ),
                    Text(
                      '${(maxValue / 2).round()}p',
                      style: TextStyle(fontSize: 10.5, color: p.textMuted),
                    ),
                    Text(
                      '0p',
                      style: TextStyle(fontSize: 10.5, color: p.textMuted),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      bottom: 24,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Divider(
                              height: 1, color: p.border.withValues(alpha: 0.6)),
                          Divider(
                              height: 1, color: p.border.withValues(alpha: 0.4)),
                          Divider(
                              height: 1, color: p.border.withValues(alpha: 0.7)),
                        ],
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(days.length, (i) {
                        final d = days[i];
                        final studyRatio = d.studyMinutes / maxValue;
                        final entRatio = d.entertainmentMinutes / maxValue;
                        final isSelected = i == activeIdx;
                        return Expanded(
                          child: InkWell(
                            onTap: () => setState(() => _selectedIndex = i),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? p.surfaceElevated.withValues(alpha: 0.75)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        _Bar(
                                            heightFactor: studyRatio,
                                            color: p.emerald),
                                        const SizedBox(width: 4),
                                        _Bar(
                                            heightFactor: entRatio,
                                            color: p.amber),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    d.label,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? p.textPrimary
                                          : p.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: p.surfaceElevated,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${selected.dateKey} (${selected.label}): Học ${ThetaDateUtils.formatMinutes(selected.studyMinutes)} · Giải trí ${ThetaDateUtils.formatMinutes(selected.entertainmentMinutes)}',
            style: TextStyle(
              fontSize: 12,
              color: p.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.heightFactor, required this.color});
  final double heightFactor;
  final Color color;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
        heightFactor: heightFactor <= 0 ? 0.04 : heightFactor.clamp(0.06, 1.0),
        alignment: Alignment.bottomCenter,
        child: Container(
          width: 10,
          decoration: BoxDecoration(
            color:
                heightFactor <= 0 ? context.palette.surfaceElevated : color,
            borderRadius: BorderRadius.circular(5),
          ),
        ),
      );
}

class _HourlyBarChart extends StatelessWidget {
  const _HourlyBarChart({
    required this.hourlyMinutes,
    required this.peakHour,
  });

  final List<int> hourlyMinutes;
  final int? peakHour;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    var maxVal = 1;
    for (final v in hourlyMinutes) {
      if (v > maxVal) maxVal = v;
    }

    return SizedBox(
      height: 88,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(24, (hour) {
          final val = hour < hourlyMinutes.length ? hourlyMinutes[hour] : 0;
          final ratio = val / maxVal;
          final isPeak = peakHour == hour && val > 0;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: FractionallySizedBox(
                heightFactor: val <= 0 ? 0.08 : ratio.clamp(0.12, 1.0),
                alignment: Alignment.bottomCenter,
                child: Container(
                  decoration: BoxDecoration(
                    color: val <= 0
                        ? p.surfaceElevated
                        : (isPeak ? p.amber : p.amber.withValues(alpha: 0.45)),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
