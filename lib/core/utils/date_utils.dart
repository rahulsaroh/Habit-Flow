import 'package:intl/intl.dart';

class DateUtils {
  DateUtils._();

  static final DateFormat _fullDateFormat = DateFormat('dd MMMM yyyy');
  static final DateFormat _shortDateFormat = DateFormat('dd MMM');
  static final DateFormat _exportFormat = DateFormat('dd-MMM-yy');
  static final DateFormat _dayFormat = DateFormat('dd');
  static final DateFormat _monthFormat = DateFormat('MMMM');
  static final DateFormat _yearFormat = DateFormat('yyyy');
  static final DateFormat _weekdayFormat = DateFormat('EEEE');
  static final DateFormat _shortWeekdayFormat = DateFormat('E');

  static String getTodayString() {
    return _fullDateFormat.format(DateTime.now());
  }

  static String getTodayStringWithFormat(DateFormat format) {
    return format.format(DateTime.now());
  }

  static String getWeekNumber([DateTime? date]) {
    final d = date ?? DateTime.now();
    final firstDayOfYear = DateTime(d.year, 1, 1);
    final days = d.difference(firstDayOfYear).inDays;
    final weekNumber = ((days + firstDayOfYear.weekday) / 7).ceil();
    return '$weekNumber${getOrdinal(weekNumber)}';
  }

  static String getWeekNumberOrdinal(String dateStr) {
    final date = fromString(dateStr);
    return getWeekNumber(date);
  }

  static String getDayOfWeek([DateTime? date]) {
    final d = date ?? DateTime.now();
    return _weekdayFormat.format(d).toLowerCase();
  }

  static String getMonth([DateTime? date]) {
    final d = date ?? DateTime.now();
    return _monthFormat.format(d).toLowerCase();
  }

  static int getYear([DateTime? date]) {
    final d = date ?? DateTime.now();
    return d.year;
  }

  static String getOrdinal(int n) {
    if (n >= 11 && n <= 13) {
      return '${n}th';
    }
    switch (n % 10) {
      case 1:
        return '${n}st';
      case 2:
        return '${n}nd';
      case 3:
        return '${n}rd';
      default:
        return '${n}th';
    }
  }

  static String getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good Morning';
    } else if (hour < 17) {
      return 'Good Afternoon';
    } else {
      return 'Good Evening';
    }
  }

  static String parseDate(String dateStr) {
    try {
      final date = _fullDateFormat.parse(dateStr);
      return _fullDateFormat.format(date);
    } catch (e) {
      return dateStr;
    }
  }

  static DateTime fromString(String dateStr) {
    try {
      return _fullDateFormat.parse(dateStr);
    } catch (e) {
      try {
        return _exportFormat.parse(dateStr);
      } catch (e) {
        return DateTime.now();
      }
    }
  }

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static bool isToday(DateTime date) {
    return isSameDay(date, DateTime.now());
  }

  static bool isYesterday(DateTime date) {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return isSameDay(date, yesterday);
  }

  static int daysBetween(DateTime from, DateTime to) {
    return to.difference(from).inDays;
  }

  static List<DateTime> getWeekDays([DateTime? referenceDate]) {
    final date = referenceDate ?? DateTime.now();
    final monday = date.subtract(Duration(days: date.weekday - 1));
    return List.generate(7, (i) => monday.add(Duration(days: i)));
  }

  static List<DateTime> getMonthDays(int year, int month) {
    final firstDay = DateTime(year, month, 1);
    final lastDay = DateTime(year, month + 1, 0);
    return List.generate(
      lastDay.day,
      (i) => firstDay.add(Duration(days: i)),
    );
  }

  static String getEmojiForMood(int mood) {
    const emojis = ['😞', '😕', '😐', '😊', '🤩'];
    if (mood < 1 || mood > 5) return emojis[2];
    return emojis[mood - 1];
  }

  static String getMoodLabel(int mood) {
    const labels = ['Awful', 'Bad', 'Okay', 'Good', 'Amazing'];
    if (mood < 1 || mood > 5) return labels[2];
    return labels[mood - 1];
  }

  static String getMoodColorHex(int mood) {
    const colors = ['#F44336', '#FF7043', '#FFB300', '#4CAF82', '#7C6FCD'];
    if (mood < 1 || mood > 5) return colors[2];
    return colors[mood - 1];
  }
}