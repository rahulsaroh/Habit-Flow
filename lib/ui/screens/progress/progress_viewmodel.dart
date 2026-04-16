import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/local/database/app_database.dart';
import '../../../data/repository/stats_repository.dart';
import '../../../domain/model/habit.dart';
import '../../../domain/model/habit_entry.dart';
import '../../../domain/model/mood_entry.dart';
import '../../../domain/model/user_stats.dart';
import '../../../core/utils/date_utils.dart' as app_date;

enum DateRange { week, month, threeMonths }

final progressViewModelProvider = ChangeNotifierProvider((ref) {
  return ProgressViewModel(ref);
});

class ProgressViewModel extends ChangeNotifier {
  final Ref _ref;

  DateRange _selectedRange = DateRange.week;
  OverviewStats _overviewStats = const OverviewStats();
  List<DayCompletion> _heatmapData = [];
  List<DayXp> _xpHistory = [];
  List<HabitStats> _habitPerformance = [];
  MoodCorrelationData? _moodCorrelation;
  Map<HabitCategory, double> _categoryBreakdown = {};
  List<PerfectDay> _perfectDays = [];
  bool _isLoading = false;
  int _currentLevel = 1;
  int _currentXp = 0;
  int _xpToNextLevel = 500;

  DateRange get selectedRange => _selectedRange;
  OverviewStats get overviewStats => _overviewStats;
  List<DayCompletion> get heatmapData => _heatmapData;
  List<DayXp> get xpHistory => _xpHistory;
  List<HabitStats> get habitPerformance => _habitPerformance;
  MoodCorrelationData? get moodCorrelation => _moodCorrelation;
  Map<HabitCategory, double> get categoryBreakdown => _categoryBreakdown;
  List<PerfectDay> get perfectDays => _perfectDays;
  bool get isLoading => _isLoading;
  int get currentLevel => _currentLevel;
  int get currentXp => _currentXp;
  int get xpToNextLevel => _xpToNextLevel;

  String get levelName {
    if (_currentLevel <= 2) return 'Beginner';
    if (_currentLevel <= 5) return 'Consistent';
    if (_currentLevel <= 10) return 'Dedicated';
    if (_currentLevel <= 20) return 'Expert';
    return 'Master';
  }

  ProgressViewModel(this._ref) {
    loadProgressData();
  }

  Future<void> loadProgressData() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = _ref.read(appDatabaseProvider);
      final days = _getDaysForRange();
      
      await _loadOverviewStats(db, days);
      await _loadHeatmapData(db, days);
      await _loadXpHistory(db, days);
      await _loadHabitPerformance(db, days);
      await _loadMoodCorrelation(db, days);
      await _loadCategoryBreakdown(db, days);
      await _loadPerfectDays(db, days);
      _calculateLevel();
    } catch (e) {
      debugPrint('Error loading progress data: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  int _getDaysForRange() {
    switch (_selectedRange) {
      case DateRange.week:
        return 7;
      case DateRange.month:
        return 30;
      case DateRange.threeMonths:
        return 90;
    }
  }

  Future<void> _loadOverviewStats(AppDatabase db, int days) async {
    final now = DateTime.now();
    final from = now.subtract(Duration(days: days));
    
    final totalCompleted = await _getTotalCompletions(db, from, now);
    final completionRate = await _getCompletionRate(db, from, now);
    final bestStreak = await _getBestStreak(db);
    final lastPeriodCompleted = await _getTotalCompletions(
      db,
      from.subtract(Duration(days: days)),
      from,
    );
    
    final percentChange = lastPeriodCompleted > 0 
        ? ((totalCompleted - lastPeriodCompleted) / lastPeriodCompleted * 100).round()
        : 0;

    _overviewStats = OverviewStats(
      totalCompletions: totalCompleted,
      completionRate: completionRate,
      bestStreak: bestStreak,
      percentChange: percentChange,
    );
  }

  Future<int> _getTotalCompletions(AppDatabase db, DateTime from, DateTime to) async {
    final fromStr = _formatDate(from);
    final toStr = _formatDate(to);
    final entries = await db.getXpForDateRange(fromStr, toStr);
    int total = 0;
    for (final e in entries) {
      total += e.completions;
    }
    return total;
  }

  Future<int> _getCompletionRate(AppDatabase db, DateTime from, DateTime to) async {
    final fromStr = _formatDate(from);
    final toStr = _formatDate(to);
    final entries = await db.getXpForDateRange(fromStr, toStr);
    
    final habits = await db.getActiveHabits();
    final totalExpected = habits.length * to.difference(from).inDays;
    
    if (totalExpected == 0) return 0;
    
    int totalCompleted = 0;
    for (final e in entries) {
      totalCompleted += e.completions;
    }
    return (totalCompleted / totalExpected * 100).round();
  }

  Future<int> _getBestStreak(AppDatabase db) async {
    final habits = await db.getActiveHabits();
    int bestStreak = 0;
    
    for (final habit in habits) {
      final streak = await db.getCurrentStreak(habit.id);
      if (streak > bestStreak) bestStreak = streak;
    }
    
    return bestStreak;
  }

  Future<void> _loadHeatmapData(AppDatabase db, int days) async {
    final now = DateTime.now();
    final startDate = now.subtract(Duration(days: days - 1));
    final data = <DayCompletion>[];
    
    for (int i = 0; i < days; i++) {
      final date = startDate.add(Duration(days: i));
      final dateStr = _formatDate(date);
      
      final entries = await db.getEntriesForDate(dateStr);
      final habits = await db.getActiveHabits();
      
      final completed = entries.where((e) => e.isCompleted).length;
      final total = habits.length;
      final xp = await db.getXpForDate(dateStr);
      
      data.add(DayCompletion(
        date: date,
        completedCount: completed,
        totalCount: total,
        xpEarned: xp,
      ));
    }
    
    _heatmapData = data;
  }

  Future<void> _loadXpHistory(AppDatabase db, int days) async {
    final now = DateTime.now();
    final from = now.subtract(Duration(days: days));
    final fromStr = _formatDate(from);
    final toStr = _formatDate(now);
    
    _xpHistory = await db.getXpForDateRange(fromStr, toStr);
  }

  Future<void> _loadHabitPerformance(AppDatabase db, int days) async {
    final now = DateTime.now();
    final from = now.subtract(Duration(days: days));
    
    final habits = await db.getActiveHabits();
    final performance = <HabitStats>[];
    
    for (final habit in habits) {
      final completionRate = await db.getCompletionRateForHabit(
        habit.id,
        _formatDate(from),
      );
      
      final currentStreak = await db.getCurrentStreak(habit.id);
      final totalCompletions = habit.totalCompletions;
      
      performance.add(HabitStats(
        habit: habit,
        completionRate: (completionRate * 100).round(),
        currentStreak: currentStreak,
        bestStreak: habit.bestStreak,
        totalCompletions: totalCompletions,
        startedAt: habit.createdAt,
      ));
    }
    
    _habitPerformance = performance;
  }

  Future<void> _loadMoodCorrelation(AppDatabase db, int days) async {
    final now = DateTime.now();
    final from = now.subtract(Duration(days: days));
    final fromStr = _formatDate(from);
    final toStr = _formatDate(now);
    
    final moods = await db.getMoodsForDateRange(fromStr, toStr);
    final entries = await db.getXpForDateRange(fromStr, toStr);
    
    _moodCorrelation = MoodCorrelationData(
      moodByDay: {for (var m in moods) m.date: m.mood},
      completionsByDay: {for (var e in entries) e.date: e.completions},
    );
  }

  Future<void> _loadCategoryBreakdown(AppDatabase db, int days) async {
    final now = DateTime.now();
    final from = now.subtract(Duration(days: days));
    final fromStr = _formatDate(from);
    final toStr = _formatDate(now);
    
    final entries = await db.getXpForDateRange(fromStr, toStr);
    final habits = await db.getActiveHabits();
    
    final categoryCompletions = <HabitCategory, int>{};
    for (final habit in habits) {
      categoryCompletions[habit.category] = 0;
    }
    
    for (final entry in entries) {
      for (final habit in habits) {
        categoryCompletions[habit.category] = 
            (categoryCompletions[habit.category] ?? 0) + 1;
      }
    }
    
    int total = 0;
    for (final e in entries) {
      total += e.completions;
    }
    if (total > 0) {
      _categoryBreakdown = {
        for (var entry in categoryCompletions.entries)
          entry.key: (entry.value / total * 100),
      };
    }
  }

  Future<void> _loadPerfectDays(AppDatabase db, int days) async {
    final now = DateTime.now();
    final from = now.subtract(Duration(days: days));
    final fromStr = _formatDate(from);
    final toStr = _formatDate(now);
    
    final entries = await db.getXpForDateRange(fromStr, toStr);
    final habits = await db.getActiveHabits();
    final perfect = <PerfectDay>[];
    
    for (final entry in entries) {
      if (entry.completions >= habits.length && habits.isNotEmpty) {
        perfect.add(PerfectDay(
          date: app_date.DateUtils.fromString(entry.date),
          completions: entry.completions,
        ));
      }
    }
    
    _perfectDays = perfect;
  }

  void _calculateLevel() {
    _currentXp = _overviewStats.totalCompletions * 10;
    _currentLevel = (_currentXp / 500).floor() + 1;
    _xpToNextLevel = _currentLevel * 500 - _currentXp;
  }

  void setDateRange(DateRange range) {
    _selectedRange = range;
    loadProgressData();
  }

  String _formatDate(DateTime date) {
    return '${date.day} ${app_date.DateUtils.getMonth(date)} ${date.year}';
  }

  String? generateInsight() {
    if (_moodCorrelation == null) return null;
    
    final goodMoodDays = _moodCorrelation!.moodByDay.entries
        .where((e) => e.value.score >= 4)
        .map((e) => e.key)
        .toSet();
    
    final avgCompletionsOnGoodMoodDays = goodMoodDays.isEmpty ? 0 : 
        goodMoodDays.map((d) => _moodCorrelation!.completionsByDay[d] ?? 0)
        .reduce((a, b) => a + b) ~/ goodMoodDays.length;
    
    if (avgCompletionsOnGoodMoodDays >= 3) {
      return 'You complete more habits on days you feel 😊 Good or better';
    }
    
    return null;
  }
}

class OverviewStats {
  final int totalCompletions;
  final int completionRate;
  final int bestStreak;
  final int percentChange;

  const OverviewStats({
    this.totalCompletions = 0,
    this.completionRate = 0,
    this.bestStreak = 0,
    this.percentChange = 0,
  });
}

class DayCompletion {
  final DateTime date;
  final int completedCount;
  final int totalCount;
  final int xpEarned;

  const DayCompletion({
    required this.date,
    required this.completedCount,
    required this.totalCount,
    required this.xpEarned,
  });

  double get completionPercent => 
      totalCount > 0 ? completedCount / totalCount : 0;
}

class HabitStats {
  final Habit habit;
  final int completionRate;
  final int currentStreak;
  final int bestStreak;
  final int totalCompletions;
  final DateTime startedAt;

  const HabitStats({
    required this.habit,
    required this.completionRate,
    required this.currentStreak,
    required this.bestStreak,
    required this.totalCompletions,
    required this.startedAt,
  });
}

class MoodCorrelationData {
  final Map<String, MoodType> moodByDay;
  final Map<String, int> completionsByDay;

  const MoodCorrelationData({
    required this.moodByDay,
    required this.completionsByDay,
  });
}

class PerfectDay {
  final DateTime date;
  final int completions;

  const PerfectDay({
    required this.date,
    required this.completions,
  });
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase.instance;
});
