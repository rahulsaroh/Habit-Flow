import 'package:flutter_test/flutter_test.dart';
import 'package:habit_flow/core/utils/date_utils.dart';

void main() {
  group('DateUtils', () {
    test('getTodayString returns correct format', () {
      final today = DateUtils.getTodayString();
      expect(today, isNotEmpty);
      expect(today, matches(RegExp(r'\d{1,2} \w+ \d{4}')));
    });

    test('getWeekNumber returns valid week number', () {
      final weekNum = DateUtils.getWeekNumber();
      expect(weekNum, isNotEmpty);
      expect(weekNum, matches(RegExp(r'\d+st|\d+nd|\d+rd|\d+th')));
    });

    test('getDayOfWeek returns lowercase day', () {
      final day = DateUtils.getDayOfWeek();
      final validDays = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
      expect(validDays.contains(day), isTrue);
    });

    test('getMonth returns lowercase month', () {
      final month = DateUtils.getMonth();
      final validMonths = ['january', 'february', 'march', 'april', 'may', 'june', 'july', 'august', 'september', 'october', 'november', 'december'];
      expect(validMonths.contains(month), isTrue);
    });

    test('getYear returns current year', () {
      final year = DateUtils.getYear();
      expect(year, equals(DateTime.now().year));
    });

    test('getOrdinal returns correct ordinals', () {
      expect(DateUtils.getOrdinal(1), equals('1st'));
      expect(DateUtils.getOrdinal(2), equals('2nd'));
      expect(DateUtils.getOrdinal(3), equals('3rd'));
      expect(DateUtils.getOrdinal(4), equals('4th'));
      expect(DateUtils.getOrdinal(11), equals('11th'));
      expect(DateUtils.getOrdinal(12), equals('12th'));
      expect(DateUtils.getOrdinal(13), equals('13th'));
      expect(DateUtils.getOrdinal(21), equals('21st'));
      expect(DateUtils.getOrdinal(22), equals('22nd'));
      expect(DateUtils.getOrdinal(23), equals('23rd'));
    });

    test('getGreeting returns appropriate greeting based on time', () {
      final greeting = DateUtils.getGreeting();
      final validGreetings = ['Good Morning', 'Good Afternoon', 'Good Evening'];
      expect(validGreetings.contains(greeting), isTrue);
    });

    test('isSameDay correctly compares dates', () {
      final date1 = DateTime(2024, 1, 15);
      final date2 = DateTime(2024, 1, 15);
      final date3 = DateTime(2024, 1, 16);
      
      expect(DateUtils.isSameDay(date1, date2), isTrue);
      expect(DateUtils.isSameDay(date1, date3), isFalse);
    });

    test('isToday correctly identifies today', () {
      expect(DateUtils.isToday(DateTime.now()), isTrue);
      expect(DateUtils.isToday(DateTime.now().subtract(const Duration(days: 1))), isFalse);
    });

    test('isYesterday correctly identifies yesterday', () {
      expect(DateUtils.isYesterday(DateTime.now().subtract(const Duration(days: 1))), isTrue);
      expect(DateUtils.isYesterday(DateTime.now()), isFalse);
    });

    test('daysBetween calculates correct difference', () {
      final from = DateTime(2024, 1, 1);
      final to = DateTime(2024, 1, 10);
      expect(DateUtils.daysBetween(from, to), equals(9));
      expect(DateUtils.daysBetween(to, from), equals(-9));
    });

    test('getWeekDays returns 7 days starting Monday', () {
      final weekDays = DateUtils.getWeekDays();
      expect(weekDays.length, equals(7));
      expect(weekDays.first.weekday, equals(DateTime.monday));
    });

    test('getMonthDays returns correct number of days', () {
      final janDays = DateUtils.getMonthDays(2024, 1);
      final febDays = DateUtils.getMonthDays(2024, 2);
      final decDays = DateUtils.getMonthDays(2024, 12);
      
      expect(janDays.length, equals(31));
      expect(febDays.length, equals(29)); // 2024 is a leap year
      expect(decDays.length, equals(31));
    });

    test('fromString parses date string correctly', () {
      final dateStr = '15 January 2024';
      final parsed = DateUtils.fromString(dateStr);
      expect(parsed.day, equals(15));
      expect(parsed.month, equals(1));
      expect(parsed.year, equals(2024));
    });

    test('getEmojiForMood returns correct emoji', () {
      expect(DateUtils.getEmojiForMood(1), equals('😞'));
      expect(DateUtils.getEmojiForMood(2), equals('😕'));
      expect(DateUtils.getEmojiForMood(3), equals('😐'));
      expect(DateUtils.getEmojiForMood(4), equals('😊'));
      expect(DateUtils.getEmojiForMood(5), equals('🤩'));
    });

    test('getEmojiForMood handles out of range', () {
      expect(DateUtils.getEmojiForMood(0), equals('😐'));
      expect(DateUtils.getEmojiForMood(6), equals('😐'));
      expect(DateUtils.getEmojiForMood(-1), equals('😐'));
    });

    test('getMoodLabel returns correct label', () {
      expect(DateUtils.getMoodLabel(1), equals('Awful'));
      expect(DateUtils.getMoodLabel(3), equals('Okay'));
      expect(DateUtils.getMoodLabel(5), equals('Amazing'));
    });

    test('getMoodLabel handles out of range', () {
      expect(DateUtils.getMoodLabel(0), equals('Okay'));
      expect(DateUtils.getMoodLabel(6), equals('Okay'));
    });

    test('getMoodColorHex returns correct color hex', () {
      expect(DateUtils.getMoodColorHex(1), equals('#F44336'));
      expect(DateUtils.getMoodColorHex(3), equals('#FFB300'));
      expect(DateUtils.getMoodColorHex(5), equals('#7C6FCD'));
    });

    test('getMoodColorHex handles out of range', () {
      expect(DateUtils.getMoodColorHex(0), equals('#FFB300'));
      expect(DateUtils.getMoodColorHex(6), equals('#FFB300'));
    });
  });
}
