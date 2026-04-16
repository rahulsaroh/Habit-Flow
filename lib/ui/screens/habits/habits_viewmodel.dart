import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/local/database/app_database.dart';
import '../../../data/remote/google_auth/google_auth_service.dart';
import '../../../data/remote/sheets_api_service.dart';
import '../../../data/remote/sheet_initialization_service.dart';
import '../../../data/repository/preferences_repository.dart';
import '../../../domain/model/habit.dart';
import '../../../domain/model/habit_entry.dart';
import '../../../core/utils/date_utils.dart' as app_date;
import 'package:uuid/uuid.dart';

final habitsViewModelProvider = ChangeNotifierProvider((ref) {
  return HabitsViewModel(ref);
});

class HabitsViewModel extends ChangeNotifier {
  final Ref _ref;
  final _uuid = const Uuid();

  Map<HabitFrequency, List<Habit>> _habitsByFrequency = {};
  List<Habit> _allHabits = [];
  List<Habit> _filteredHabits = [];
  HabitFrequency _selectedTab = HabitFrequency.daily;
  String _searchQuery = '';
  bool _isLoading = false;
  bool _showSearch = false;
  bool _isSaving = false;
  String? _error;

  List<Habit> get filteredHabits => _filteredHabits;
  Map<HabitFrequency, List<Habit>> get habitsByFrequency => _habitsByFrequency;
  HabitFrequency get selectedTab => _selectedTab;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  bool get showSearch => _showSearch;
  bool get isSaving => _isSaving;
  String? get error => _error;

  HabitsViewModel(this._ref) {
    loadHabits();
  }

  Future<void> loadHabits() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = _ref.read(appDatabaseProvider);
      _allHabits = await db.getAllHabits();
      
      _habitsByFrequency = {
        for (var freq in HabitFrequency.values) freq: <Habit>[],
      };
      for (final habit in _allHabits) {
        _habitsByFrequency[habit.frequency]?.add(habit);
      }

      _applySearch();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _applySearch() {
    if (_searchQuery.isEmpty) {
      _filteredHabits = _habitsByFrequency[_selectedTab] ?? [];
    } else {
      final query = _searchQuery.toLowerCase();
      _filteredHabits = (_habitsByFrequency[_selectedTab] ?? [])
          .where((h) => h.name.toLowerCase().contains(query))
          .toList();
    }
    notifyListeners();
  }

  void setSelectedTab(HabitFrequency tab) {
    _selectedTab = tab;
    _applySearch();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    _applySearch();
  }

  void toggleSearch() {
    _showSearch = !_showSearch;
    if (!_showSearch) {
      _searchQuery = '';
      _applySearch();
    }
    notifyListeners();
  }

  Future<bool> addHabit(AddHabitParams params) async {
    _isSaving = true;
    _error = null;
    notifyListeners();

    try {
      final db = _ref.read(appDatabaseProvider);
      final now = DateTime.now();
      
      final frequency = params.isOneTimeTask 
          ? HabitFrequency.daily 
          : params.frequency;

      final habit = Habit(
        id: _uuid.v4(),
        name: params.name,
        description: params.description,
        frequency: frequency,
        category: params.category,
        iconEmoji: params.iconEmoji,
        colorHex: params.colorHex,
        xpValue: params.xpValue,
        targetDaysOfWeek: params.targetDaysOfWeek,
        targetDayOfMonth: params.targetDayOfMonth,
        reminderEnabled: params.reminderEnabled,
        reminderTime: params.reminderTime ?? '08:00',
        columnIndex: _allHabits.length,
        targetSheet: _frequencyToSheetName(frequency),
        isActive: true,
        isOneTimeTask: params.isOneTimeTask,
        createdAt: now,
      );

      await db.insertHabit(habit);

      try {
        await _addHabitToSheet(habit);
      } catch (e) {
        debugPrint('Could not add habit to sheet: $e');
      }

      await loadHabits();
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  String _frequencyToSheetName(HabitFrequency freq) {
    switch (freq) {
      case HabitFrequency.daily:
        return 'Daily';
      case HabitFrequency.weekly:
        return 'Weekly';
      case HabitFrequency.monthly:
        return 'Monthly';
      case HabitFrequency.quarterly:
        return 'Quarterly';
      case HabitFrequency.yearly:
        return 'Yearly';
    }
  }

  Future<void> _addHabitToSheet(Habit habit) async {
    final prefs = _ref.read(preferencesRepositoryProvider);
    final sheetId = await prefs.getGoogleSheetId();
    if (sheetId.isEmpty) return;

    final authService = _ref.read(googleAuthServiceProvider);
    final token = await authService.getValidToken();
    if (token == null) return;

    final initService = _ref.read(sheetInitServiceProvider);
    await initService.addHabitToSheet(sheetId, habit, token);
  }

  Future<bool> editHabit(String id, AddHabitParams params) async {
    _isSaving = true;
    _error = null;
    notifyListeners();

    try {
      final db = _ref.read(appDatabaseProvider);
      final existing = _allHabits.firstWhere((h) => h.id == id);
      
      final updated = existing.copyWith(
        name: params.name,
        description: params.description,
        category: params.category,
        iconEmoji: params.iconEmoji,
        colorHex: params.colorHex,
        xpValue: params.xpValue,
        targetDaysOfWeek: params.targetDaysOfWeek,
        targetDayOfMonth: params.targetDayOfMonth,
        reminderEnabled: params.reminderEnabled,
        reminderTime: params.reminderTime ?? '08:00',
        isOneTimeTask: params.isOneTimeTask,
      );

      await db.updateHabit(updated);
      await loadHabits();
      
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteHabit(String id) async {
    _isSaving = true;
    notifyListeners();

    try {
      final db = _ref.read(appDatabaseProvider);
      await db.deleteHabit(id);
      await loadHabits();
      
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> archiveHabit(String id) async {
    try {
      final db = _ref.read(appDatabaseProvider);
      final existing = _allHabits.firstWhere((h) => h.id == id);
      await db.updateHabit(existing.copyWith(isActive: false));
      await loadHabits();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> activateHabit(String id) async {
    try {
      final db = _ref.read(appDatabaseProvider);
      final existing = _allHabits.firstWhere((h) => h.id == id);
      await db.updateHabit(existing.copyWith(isActive: true));
      await loadHabits();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}

class AddHabitParams {
  final String name;
  final String description;
  final HabitFrequency frequency;
  final HabitCategory category;
  final String iconEmoji;
  final String colorHex;
  final int xpValue;
  final List<int> targetDaysOfWeek;
  final int targetDayOfMonth;
  final bool reminderEnabled;
  final String? reminderTime;
  final bool isOneTimeTask;
  final DateTime? oneTimeTaskDate;

  const AddHabitParams({
    required this.name,
    this.description = '',
    required this.frequency,
    required this.category,
    required this.iconEmoji,
    required this.colorHex,
    this.xpValue = 1,
    this.targetDaysOfWeek = const [],
    this.targetDayOfMonth = 1,
    this.reminderEnabled = false,
    this.reminderTime,
    this.isOneTimeTask = false,
    this.oneTimeTaskDate,
  });
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase.instance;
});

final preferencesRepositoryProvider = Provider<PreferencesRepository>((ref) {
  return PreferencesRepository();
});

final googleAuthServiceProvider = Provider<GoogleAuthService>((ref) {
  return GoogleAuthService();
});

final sheetInitServiceProvider = Provider<SheetInitializationService>((ref) {
  return SheetInitializationService(
    ref.read(googleAuthServiceProvider),
    SheetsApiService(),
  );
});
