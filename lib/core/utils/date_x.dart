import 'package:intl/intl.dart';

/// Date helpers. Bookings are keyed by a local calendar day string
/// (`yyyy-MM-dd`) plus an integer hour so they are timezone-stable.
abstract final class DateX {
  static final _key = DateFormat('yyyy-MM-dd');

  static String dayKey(DateTime d) => _key.format(d);

  static DateTime parseDay(String key) => _key.parse(key);

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime today() => dateOnly(DateTime.now());

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// ISO weekday (1 = Monday ... 7 = Sunday).
  static const weekdayNames = {
    1: 'Mon',
    2: 'Tue',
    3: 'Wed',
    4: 'Thu',
    5: 'Fri',
    6: 'Sat',
    7: 'Sun',
  };

  static String hourLabel(int h) {
    final hour = h % 24;
    final suffix = hour < 12 ? 'AM' : 'PM';
    final display = hour % 12 == 0 ? 12 : hour % 12;
    return '$display $suffix';
  }

  static String hourRange(int h) => '${hourLabel(h)} - ${hourLabel(h + 1)}';

  static String pretty(DateTime d) => DateFormat('EEE, d MMM yyyy').format(d);

  static String short(DateTime d) => DateFormat('d MMM').format(d);

  static String dayName(DateTime d) => DateFormat('EEE').format(d);

  static String time(DateTime d) => DateFormat('h:mm a').format(d);

  static String monthYear(DateTime d) => DateFormat('MMMM, yyyy').format(d);

  /// "Today", "Tomorrow", "Yesterday" or the pretty date.
  static String isTodayLabel(DateTime d) {
    final diff = dateOnly(d).difference(today()).inDays;
    return switch (diff) {
      0 => 'Today',
      1 => 'Tomorrow',
      -1 => 'Yesterday',
      _ => pretty(d),
    };
  }

  /// Monday of the week containing [d].
  static DateTime weekStart(DateTime d) => dateOnly(d).subtract(Duration(days: d.weekday - 1));
}
