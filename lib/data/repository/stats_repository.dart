import '../local/database/app_database.dart';
import '../../domain/model/habit.dart';
import '../../domain/model/user_stats.dart';
import '../../domain/model/achievement.dart';
import 'preferences_repository.dart';

class StatsRepository {
  final AppDatabase _db;
  final PreferencesRepository _prefs;

  StatsRepository(this._db, this._prefs);

  Future<UserStats> getUserStats() async {
    final totalXp = await _calculateTotalXp();
    final currentLevel = UserStats.getLevelFromXp(totalXp);
    final levelName = UserStats.getLevelName(currentLevel);
    final currentStreak = await _calculateCurrentStreak();
    final longestStreak = await _calculateLongestStreak();
    final totalHabitsCompleted = await _calculateTotalCompletions();
    final perfectDays = await _calculatePerfectDays();
    final joinedDate = await _getJoinedDate();

    return UserStats(
      totalXp: totalXp,
      currentLevel: currentLevel,
      levelName: levelName,
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      totalHabitsCompleted: totalHabitsCompleted,
      perfectDays: perfectDays,
      joinedDate: joinedDate,
    );
  }

  Future<List<DayXp>> getXpHistory(int days) async {
    final now = DateTime.now();
    final history = <DayXp>[];

    for (int i = 0; i < days; i++) {
      final date = now.subtract(Duration(days: i));
      final dateStr = '${date.day} ${_monthName(date.month)} ${date.year}';
      final xp = await _db.getXpForDate(dateStr);
      final entries = await _db.getEntriesForDate(dateStr);
      final completions = entries.where((e) => e.isCompleted).length;
      
      history.add(DayXp(date: dateStr, xp: xp));
    }

    return history;
  }

  Future<List<DayCompletion>> getCompletionCalendar(int year, int month) async {
    final firstDay = DateTime(year, month, 1);
    final lastDay = DateTime(year, month + 1, 0);
    final habits = await _db.getActiveHabits();
    final completions = <DayCompletion>[];

    for (int day = 1; day <= lastDay.day; day++) {
      final date = DateTime(year, month, day);
      final dateStr = '${date.day} ${_monthName(date.month)} ${date.year}';
      final entries = await _db.getEntriesForDate(dateStr);
      final completed = entries.where((e) => e.isCompleted).length;
      final total = habits.where((h) => _shouldCompleteOnDate(h, date)).length;

      completions.add(DayCompletion(
        date: dateStr,
        completed: completed,
        total: total,
        xp: completed > 0 ? await _db.getXpForDate(dateStr) : 0,
      ));
    }

    return completions;
  }

  Future<List<Achievement>> checkAndUnlockAchievements() async {
    final achievements = await _db.getAllAchievements();
    final unlocked = <Achievement>[];
    final totalXp = await _calculateTotalXp();
    final totalCompletions = await _calculateTotalCompletions();
    final longestStreak = await _calculateLongestStreak();
    final currentLevel = UserStats.getLevelFromXp(totalXp);
    final habits = await _db.getAllHabits();

    for (final achievement in achievements) {
      if (achievement.isUnlocked) continue;

      bool shouldUnlock = false;

      if (achievement.requiredXp != null && totalXp >= achievement.requiredXp!) {
        shouldUnlock = true;
      }
      if (achievement.requiredStreak != null && longestStreak >= achievement.requiredStreak!) {
        shouldUnlock = true;
      }
      if (achievement.requiredCompletions != null && totalCompletions >= achievement.requiredCompletions!) {
        shouldUnlock = true;
      }

      if (achievement.id == 'level_up' && currentLevel >= 2) {
        shouldUnlock = true;
      }
      if (achievement.id == 'legend' && currentLevel >= 5) {
        shouldUnlock = true;
      }
      if (achievement.id == 'habit_hero' && habits.length >= 10) {
        shouldUnlock = true;
      }
      if (achievement.id == 'first_step' && totalCompletions >= 1) {
        shouldUnlock = true;
      }

      if (shouldUnlock) {
        final unlockedAchievement = achievement.copyWith(
          isUnlocked: true,
          unlockedAt: DateTime.now(),
        );
        await _db.updateAchievement(unlockedAchievement);
        unlocked.add(unlockedAchievement);

        await _prefs.setTotalXp(totalXp);
        await _prefs.setCurrentLevel(currentLevel);
      }
    }

    return unlocked;
  }

  Future<int> _calculateTotalXp() async {
    final db = await _db.database;
    final result = await db.rawQuery('''
      SELECT SUM(h.xpValue) as total
      FROM habit_entries e
      JOIN habits h ON e.habitId = h.id
      WHERE e.isCompleted = 1
    ''');
    return (result.first['total'] as int?) ?? 0;
  }

  Future<int> _calculateCurrentStreak() async {
    final now = DateTime.now();
    int streak = 0;

    for (int i = 0; i < 365; i++) {
      final date = now.subtract(Duration(days: i));
      final dateStr = '${date.day} ${_monthName(date.month)} ${date.year}';
      final entries = await _db.getEntriesForDate(dateStr);
      final habits = await _db.getActiveHabits();

      final completedCount = entries.where((e) => e.isCompleted).length;
      final requiredCount = habits.where((h) => _shouldCompleteOnDate(h, date)).length;

      if (requiredCount > 0 && completedCount >= requiredCount) {
        streak++;
      } else if (i > 0) {
        break;
      }
    }

    return streak;
  }

  Future<int> _calculateLongestStreak() async {
    return await _prefs.getLongestStreak();
  }

  Future<int> _calculateTotalCompletions() async {
    final db = await _db.database;
    final result = await db.rawQuery('''
      SELECT COUNT(*) as total
      FROM habit_entries
      WHERE isCompleted = 1
    ''');
    return (result.first['total'] as int?) ?? 0;
  }

  Future<int> _calculatePerfectDays() async {
    final db = await _db.database;
    final result = await db.rawQuery('''
      SELECT date, COUNT(*) as totalCompleted,
             (SELECT COUNT(*) FROM habits WHERE isActive = 1) as totalHabits
      FROM habit_entries
      WHERE isCompleted = 1
      GROUP BY date
      HAVING totalCompleted >= totalHabits AND totalHabits > 0
    ''');
    return result.length;
  }

  Future<DateTime> _getJoinedDate() async {
    final habits = await _db.getAllHabits();
    if (habits.isEmpty) return DateTime.now();
    
    final oldest = habits.reduce((a, b) => 
        a.createdAt.isBefore(b.createdAt) ? a : b);
    return oldest.createdAt;
  }

  bool _shouldCompleteOnDate(Habit habit, DateTime date) {
    switch (habit.frequency.index) {
      case 0: // daily
        return true;
      case 1: // weekly
        return habit.targetDaysOfWeek.contains(date.weekday);
      case 2: // monthly
        return date.day == habit.targetDayOfMonth;
      default:
        return true;
    }
  }

  String _monthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }
}
