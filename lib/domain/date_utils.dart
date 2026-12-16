/// Local calendar date helpers in device timezone.
class ThetaDateUtils {
  ThetaDateUtils._();

  static String toDateKey(DateTime date) {
    final local = date.isUtc ? date.toLocal() : date;
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime? parseDateKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  static DateTime dateOnly(DateTime date) {
    final local = date.isUtc ? date.toLocal() : date;
    return DateTime(local.year, local.month, local.day);
  }

  /// Generates [count] local date keys ending on [endDate] inclusive, oldest first.
  static List<String> trailingDateKeys(DateTime endDate, int count) {
    final anchor = dateOnly(endDate);
    return List.generate(count, (index) {
      final offset = count - 1 - index;
      return toDateKey(anchor.subtract(Duration(days: offset)));
    });
  }

  /// Formats seconds as `HH:MM:SS` (matches the Focus Reset hero timer).
  static String formatHms(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final hours = (safe ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((safe % 3600) ~/ 60).toString().padLeft(2, '0');
    final seconds = (safe % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  /// Formats minutes concisely in Vietnamese (`45 phút`, `1g 30p`).
  static String formatMinutes(int minutes) {
    final safe = minutes < 0 ? 0 : minutes;
    if (safe < 60) return '$safe phút';
    final h = safe ~/ 60;
    final m = safe % 60;
    return m == 0 ? '${h}g' : '${h}g ${m}p';
  }

  /// Remaining time until local midnight (`00:00`) when the streak day closes.
  static Duration timeUntilMidnight(DateTime now) {
    final local = now.isUtc ? now.toLocal() : now;
    final nextMidnight = DateTime(local.year, local.month, local.day + 1);
    return nextMidnight.difference(local);
  }

  static String shortWeekdayLabel(DateTime date) {
    switch (date.weekday) {
      case DateTime.monday:
        return 'T2';
      case DateTime.tuesday:
        return 'T3';
      case DateTime.wednesday:
        return 'T4';
      case DateTime.thursday:
        return 'T5';
      case DateTime.friday:
        return 'T6';
      case DateTime.saturday:
        return 'T7';
      case DateTime.sunday:
        return 'CN';
      default:
        return '';
    }
  }
}
