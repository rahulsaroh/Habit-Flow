import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/local/database/app_database.dart';
import '../../../data/repository/mood_repository.dart';
import '../../../domain/model/mood_entry.dart';
import '../../../core/utils/date_utils.dart' as app_date;

final moodJournalViewModelProvider = ChangeNotifierProvider((ref) {
  return MoodJournalViewModel(ref);
});

class MoodJournalViewModel extends ChangeNotifier {
  final Ref _ref;
  
  List<MoodEntry> _moods = [];
  Map<String, MoodEntry> _moodMap = {};
  bool _isLoading = false;
  DateTime _selectedMonth = DateTime.now();

  List<MoodEntry> get moods => _moods;
  Map<String, MoodEntry> get moodMap => _moodMap;
  bool get isLoading => _isLoading;
  DateTime get selectedMonth => _selectedMonth;

  List<MoodEntry> get weekMoods {
    final now = DateTime.now();
    final weekMoods = <MoodEntry>[];
    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dateKey = _formatDateKey(date);
      if (_moodMap.containsKey(dateKey)) {
        weekMoods.add(_moodMap[dateKey]!);
      } else {
        weekMoods.add(MoodEntry(
          id: '',
          date: dateKey,
          mood: MoodType.okay,
          createdAt: date,
        ));
      }
    }
    return weekMoods;
  }

  MoodJournalViewModel(this._ref) {
    loadMoodData();
  }

  Future<void> loadMoodData() async {
    _isLoading = true;
    notifyListeners();

    try {
      final moodRepo = _ref.read(moodRepositoryProvider);
      final result = await moodRepo.getMoodHistory(90);
      
      if (result.isSuccess && result.data != null) {
        _moods = result.data!;
        _moodMap = {for (var m in _moods) m.date: m};
      }
    } catch (e) {
      debugPrint('Error loading mood data: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String _formatDateKey(DateTime date) {
    return '${date.day} ${app_date.DateUtils.getMonth(date)} ${date.year}';
  }

  List<Map<String, dynamic>> getInsights() {
    final insights = <Map<String, dynamic>>[];
    
    if (_moods.isEmpty) {
      insights.add({
        'emoji': '📝',
        'text': 'Start logging your mood to see insights',
      });
      return insights;
    }

    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    final weekMoods = _moods.where((m) {
      final date = app_date.DateUtils.fromString(m.date);
      return date.isAfter(weekAgo);
    }).toList();

    if (weekMoods.isNotEmpty) {
      final moodCounts = <MoodType, int>{};
      for (final mood in weekMoods) {
        moodCounts[mood.mood] = (moodCounts[mood.mood] ?? 0) + 1;
      }
      
      final mostCommon = moodCounts.entries.reduce((a, b) => a.value > b.value ? a : b);
      insights.add({
        'emoji': mostCommon.key.emoji,
        'text': 'Most common mood this week: ${mostCommon.key.label}',
      });
    }

    final streak = _calculateStreak();
    if (streak > 0) {
      insights.add({
        'emoji': '🔥',
        'text': 'Mood streak: $streak days logged in a row',
      });
    }

    final bestDay = _getBestMoodDay();
    if (bestDay != null) {
      insights.add({
        'emoji': '⭐',
        'text': 'Best mood day: $bestDay',
      });
    }

    return insights;
  }

  int _calculateStreak() {
    if (_moods.isEmpty) return 0;
    
    int streak = 0;
    final now = DateTime.now();
    
    for (int i = 0; i < 365; i++) {
      final date = now.subtract(Duration(days: i));
      final dateKey = _formatDateKey(date);
      
      if (_moodMap.containsKey(dateKey)) {
        streak++;
      } else if (i > 0) {
        break;
      }
    }
    
    return streak;
  }

  String? _getBestMoodDay() {
    if (_moods.isEmpty) return null;
    
    final bestMood = _moods.reduce((a, b) => 
      a.mood.score > b.mood.score ? a : b);
    
    final date = app_date.DateUtils.fromString(bestMood.date);
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    
    return days[date.weekday - 1];
  }

  Map<String, dynamic>? getMonthlySummary() {
    final now = DateTime.now();
    final monthMoods = _moods.where((m) {
      final date = app_date.DateUtils.fromString(m.date);
      return date.year == now.year && date.month == now.month;
    }).toList();

    if (monthMoods.isEmpty) return null;

    final moodCounts = <MoodType, int>{};
    for (final mood in monthMoods) {
      moodCounts[mood.mood] = (moodCounts[mood.mood] ?? 0) + 1;
    }

    final distribution = <MoodType, double>{};
    for (final entry in moodCounts.entries) {
      distribution[entry.key] = (entry.value / monthMoods.length) * 100;
    }

    final sortedMoods = moodCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final mostCommon = sortedMoods.first.key;

    final legend = sortedMoods.map((e) => {
      'emoji': e.key.emoji,
      'label': e.key.label,
      'percent': distribution[e.key]!.round(),
    }).toList();

    return {
      'mostCommon': mostCommon,
      'distribution': distribution,
      'legend': legend,
    };
  }
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase.instance;
});

final moodRepositoryProvider = Provider<MoodRepository>((ref) {
  return MoodRepository(ref.read(appDatabaseProvider));
});
