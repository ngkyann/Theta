/// Aggregated daily usage record for one app on a local calendar date.
class UsageDaily {
  UsageDaily({
    required this.dateKey,
    required this.packageName,
    required this.totalMinutes,
    List<int>? hourlyMinutes,
    this.openCount = 0,
  }) : hourlyMinutes = _normalizeHours(hourlyMinutes);

  final String dateKey; // YYYY-MM-DD in local timezone
  final String packageName;
  final int totalMinutes;
  final List<int> hourlyMinutes; // 24 buckets [0..23]
  final int openCount;

  static List<int> _normalizeHours(List<int>? hours) {
    final result = List<int>.filled(24, 0);
    if (hours == null) return result;
    for (var i = 0; i < 24 && i < hours.length; i++) {
      result[i] = hours[i] < 0 ? 0 : hours[i];
    }
    return result;
  }

  UsageDaily copyWith({
    int? totalMinutes,
    List<int>? hourlyMinutes,
    int? openCount,
  }) =>
      UsageDaily(
        dateKey: dateKey,
        packageName: packageName,
        totalMinutes: totalMinutes ?? this.totalMinutes,
        hourlyMinutes: hourlyMinutes ?? List<int>.from(this.hourlyMinutes),
        openCount: openCount ?? this.openCount,
      );

  factory UsageDaily.fromJson(Map<String, dynamic> json) {
    final rawHours = json['hourlyMinutes'];
    final hours = rawHours is List
        ? rawHours.map((e) => (e as num?)?.toInt() ?? 0).toList()
        : null;
    return UsageDaily(
      dateKey: json['dateKey'] as String? ?? '',
      packageName: json['packageName'] as String? ?? '',
      totalMinutes: (json['totalMinutes'] as num?)?.toInt() ?? 0,
      hourlyMinutes: hours,
      openCount: (json['openCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'packageName': packageName,
        'totalMinutes': totalMinutes,
        'hourlyMinutes': hourlyMinutes,
        'openCount': openCount,
      };
}
