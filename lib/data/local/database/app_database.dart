import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:uuid/uuid.dart';
import '../../../domain/model/habit.dart';
import '../../../domain/model/habit_entry.dart';
import '../../../domain/model/mood_entry.dart';
import '../../../domain/model/achievement.dart';
import '../../../domain/model/user_stats.dart';
import '../../../core/utils/date_utils.dart' as app_date;

class AppDatabase {
  static final AppDatabase instance = AppDatabase._internal();
  static Database? _database;

  AppDatabase._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'habitflow.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE habits (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        frequency INTEGER NOT NULL,
        category INTEGER NOT NULL,
        iconEmoji TEXT NOT NULL,
        colorHex TEXT NOT NULL,
        xpValue INTEGER DEFAULT 1,
        targetDaysOfWeek TEXT,
        targetDayOfMonth INTEGER DEFAULT 1,
        reminderEnabled INTEGER DEFAULT 0,
        reminderTime TEXT DEFAULT '08:00',
        columnIndex INTEGER DEFAULT 0,
        targetSheet TEXT DEFAULT 'Daily',
        isActive INTEGER DEFAULT 1,
        isOneTimeTask INTEGER DEFAULT 0,
        createdAt INTEGER NOT NULL,
        streak INTEGER DEFAULT 0,
        bestStreak INTEGER DEFAULT 0,
        totalCompletions INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE habit_entries (
        id TEXT PRIMARY KEY,
        habitId TEXT NOT NULL,
        date TEXT NOT NULL,
        dayOfWeek TEXT NOT NULL,
        weekNumber TEXT NOT NULL,
        month TEXT NOT NULL,
        year INTEGER NOT NULL,
        isCompleted INTEGER DEFAULT 0,
        completedAt INTEGER,
        isSynced INTEGER DEFAULT 0,
        syncAttempts INTEGER DEFAULT 0,
        FOREIGN KEY (habitId) REFERENCES habits (id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
        'CREATE INDEX idx_habit_entries_habit_date ON habit_entries (habitId, date)');

    await db.execute('''
      CREATE TABLE mood_entries (
        id TEXT PRIMARY KEY,
        date TEXT UNIQUE NOT NULL,
        mood INTEGER NOT NULL,
        note TEXT,
        activityTags TEXT,
        createdAt INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE achievements (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        iconEmoji TEXT NOT NULL,
        requiredXp INTEGER,
        requiredStreak INTEGER,
        requiredCompletions INTEGER,
        isUnlocked INTEGER DEFAULT 0,
        unlockedAt INTEGER,
        category INTEGER NOT NULL,
        currentProgress INTEGER DEFAULT 0
      )
    ''');

    await _insertDefaultAchievements(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {}

  Future<void> _insertDefaultAchievements(Database db) async {
    for (final achievement in PredefinedAchievements.all) {
      await db.insert('achievements', achievement.toJson());
    }
  }

  Future<int> insertHabit(Habit habit) async {
    final db = await database;
    return await db.insert('habits', habit.toJson());
  }

  Future<int> updateHabit(Habit habit) async {
    final db = await database;
    return await db.update(
      'habits',
      habit.toJson(),
      where: 'id = ?',
      whereArgs: [habit.id],
    );
  }

  Future<int> deleteHabit(String id) async {
    final db = await database;
    return await db.delete(
      'habits',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Habit>> getAllHabits() async {
    final db = await database;
    final maps = await db.query('habits', orderBy: 'createdAt DESC');
    return maps.map((map) => Habit.fromJson(map)).toList();
  }

  Future<List<Habit>> getActiveHabits() async {
    final db = await database;
    final maps = await db.query(
      'habits',
      where: 'isActive = ?',
      whereArgs: [1],
      orderBy: 'createdAt DESC',
    );
    return maps.map((map) => Habit.fromJson(map)).toList();
  }

  Future<Habit?> getHabitById(String id) async {
    final db = await database;
    final maps = await db.query(
      'habits',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Habit.fromJson(maps.first);
  }

  Future<int> insertHabitEntry(HabitEntry entry) async {
    final db = await database;
    return await db.insert(
      'habit_entries',
      entry.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateHabitEntry(HabitEntry entry) async {
    final db = await database;
    return await db.update(
      'habit_entries',
      entry.toJson(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<HabitEntry?> getHabitEntry(String habitId, String date) async {
    final db = await database;
    final maps = await db.query(
      'habit_entries',
      where: 'habitId = ? AND date = ?',
      whereArgs: [habitId, date],
    );
    if (maps.isEmpty) return null;
    return HabitEntry.fromJson(maps.first);
  }

  Future<List<HabitEntry>> getEntriesForDate(String date) async {
    final db = await database;
    final maps = await db.query(
      'habit_entries',
      where: 'date = ?',
      whereArgs: [date],
    );
    return maps.map((map) => HabitEntry.fromJson(map)).toList();
  }

  Future<List<HabitEntry>> getEntriesForHabit(String habitId) async {
    final db = await database;
    final maps = await db.query(
      'habit_entries',
      where: 'habitId = ?',
      whereArgs: [habitId],
      orderBy: 'date DESC',
    );
    return maps.map((map) => HabitEntry.fromJson(map)).toList();
  }

  Future<List<MoodEntry>> getAllMoodEntries() async {
    final db = await database;
    final maps = await db.query(
      'mood_entries',
      orderBy: 'date DESC',
    );
    return maps.map((map) => MoodEntry.fromJson(map)).toList();
  }

  Future<List<HabitEntry>> getUnsyncedEntries() async {
    final db = await database;
    final maps = await db.query(
      'habit_entries',
      where: 'isSynced = ?',
      whereArgs: [0],
    );
    return maps.map((map) => HabitEntry.fromJson(map)).toList();
  }

  Future<void> markEntriesSynced(List<String> ids) async {
    final db = await database;
    await db.update(
      'habit_entries',
      {'isSynced': 1},
      where: 'id IN (${ids.map((_) => '?').join(',')})',
      whereArgs: ids,
    );
  }

  Future<int> insertMoodEntry(MoodEntry entry) async {
    final db = await database;
    return await db.insert(
      'mood_entries',
      entry.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<MoodEntry?> getMoodForDate(String date) async {
    final db = await database;
    final maps = await db.query(
      'mood_entries',
      where: 'date = ?',
      whereArgs: [date],
    );
    if (maps.isEmpty) return null;
    return MoodEntry.fromJson(maps.first);
  }

  Future<List<MoodEntry>> getMoodsForDateRange(
      String from, String to) async {
    final db = await database;
    final maps = await db.query(
      'mood_entries',
      where: 'date >= ? AND date <= ?',
      whereArgs: [from, to],
      orderBy: 'date DESC',
    );
    return maps.map((map) => MoodEntry.fromJson(map)).toList();
  }

  Future<List<Achievement>> getAllAchievements() async {
    final db = await database;
    final maps = await db.query('achievements');
    return maps.map((map) => Achievement.fromJson(map)).toList();
  }

  Future<int> updateAchievement(Achievement achievement) async {
    final db = await database;
    return await db.update(
      'achievements',
      achievement.toJson(),
      where: 'id = ?',
      whereArgs: [achievement.id],
    );
  }

  Future<int> getXpForDate(String date) async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT SUM(h.xpValue) as total
      FROM habit_entries e
      JOIN habits h ON e.habitId = h.id
      WHERE e.date = ? AND e.isCompleted = 1
    ''', [date]);

    return (result.first['total'] as int?) ?? 0;
  }

  Future<int> getCurrentStreak(String habitId) async {
    final db = await database;
    final now = DateTime.now();
    int streak = 0;

    for (int i = 0; i < 365; i++) {
      final date = now.subtract(Duration(days: i));
      final dateStr =
          '${date.day} ${_monthName(date.month)} ${date.year}';
      final entry = await getHabitEntry(habitId, dateStr);
      if (entry != null && entry.isCompleted) {
        streak++;
      } else if (i > 0) {
        break;
      }
    }

    return streak;
  }

  Future<double> getCompletionRateForHabit(String habitId, String fromDate) async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT 
        COUNT(CASE WHEN isCompleted = 1 THEN 1 END) as completed,
        COUNT(*) as total
      FROM habit_entries
      WHERE habitId = ? AND date >= ?
    ''', [habitId, fromDate]);

    final completed = (result.first['completed'] as int?) ?? 0;
    final total = (result.first['total'] as int?) ?? 0;
    
    return total > 0 ? completed / total : 0.0;
  }

  Future<List<DayXp>> getXpForDateRange(String from, String to) async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT e.date, SUM(h.xpValue) as xp, COUNT(CASE WHEN isCompleted = 1 THEN 1 END) as completions
      FROM habit_entries e
      JOIN habits h ON e.habitId = h.id
      WHERE e.date >= ? AND e.date <= ? AND e.isCompleted = 1
      GROUP BY e.date
      ORDER BY e.date ASC
    ''', [from, to]);

    return result.map((r) => DayXp(
      date: r['date'] as String,
      xp: (r['xp'] as int?) ?? 0,
      completions: (r['completions'] as int?) ?? 0,
    )).toList();
  }

  Future<int> getPerfectDaysCount() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT date, COUNT(CASE WHEN isCompleted = 1 THEN 1 END) as completedCount
      FROM habit_entries
      GROUP BY date
      HAVING completedCount >= (SELECT COUNT(*) FROM habits WHERE isActive = 1)
    ''');
    return result.length;
  }

  Future<List<Habit>> getHabitsByFrequency(HabitFrequency frequency) async {
    final db = await database;
    final maps = await db.query(
      'habits',
      where: 'frequency = ? AND isActive = ?',
      whereArgs: [frequency.index, 1],
      orderBy: 'createdAt DESC',
    );
    return maps.map((map) => Habit.fromJson(map)).toList();
  }

  Future<List<Habit>> getHabitsWithColumnIndex() async {
    final db = await database;
    final maps = await db.query(
      'habits',
      where: 'isActive = ? AND columnIndex > -1',
      whereArgs: [1],
      orderBy: 'columnIndex ASC',
    );
    return maps.map((map) => Habit.fromJson(map)).toList();
  }

  Future<List<Achievement>> getUnlockedAchievements() async {
    final db = await database;
    final maps = await db.query(
      'achievements',
      where: 'isUnlocked = ?',
      whereArgs: [1],
    );
    return maps.map((map) => Achievement.fromJson(map)).toList();
  }

  Future<int> getUnlockedAchievementsCount() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT COUNT(*) as count FROM achievements WHERE isUnlocked = 1
    ''');
    return (result.first['count'] as int?) ?? 0;
  }

  String _monthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return months[month - 1];
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }

  Future<void> quickMarkHabitCompleted(String habitId, String date) async {
    final db = await database;
    final entry = await getHabitEntry(habitId, date);
    
    if (entry != null) {
      await db.update(
        'habit_entries',
        {'isCompleted': 1, 'completedAt': DateTime.now().millisecondsSinceEpoch, 'isSynced': 0},
        where: 'id = ?',
        whereArgs: [entry.id],
      );
    } else {
      final now = DateTime.now();
      final dateObj = app_date.DateUtils.fromString(date);
      final newEntry = HabitEntry(
        id: const Uuid().v4(),
        habitId: habitId,
        date: date,
        dayOfWeek: app_date.DateUtils.getDayOfWeek(dateObj),
        weekNumber: app_date.DateUtils.getWeekNumber(dateObj),
        month: app_date.DateUtils.getMonth(dateObj),
        year: app_date.DateUtils.getYear(dateObj),
        isCompleted: true,
        completedAt: now,
        isSynced: false,
      );
      await insertHabitEntry(newEntry);
    }
    
    await db.rawUpdate('''
      UPDATE habits 
      SET streak = streak + 1, 
          totalCompletions = totalCompletions + 1,
          bestStreak = MAX(bestStreak, streak + 1)
      WHERE id = ?
    ''', [habitId]);
  }

  Future<void> quickMarkHabitUncompleted(String habitId, String date) async {
    final db = await database;
    final entry = await getHabitEntry(habitId, date);
    
    if (entry != null) {
      await db.update(
        'habit_entries',
        {'isCompleted': 0, 'completedAt': null, 'isSynced': 0},
        where: 'id = ?',
        whereArgs: [entry.id],
      );
    }
    
    await db.rawUpdate('''
      UPDATE habits 
      SET streak = MAX(0, streak - 1)
      WHERE id = ?
    ''', [habitId]);
  }

  Future<List<Map<String, dynamic>>> getTodayHabitsWithStatus() async {
    final db = await database;
    final today = app_date.DateUtils.getTodayString();
    
    return await db.rawQuery('''
      SELECT h.id, h.name, h.iconEmoji, h.xpValue, h.streak, h.category,
             COALESCE(e.isCompleted, 0) as isCompleted
      FROM habits h
      LEFT JOIN habit_entries e ON h.id = e.habitId AND e.date = ?
      WHERE h.isActive = 1
      ORDER BY h.columnIndex ASC
    ''', [today]);
  }

  Future<int> getTodayCompletionsCount() async {
    final db = await database;
    final today = app_date.DateUtils.getTodayString();
    
    final result = await db.rawQuery('''
      SELECT COUNT(*) as count
      FROM habit_entries e
      JOIN habits h ON e.habitId = h.id
      WHERE e.date = ? AND e.isCompleted = 1 AND h.isActive = 1
    ''', [today]);
    
    return (result.first['count'] as int?) ?? 0;
  }

  Future<int> getTodayTotalHabitsCount() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT COUNT(*) as count FROM habits WHERE isActive = 1
    ''');
    
    return (result.first['count'] as int?) ?? 0;
  }

  Future<int> getTodayXp() async {
    final db = await database;
    final today = app_date.DateUtils.getTodayString();
    
    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(h.xpValue), 0) as xp
      FROM habit_entries e
      JOIN habits h ON e.habitId = h.id
      WHERE e.date = ? AND e.isCompleted = 1
    ''', [today]);
    
    return (result.first['xp'] as int?) ?? 0;
  }
}