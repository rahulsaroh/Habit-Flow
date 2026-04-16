import 'package:flutter_test/flutter_test.dart';
import 'package:habit_flow/core/gamification/xp_engine.dart';
import 'package:habit_flow/domain/model/habit.dart';
import 'package:habit_flow/domain/model/habit_entry.dart';

void main() {
  group('XpEngine', () {
    late XpEngine xpEngine;

    setUp(() {
      xpEngine = XpEngine();
    });

    test('calculateXpForCompletion returns base XP for new habit', () async {
      final habit = Habit(
        id: 'test',
        name: 'Test Habit',
        frequency: HabitFrequency.daily,
        category: HabitCategory.health,
        iconEmoji: '💚',
        colorHex: '#4CAF82',
        xpValue: 1,
        createdAt: DateTime.now(),
      );

      final xp = await xpEngine.calculateXpForCompletion(
        habit: habit,
        currentStreak: 0,
        isPerfectDay: false,
        isPerfectWeek: false,
        completedAt: DateTime.now(),
        moodLoggedToday: false,
      );

      expect(xp, equals(1));
    });

    test('calculateXpForCompletion applies streak bonus', () async {
      final habit = Habit(
        id: 'test',
        name: 'Test Habit',
        frequency: HabitFrequency.daily,
        category: HabitCategory.health,
        iconEmoji: '💚',
        colorHex: '#4CAF82',
        xpValue: 10,
        createdAt: DateTime.now(),
      );

      final xp = await xpEngine.calculateXpForCompletion(
        habit: habit,
        currentStreak: 5,
        isPerfectDay: false,
        isPerfectWeek: false,
        completedAt: DateTime.now(),
        moodLoggedToday: false,
      );

      expect(xp, greaterThan(10));
    });

    test('calculateXpForCompletion adds perfect day bonus', () async {
      final habit = Habit(
        id: 'test',
        name: 'Test Habit',
        frequency: HabitFrequency.daily,
        category: HabitCategory.health,
        iconEmoji: '💚',
        colorHex: '#4CAF82',
        xpValue: 1,
        createdAt: DateTime.now(),
      );

      final xp = await xpEngine.calculateXpForCompletion(
        habit: habit,
        currentStreak: 0,
        isPerfectDay: true,
        isPerfectWeek: false,
        completedAt: DateTime.now(),
        moodLoggedToday: false,
      );

      expect(xp, equals(6)); // 1 base + 5 perfect day bonus
    });

    test('calculateXpForCompletion adds perfect week bonus', () async {
      final habit = Habit(
        id: 'test',
        name: 'Test Habit',
        frequency: HabitFrequency.daily,
        category: HabitCategory.health,
        iconEmoji: '💚',
        colorHex: '#4CAF82',
        xpValue: 1,
        createdAt: DateTime.now(),
      );

      final xp = await xpEngine.calculateXpForCompletion(
        habit: habit,
        currentStreak: 0,
        isPerfectDay: false,
        isPerfectWeek: true,
        completedAt: DateTime.now(),
        moodLoggedToday: false,
      );

      expect(xp, equals(26)); // 1 base + 25 perfect week bonus
    });

    test('calculateXpForCompletion adds early completion bonus', () async {
      final habit = Habit(
        id: 'test',
        name: 'Test Habit',
        frequency: HabitFrequency.daily,
        category: HabitCategory.health,
        iconEmoji: '💚',
        colorHex: '#4CAF82',
        xpValue: 1,
        createdAt: DateTime.now(),
      );

      final earlyTime = DateTime(2024, 1, 1, 9, 0);

      final xp = await xpEngine.calculateXpForCompletion(
        habit: habit,
        currentStreak: 0,
        isPerfectDay: false,
        isPerfectWeek: false,
        completedAt: earlyTime,
        moodLoggedToday: false,
      );

      expect(xp, equals(2)); // 1 base + 1 early bonus
    });

    test('calculateXpForCompletion adds mood bonus', () async {
      final habit = Habit(
        id: 'test',
        name: 'Test Habit',
        frequency: HabitFrequency.daily,
        category: HabitCategory.health,
        iconEmoji: '💚',
        colorHex: '#4CAF82',
        xpValue: 1,
        createdAt: DateTime.now(),
      );

      final xp = await xpEngine.calculateXpForCompletion(
        habit: habit,
        currentStreak: 0,
        isPerfectDay: false,
        isPerfectWeek: false,
        completedAt: DateTime.now(),
        moodLoggedToday: true,
      );

      expect(xp, equals(3)); // 1 base + 2 mood bonus
    });

    test('calculateXpForCompletion combines all bonuses', () async {
      final habit = Habit(
        id: 'test',
        name: 'Test Habit',
        frequency: HabitFrequency.daily,
        category: HabitCategory.health,
        iconEmoji: '💚',
        colorHex: '#4CAF82',
        xpValue: 10,
        createdAt: DateTime.now(),
      );

      final earlyTime = DateTime(2024, 1, 1, 9, 0);

      final xp = await xpEngine.calculateXpForCompletion(
        habit: habit,
        currentStreak: 5,
        isPerfectDay: true,
        isPerfectWeek: true,
        completedAt: earlyTime,
        moodLoggedToday: true,
      );

      expect(xp, greaterThan(10));
    });
  });

  group('LevelSystem', () {
    test('getLevelForXp returns correct level for XP', () {
      expect(LevelSystem.getLevelForXp(0).level, equals(1));
      expect(LevelSystem.getLevelForXp(50).level, equals(1));
      expect(LevelSystem.getLevelForXp(100).level, equals(2));
      expect(LevelSystem.getLevelForXp(250).level, equals(3));
      expect(LevelSystem.getLevelForXp(500).level, equals(4));
      expect(LevelSystem.getLevelForXp(1000).level, equals(5));
      expect(LevelSystem.getLevelForXp(2000).level, equals(6));
      expect(LevelSystem.getLevelForXp(4000).level, equals(7));
      expect(LevelSystem.getLevelForXp(8000).level, equals(8));
    });

    test('getLevelForXp returns level name correctly', () {
      expect(LevelSystem.getLevelForXp(0).name, equals('Beginner'));
      expect(LevelSystem.getLevelForXp(100).name, equals('Consistent'));
      expect(LevelSystem.getLevelForXp(250).name, equals('Dedicated'));
      expect(LevelSystem.getLevelForXp(500).name, equals('Disciplined'));
      expect(LevelSystem.getLevelForXp(1000).name, equals('Master'));
      expect(LevelSystem.getLevelForXp(2000).name, equals('Elite'));
      expect(LevelSystem.getLevelForXp(4000).name, equals('Champion'));
      expect(LevelSystem.getLevelForXp(8000).name, equals('Legend'));
    });

    test('getCurrentLevel returns correct level number', () {
      expect(LevelSystem.getCurrentLevel(0), equals(1));
      expect(LevelSystem.getCurrentLevel(100), equals(2));
      expect(LevelSystem.getCurrentLevel(10000), equals(8));
    });

    test('getXpToNextLevel returns correct XP needed', () {
      expect(LevelSystem.getXpToNextLevel(0), equals(100));
      expect(LevelSystem.getXpToNextLevel(50), equals(50));
      expect(LevelSystem.getXpToNextLevel(100), equals(150));
      expect(LevelSystem.getXpToNextLevel(250), equals(250));
      expect(LevelSystem.getXpToNextLevel(8000), equals(0));
    });

    test('didLevelUp detects level up correctly', () {
      expect(LevelSystem.didLevelUp(0, 50), isFalse);
      expect(LevelSystem.didLevelUp(50, 99), isFalse);
      expect(LevelSystem.didLevelUp(50, 100), isTrue);
      expect(LevelSystem.didLevelUp(249, 250), isTrue);
      expect(LevelSystem.didLevelUp(499, 500), isTrue);
    });
  });

  group('StreakCalculator', () {
    test('calculateStreak returns 0 for empty entries', () async {
      final streak = await StreakCalculator.calculateStreak([]);
      expect(streak, equals(0));
    });

    test('calculateStreak returns 0 for entries not today or yesterday', () async {
      final entries = [
        HabitEntry(
          id: '1',
          habitId: 'habit1',
          date: '10 January 2024',
          dayOfWeek: 'wednesday',
          weekNumber: '2nd',
          month: 'january',
          year: 2024,
          isCompleted: true,
        ),
      ];

      final streak = await StreakCalculator.calculateStreak(entries);
      expect(streak, equals(0));
    });

    test('calculateStreak breaks on gap', () async {
      final entries = [
        HabitEntry(
          id: '1',
          habitId: 'habit1',
          date: '15 January 2024',
          dayOfWeek: 'monday',
          weekNumber: '1st',
          month: 'january',
          year: 2024,
          isCompleted: true,
        ),
        HabitEntry(
          id: '2',
          habitId: 'habit1',
          date: '10 January 2024',
          dayOfWeek: 'wednesday',
          weekNumber: '2nd',
          month: 'january',
          year: 2024,
          isCompleted: true,
        ),
      ];

      final streak = await StreakCalculator.calculateStreak(entries);
      expect(streak, lessThanOrEqualTo(1));
    });
  });

  group('AchievementEngine', () {
    test('allAchievements returns correct count', () {
      final engine = AchievementEngine();
      expect(engine.allAchievements.length, equals(17));
    });

    test('checkAndUnlockAchievements returns newly unlocked', () {
      final engine = AchievementEngine();
      
      final data = AchievementCheckData(
        totalCompletions: 10,
        currentStreak: 7,
        perfectDays: 5,
        habitCount: 10,
        totalXp: 200,
        currentLevel: 3,
      );

      final unlocked = engine.checkAndUnlockAchievements(data);
      expect(unlocked, isNotEmpty);
    });
  });
}

String _monthName(int month) {
  const months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];
  return months[month - 1];
}
