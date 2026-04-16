import 'dart:async';
import 'package:flutter/foundation.dart';
import '../local/database/app_database.dart';
import '../repository/preferences_repository.dart';
import '../remote/google_auth/google_auth_service.dart';
import '../remote/sheets_api_service.dart';
import '../remote/sheet_initialization_service.dart';
import '../../domain/model/habit.dart';
import '../../domain/model/habit_entry.dart';
import '../../core/utils/date_utils.dart' as app_date;
import 'package:uuid/uuid.dart';

class SyncStatus {
  final String name;
  final dynamic value;

  const SyncStatus._(this.name, [this.value]);

  static const SyncStatus synced = SyncStatus._('synced');
  static const SyncStatus syncing = SyncStatus._('syncing');
  static const SyncStatus error = SyncStatus._('error');
  static const SyncStatus offline = SyncStatus._('offline');

  static SyncStatus lastSynced(DateTime ts) => SyncStatus._('lastSynced', ts);

  bool get isSynced => name == 'synced';
  bool get isSyncing => name == 'syncing';
  bool get isError => name == 'error';
  bool get isOffline => name == 'offline';
  DateTime? get timestamp => value as DateTime?;
}

class SyncWorker {
  final AppDatabase _db;
  final PreferencesRepository _prefs;
  final GoogleAuthService _authService;
  final SheetsApiService _apiService;
  final SheetInitializationService _initService;

  static const String _syncWorkName = 'habitflow_sync';
  static const Duration _syncInterval = Duration(minutes: 15);

  Timer? _periodicTimer;
  bool _isSyncing = false;
  final _uuid = const Uuid();

  SyncStatus _status = SyncStatus.synced;
  final _statusController = StreamController<SyncStatus>.broadcast();
  Stream<SyncStatus> get statusStream => _statusController.stream;
  SyncStatus get currentStatus => _status;

  SyncWorker(
    this._db,
    this._prefs,
    this._authService,
    this._apiService,
    this._initService,
  );

  void startPeriodicSync() {
    _periodicTimer?.cancel();
    _periodicTimer = Timer.periodic(_syncInterval, (_) => doWork());
  }

  void stopPeriodicSync() {
    _periodicTimer?.cancel();
    _periodicTimer = null;
  }

  Future<SyncResult> doWork() async {
    if (_isSyncing) {
      return SyncResult.failure('Sync already in progress');
    }

    _isSyncing = true;
    _updateStatus(SyncStatus.syncing);

    try {
      final token = await _authService.getValidToken();
      if (token == null) {
        _updateStatus(SyncStatus.offline);
        return SyncResult.failure('Not signed in');
      }

      final sheetId = await _prefs.getGoogleSheetId();
      if (sheetId.isEmpty) {
        _updateStatus(SyncStatus.synced);
        return SyncResult.failure('No Google Sheet configured');
      }

      await _syncHabitStructure(sheetId, token);
      
      await _syncTodayFromSheet(sheetId, token);
      
      await _pushUnsyncedEntries(sheetId, token);
      
      await _updateXpInSheet(sheetId, token);
      
      await _prefs.setLastSyncTimestamp(DateTime.now().millisecondsSinceEpoch);
      
      _updateStatus(SyncStatus.synced);
      return SyncResult.success();
    } on HttpException catch (e) {
      if (e.statusCode == 401) {
        await _authService.signIn();
        return doWork();
      }
      _updateStatus(SyncStatus.error);
      return SyncResult.failure(e.message);
    } catch (e) {
      debugPrint('Sync error: $e');
      _updateStatus(SyncStatus.error);
      return SyncResult.failure(e.toString());
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _syncHabitStructure(String sheetId, String token) async {
    for (final sheetName in SheetInitializationService.requiredSheets) {
      final existingColumns = await _initService.getExistingHabitColumns(sheetId, sheetName, token);
      final existingHabits = await _db.getAllHabits();
      final existingNames = existingHabits.map((h) => h.name).toSet();

      for (final columnName in existingColumns) {
        if (!existingNames.contains(columnName)) {
          final category = _inferCategoryFromName(columnName);
          final habit = Habit(
            id: _uuid.v4(),
            name: columnName,
            category: category,
            iconEmoji: category.defaultEmoji,
            colorHex: category.color,
            frequency: _sheetNameToFrequency(sheetName),
            columnIndex: existingColumns.indexOf(columnName),
            targetSheet: sheetName,
            createdAt: DateTime.now(),
          );
          await _db.insertHabit(habit);
        }
      }

      final dbHabits = await _db.getHabitsByFrequency(_sheetNameToFrequency(sheetName));
      for (final habit in dbHabits) {
        if (!existingColumns.contains(habit.name)) {
          await _initService.addHabitToSheet(sheetId, habit, token);
        }
      }
    }
  }

  Future<void> _syncTodayFromSheet(String sheetId, String token) async {
    final today = app_date.DateUtils.getTodayString();
    final range = 'Daily!A1:Z1000';
    
    try {
      final response = await _apiService.getValues(sheetId, range, token);
      
      if (response.values.isEmpty) return;
      
      final headers = response.values[0];
      final dateColIndex = headers.indexOf('Date');
      if (dateColIndex == -1) return;
      
      for (int row = 1; row < response.values.length; row++) {
        final rowData = response.values[row];
        if (dateColIndex >= rowData.length) continue;
        
        if (rowData[dateColIndex] != today) continue;
        
        final habits = await _db.getActiveHabits();
        for (int col = 6; col < rowData.length && col - 6 < habits.length; col++) {
          final habit = habits[col - 6];
          final isCompleted = rowData[col].toLowerCase() == 'true' || rowData[col] == '1';
          
          final existing = await _db.getHabitEntry(habit.id, today);
          if (existing != null && existing.isCompleted != isCompleted) {
            await _db.updateHabitEntry(existing.copyWith(
              isCompleted: isCompleted,
              isSynced: true,
            ));
          } else if (existing == null && isCompleted) {
            final dateObj = app_date.DateUtils.fromString(today);
            final entry = HabitEntry(
              id: _uuid.v4(),
              habitId: habit.id,
              date: today,
              dayOfWeek: app_date.DateUtils.getDayOfWeek(dateObj),
              weekNumber: app_date.DateUtils.getWeekNumber(dateObj),
              month: app_date.DateUtils.getMonth(dateObj),
              year: app_date.DateUtils.getYear(dateObj),
              isCompleted: true,
              completedAt: DateTime.now(),
              isSynced: true,
            );
            await _db.insertHabitEntry(entry);
          }
        }
        break;
      }
    } catch (e) {
      debugPrint('Error syncing today from sheet: $e');
    }
  }

  Future<void> _pushUnsyncedEntries(String sheetId, String token) async {
    final unsyncedEntries = await _db.getUnsyncedEntries();
    if (unsyncedEntries.isEmpty) return;

    final entriesByDate = <String, List<HabitEntry>>{};
    for (final entry in unsyncedEntries) {
      entriesByDate.putIfAbsent(entry.date, () => []).add(entry);
    }

    final habits = await _db.getAllHabits();
    final habitMap = {for (var h in habits) h.id: h};

    for (final date in entriesByDate.keys) {
      final entries = entriesByDate[date]!;
      final rowNumber = await _findRowForDate(sheetId, 'Daily', date, token);
      if (rowNumber == null) continue;

      for (final entry in entries) {
        final habit = habitMap[entry.habitId];
        if (habit == null) continue;

        final columnLetter = _columnToLetter(habit.columnIndex + 6);
        final range = 'Daily!$columnLetter$rowNumber';

        try {
          await _apiService.updateValues(
            sheetId,
            range,
            token,
            [[entry.isCompleted]],
          );
          await _db.updateHabitEntry(entry.copyWith(isSynced: true));
        } catch (e) {
          debugPrint('Error pushing entry: $e');
          await _db.updateHabitEntry(entry.copyWith(
            syncAttempts: entry.syncAttempts + 1,
          ));
        }
      }
    }
  }

  Future<void> _updateXpInSheet(String sheetId, String token) async {
    final today = app_date.DateUtils.getTodayString();
    final xp = await _db.getXpForDate(today);
    final rowNumber = await _findRowForDate(sheetId, 'Daily', today, token);
    
    if (rowNumber == null) return;
    
    final range = 'Daily!F$rowNumber';
    await _apiService.updateValues(sheetId, range, token, [[xp.toString()]]);
  }

  Future<int?> _findRowForDate(
    String spreadsheetId,
    String sheetName,
    String date,
    String token,
  ) async {
    final range = '$sheetName!E:E';
    final response = await _apiService.getValues(spreadsheetId, range, token);
    
    if (response.values.isEmpty) return null;
    
    for (int i = 0; i < response.values.length; i++) {
      if (response.values[i].isNotEmpty && response.values[i][0] == date) {
        return i + 1;
      }
    }
    
    return null;
  }

  HabitFrequency _sheetNameToFrequency(String sheetName) {
    switch (sheetName) {
      case 'Daily':
        return HabitFrequency.daily;
      case 'Weekly':
        return HabitFrequency.weekly;
      case 'Monthly':
        return HabitFrequency.monthly;
      case 'Quarterly':
        return HabitFrequency.quarterly;
      case 'Yearly':
        return HabitFrequency.yearly;
      default:
        return HabitFrequency.daily;
    }
  }

  HabitCategory _inferCategoryFromName(String name) {
    final lowerName = name.toLowerCase();
    if (lowerName.contains('water') || lowerName.contains('drink')) {
      return HabitCategory.water;
    }
    if (lowerName.contains('sleep') || lowerName.contains('bed')) {
      return HabitCategory.sleep;
    }
    if (lowerName.contains('exercise') || lowerName.contains('gym') || lowerName.contains('run')) {
      return HabitCategory.fitness;
    }
    if (lowerName.contains('meditat') || lowerName.contains('mind') || lowerName.contains('yoga')) {
      return HabitCategory.mind;
    }
    if (lowerName.contains('read') || lowerName.contains('learn') || lowerName.contains('study')) {
      return HabitCategory.learning;
    }
    if (lowerName.contains('food') || lowerName.contains('eat') || lowerName.contains('diet')) {
      return HabitCategory.food;
    }
    if (lowerName.contains('social') || lowerName.contains('friend')) {
      return HabitCategory.social;
    }
    return HabitCategory.health;
  }

  String _columnToLetter(int columnIndex) {
    String result = '';
    while (columnIndex >= 0) {
      result = String.fromCharCode(65 + (columnIndex % 26)) + result;
      columnIndex = columnIndex ~/ 26 - 1;
    }
    return result;
  }

  void _updateStatus(SyncStatus status) {
    _status = status;
    _statusController.add(status);
  }

  void dispose() {
    stopPeriodicSync();
    _statusController.close();
  }
}

class SyncResult {
  final bool isSuccess;
  final String? error;

  SyncResult._({required this.isSuccess, this.error});

  factory SyncResult.success() => SyncResult._(isSuccess: true);

  factory SyncResult.failure(String error) =>
      SyncResult._(isSuccess: false, error: error);
}

class OfflineQueue {
  final AppDatabase _db;
  final List<PendingChange> _queue = [];
  bool _isOnline = true;

  OfflineQueue(this._db);

  bool get isOnline => _isOnline;
  int get pendingCount => _queue.length;

  void setOnlineStatus(bool online) {
    _isOnline = online;
  }

  Future<void> addChange(PendingChange change) async {
    _queue.add(change);
    if (_isOnline) {
      await _processQueue();
    }
  }

  Future<void> _processQueue() async {
    for (final change in _queue) {
      try {
        await change.execute();
      } catch (e) {
        debugPrint('Error processing queued change: $e');
      }
    }
    _queue.clear();
  }

  Future<void> retry() async {
    if (_isOnline && _queue.isNotEmpty) {
      await _processQueue();
    }
  }
}

class PendingChange {
  final String id;
  final ChangeType type;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  int retryCount;

  PendingChange({
    required this.id,
    required this.type,
    required this.data,
    required this.createdAt,
    this.retryCount = 0,
  });

  Future<void> execute() async {}
}

enum ChangeType {
  habitCompleted,
  habitUncompleted,
  habitCreated,
  habitDeleted,
  moodLogged,
}

extension PendingChangeExtension on PendingChange {
  DateTime get created => createdAt;
}
