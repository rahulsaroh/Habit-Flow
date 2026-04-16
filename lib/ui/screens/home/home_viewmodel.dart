import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/local/database/app_database.dart';
import '../../../data/repository/mood_repository.dart';
import '../../../data/repository/preferences_repository.dart';
import '../../../data/worker/sync_worker.dart';
import '../../../data/remote/google_auth/google_auth_service.dart';
import '../../../data/remote/sheets_api_service.dart';
import '../../../data/remote/sheet_initialization_service.dart';
import '../../../domain/model/habit.dart';
import '../../../domain/model/habit_entry.dart';
import '../../../domain/model/mood_entry.dart';
import '../../../core/utils/date_utils.dart' as app_date;

final homeViewModelProvider = ChangeNotifierProvider((ref) {
  return HomeViewModel(ref);
});

class HomeViewModel extends ChangeNotifier {
  final Ref _ref;
  
  List<HabitWithCompletion> _todayHabits = [];
  List<HabitWithCompletion> _filteredHabits = [];
  DateTime _selectedDate = DateTime.now();
  TodaySummary _summaryStats = const TodaySummary();
  MoodEntry? _moodForToday;
  SyncStatus _syncStatus = SyncStatus.synced;
  String _userName = '';
  String _userAvatar = '👋';
  bool _isLoading = true;
  HabitCategory? _selectedCategory;

  List<HabitWithCompletion> get todayHabits => _filteredHabits;
  DateTime get selectedDate => _selectedDate;
  TodaySummary get summaryStats => _summaryStats;
  MoodEntry? get moodForToday => _moodForToday;
  SyncStatus get syncStatus => _syncStatus;
  String get userName => _userName;
  String get userAvatar => _userAvatar;
  bool get isLoading => _isLoading;
  HabitCategory? get selectedCategory => _selectedCategory;

  static const List<String> _avatars = ['🐻', '🦊', '🐼', '🐨', '🦁', '🐯', '🐸', '🐧'];

  HomeViewModel(this._ref) {
    _initialize();
  }

  Future<void> _initialize() async {
    await _loadUserData();
    await loadTodayData();
    _listenToSyncStatus();
  }

  Future<void> _loadUserData() async {
    final prefs = _ref.read(preferencesRepositoryProvider);
    _userName = await prefs.getUserName();
    final avatarIndex = await prefs.getUserAvatarIndex();
    _userAvatar = _avatars[avatarIndex % _avatars.length];
    notifyListeners();
  }

  Future<void> loadTodayData() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = _ref.read(appDatabaseProvider);
      final today = _selectedDate;
      final todayStr = '${today.day} ${app_date.DateUtils.getMonth(today)} ${today.year}';

      final habits = await db.getActiveHabits();
      final entries = await db.getEntriesForDate(todayStr);
      final entryMap = {for (var e in entries) e.habitId: e};

      _todayHabits = habits.map((habit) {
        final entry = entryMap[habit.id];
        return HabitWithCompletion(
          habitId: habit.id,
          habitName: habit.name,
          iconEmoji: habit.iconEmoji,
          colorHex: habit.colorHex,
          xpValue: habit.xpValue,
          streak: habit.streak,
          isCompleted: entry?.isCompleted ?? false,
        );
      }).toList();

      _applyFilter();

      final completedCount = _todayHabits.where((h) => h.isCompleted).length;
      final totalXp = _todayHabits
          .where((h) => h.isCompleted)
          .fold(0, (sum, h) => sum + h.xpValue);
      final currentStreak = _calculateCurrentStreak();

      _summaryStats = TodaySummary(
        completedCount: completedCount,
        totalCount: _todayHabits.length,
        totalXp: totalXp,
        currentStreak: currentStreak,
        completionRate: _todayHabits.isEmpty ? 0 : (completedCount / _todayHabits.length * 100).round(),
      );

      final moodRepo = _ref.read(moodRepositoryProvider);
      final moodResult = await moodRepo.getMoodForToday();
      if (moodResult.isSuccess) {
        _moodForToday = moodResult.data;
      }
    } catch (e) {
      debugPrint('Error loading today data: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  int _calculateCurrentStreak() {
    int streak = 0;
    final now = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final entries = _todayHabits.where((h) => h.isCompleted).length;
      if (entries > 0) {
        streak++;
      } else if (i > 0) {
        break;
      }
    }
    return streak;
  }

  void _applyFilter() {
    if (_selectedCategory == null) {
      _filteredHabits = List.from(_todayHabits);
    } else {
      _filteredHabits = List.from(_todayHabits);
    }
    notifyListeners();
  }

  void setSelectedDate(DateTime date) {
    _selectedDate = date;
    loadTodayData();
  }

  void setSelectedCategory(HabitCategory? category) {
    _selectedCategory = category;
    _applyFilter();
  }

  Future<void> onHabitChecked(String habitId, bool isCompleted) async {
    final db = _ref.read(appDatabaseProvider);
    final today = _selectedDate;
    final todayStr = '${today.day} ${app_date.DateUtils.getMonth(today)} ${today.year}';
    final dateObj = DateTime(today.year, today.month, today.day);

    if (isCompleted) {
      final habit = _todayHabits.firstWhere((h) => h.habitId == habitId);
      final entry = HabitEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        habitId: habitId,
        date: todayStr,
        dayOfWeek: app_date.DateUtils.getDayOfWeek(dateObj),
        weekNumber: app_date.DateUtils.getWeekNumber(dateObj),
        month: app_date.DateUtils.getMonth(dateObj),
        year: app_date.DateUtils.getYear(dateObj),
        isCompleted: true,
        completedAt: DateTime.now(),
      );
      await db.insertHabitEntry(entry);
    } else {
      final existing = await db.getHabitEntry(habitId, todayStr);
      if (existing != null) {
        await db.updateHabitEntry(existing.copyWith(
          isCompleted: false,
          completedAt: null,
          isSynced: false,
        ));
      }
    }

    await loadTodayData();
  }

  Future<void> onMoodSelected(MoodType mood) async {
    final moodRepo = _ref.read(moodRepositoryProvider);
    await moodRepo.saveMood(mood, note: '', activityTags: const []);
    await loadTodayData();
  }

  Future<void> onRefresh() async {
    final syncWorker = _ref.read(syncWorkerProvider);
    await syncWorker.doWork();
    await loadTodayData();
  }

  void _listenToSyncStatus() {
    final syncWorker = _ref.read(syncWorkerProvider);
    syncWorker.statusStream.listen((status) {
      _syncStatus = status;
      notifyListeners();
    });
  }

  String getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String getGreetingEmoji() {
    final hour = DateTime.now().hour;
    if (hour < 12) return '🌤️';
    if (hour < 17) return '☀️';
    return '🌙';
  }

  @override
  void dispose() {
    super.dispose();
  }
}

class TodaySummary {
  final int completedCount;
  final int totalCount;
  final int totalXp;
  final int currentStreak;
  final int completionRate;

  const TodaySummary({
    this.completedCount = 0,
    this.totalCount = 0,
    this.totalXp = 0,
    this.currentStreak = 0,
    this.completionRate = 0,
  });
}

// Providers
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase.instance;
});

final preferencesRepositoryProvider = Provider<PreferencesRepository>((ref) {
  return PreferencesRepository();
});

final moodRepositoryProvider = Provider<MoodRepository>((ref) {
  return MoodRepository(ref.read(appDatabaseProvider));
});

final syncWorkerProvider = Provider<SyncWorker>((ref) {
  final db = ref.read(appDatabaseProvider);
  final prefs = ref.read(preferencesRepositoryProvider);
  final authService = ref.read(googleAuthServiceProvider);
  final sheetsApi = ref.read(sheetsApiServiceProvider);
  final initService = ref.read(sheetInitServiceProvider);
  return SyncWorker(db, prefs, authService, sheetsApi, initService);
});

final googleAuthServiceProvider = Provider<GoogleAuthService>((ref) {
  return GoogleAuthService();
});

final sheetsApiServiceProvider = Provider<SheetsApiService>((ref) {
  return SheetsApiService();
});

final sheetInitServiceProvider = Provider<SheetInitializationService>((ref) {
  final authService = ref.read(googleAuthServiceProvider);
  final apiService = ref.read(sheetsApiServiceProvider);
  return SheetInitializationService(authService, apiService);
});
