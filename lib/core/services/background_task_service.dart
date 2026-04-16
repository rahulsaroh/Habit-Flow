import 'dart:convert';
import 'package:workmanager/workmanager.dart';
import '../../data/local/database/app_database.dart';
import '../../data/remote/google_auth/google_auth_service.dart';
import '../../data/remote/sheets_api_service.dart';
import '../../data/remote/sheet_initialization_service.dart';
import '../../data/repository/preferences_repository.dart';
import '../../domain/model/habit.dart';
import '../../domain/model/habit_entry.dart';
import '../../core/utils/date_utils.dart' as app_date;
import 'package:uuid/uuid.dart';

const String syncWorkerName = 'habitflow_sync_worker';
const String dailyReminderWorkerName = 'habitflow_daily_reminder';
const String periodicUpdateWorkerName = 'habitflow_periodic_update';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    switch (task) {
      case syncWorkerName:
        return await _performSync(inputData);
      case dailyReminderWorkerName:
        return await _checkDailyReminders(inputData);
      case periodicUpdateWorkerName:
        return await _performPeriodicUpdate(inputData);
      default:
        return true;
    }
  });
}

Future<bool> _performSync(Map<String, dynamic>? inputData) async {
  try {
    final db = AppDatabase.instance;
    final prefs = PreferencesRepository();
    final authService = GoogleAuthService();
    final apiService = SheetsApiService();
    final initService = SheetInitializationService(authService, apiService);

    final token = await authService.getValidToken();
    if (token == null) return false;

    final sheetId = await prefs.getGoogleSheetId();
    if (sheetId.isEmpty) return false;

    await _syncHabitStructure(db, sheetId, initService, token, apiService);
    await _syncTodayFromSheet(db, sheetId, apiService, token);
    await _pushUnsyncedEntries(db, sheetId, apiService, token);

    await prefs.setLastSyncTimestamp(DateTime.now().millisecondsSinceEpoch);

    return true;
  } catch (e) {
    return false;
  }
}

Future<void> _syncHabitStructure(
  AppDatabase db,
  String sheetId,
  SheetInitializationService initService,
  String token,
  SheetsApiService apiService,
) async {
  for (final sheetName in SheetInitializationService.requiredSheets) {
    try {
      final existingColumns = await initService.getExistingHabitColumns(
        sheetId,
        sheetName,
        token,
      );
      final existingHabits = await db.getAllHabits();
      final existingNames = existingHabits.map((h) => h.name).toSet();

      for (final columnName in existingColumns) {
        if (!existingNames.contains(columnName)) {
          final category = _inferCategoryFromName(columnName);
          final uuid = const Uuid();
          final habit = Habit(
            id: uuid.v4(),
            name: columnName,
            category: category,
            iconEmoji: category.defaultEmoji,
            colorHex: category.color,
            frequency: _sheetNameToFrequency(sheetName),
            columnIndex: existingColumns.indexOf(columnName),
            targetSheet: sheetName,
            createdAt: DateTime.now(),
          );
          await db.insertHabit(habit);
        }
      }
    } catch (e) {
      // Continue with other sheets
    }
  }
}

Future<void> _syncTodayFromSheet(
  AppDatabase db,
  String sheetId,
  SheetsApiService apiService,
  String token,
) async {
  final today = app_date.DateUtils.getTodayString();
  final range = 'Daily!A1:Z1000';

  try {
    final response = await apiService.getValues(sheetId, range, token);
    if (response.values.isEmpty) return;

    final headers = response.values[0];
    final dateColIndex = headers.indexOf('Date');
    if (dateColIndex == -1) return;

    for (int row = 1; row < response.values.length; row++) {
      final rowData = response.values[row];
      if (dateColIndex >= rowData.length) continue;

      if (rowData[dateColIndex] != today) continue;

      final habits = await db.getActiveHabits();
      for (int col = 6; col < rowData.length && col - 6 < habits.length; col++) {
        final habit = habits[col - 6];
        final isCompleted =
            rowData[col].toLowerCase() == 'true' || rowData[col] == '1';

        final existing = await db.getHabitEntry(habit.id, today);
        if (existing != null && existing.isCompleted != isCompleted) {
          await db.updateHabitEntry(existing.copyWith(
            isCompleted: isCompleted,
            isSynced: true,
          ));
        } else if (existing == null && isCompleted) {
          final dateObj = app_date.DateUtils.fromString(today);
          final uuid = const Uuid();
          final entry = HabitEntry(
            id: uuid.v4(),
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
          await db.insertHabitEntry(entry);
        }
      }
      break;
    }
  } catch (e) {
    // Handle error
  }
}

Future<void> _pushUnsyncedEntries(
  AppDatabase db,
  String sheetId,
  SheetsApiService apiService,
  String token,
) async {
  final unsyncedEntries = await db.getUnsyncedEntries();
  if (unsyncedEntries.isEmpty) return;

  final entriesByDate = <String, List<HabitEntry>>{};
  for (final entry in unsyncedEntries) {
    entriesByDate.putIfAbsent(entry.date, () => []).add(entry);
  }

  final habits = await db.getAllHabits();
  final habitMap = {for (var h in habits) h.id: h};

  for (final date in entriesByDate.keys) {
    final entries = entriesByDate[date]!;
    final rowNumber = await _findRowForDate(sheetId, 'Daily', date, apiService, token);
    if (rowNumber == null) continue;

    for (final entry in entries) {
      final habit = habitMap[entry.habitId];
      if (habit == null) continue;

      final columnLetter = _columnToLetter(habit.columnIndex + 6);
      final range = 'Daily!$columnLetter$rowNumber';

      try {
        await apiService.updateValues(
          sheetId,
          range,
          token,
          [[entry.isCompleted]],
        );
        await db.updateHabitEntry(entry.copyWith(isSynced: true));
      } catch (e) {
        await db.updateHabitEntry(entry.copyWith(
          syncAttempts: entry.syncAttempts + 1,
        ));
      }
    }
  }
}

Future<int?> _findRowForDate(
  String spreadsheetId,
  String sheetName,
  String date,
  SheetsApiService apiService,
  String token,
) async {
  final range = '$sheetName!E:E';
  final response = await apiService.getValues(spreadsheetId, range, token);

  if (response.values.isEmpty) return null;

  for (int i = 0; i < response.values.length; i++) {
    if (response.values[i].isNotEmpty && response.values[i][0] == date) {
      return i + 1;
    }
  }

  return null;
}

Future<bool> _checkDailyReminders(Map<String, dynamic>? inputData) async {
  try {
    final db = AppDatabase.instance;
    final habits = await db.getActiveHabits();
    final today = app_date.DateUtils.getTodayString();

    for (final habit in habits) {
      if (!habit.reminderEnabled) continue;

      final entry = await db.getHabitEntry(habit.id, today);
      if (entry == null || !entry.isCompleted) {
        // Would trigger notification here via NotificationService
        // For now, just log
      }
    }

    return true;
  } catch (e) {
    return false;
  }
}

Future<bool> _performPeriodicUpdate(Map<String, dynamic>? inputData) async {
  try {
    final db = AppDatabase.instance;
    final today = app_date.DateUtils.getTodayString();
    final completions = await db.getTodayCompletionsCount();
    final total = await db.getTodayTotalHabitsCount();

    if (completions < total) {
      // User hasn't completed all habits yet - could show reminder
    }

    return true;
  } catch (e) {
    return false;
  }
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
  if (lowerName.contains('exercise') ||
      lowerName.contains('gym') ||
      lowerName.contains('run')) {
    return HabitCategory.fitness;
  }
  if (lowerName.contains('meditat') ||
      lowerName.contains('mind') ||
      lowerName.contains('yoga')) {
    return HabitCategory.mind;
  }
  if (lowerName.contains('read') ||
      lowerName.contains('learn') ||
      lowerName.contains('study')) {
    return HabitCategory.learning;
  }
  if (lowerName.contains('food') ||
      lowerName.contains('eat') ||
      lowerName.contains('diet')) {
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

class BackgroundTaskService {
  static final BackgroundTaskService _instance =
      BackgroundTaskService._internal();
  factory BackgroundTaskService() => _instance;
  BackgroundTaskService._internal();

  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: false,
    );

    _isInitialized = true;
  }

  Future<void> schedulePeriodicSync({Duration interval = const Duration(minutes: 15)}) async {
    await Workmanager().registerPeriodicTask(
      syncWorkerName,
      syncWorkerName,
      frequency: interval,
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
      existingWorkPolicy: ExistingWorkPolicy.replace,
    );
  }

  Future<void> scheduleDailyReminderCheck() async {
    await Workmanager().registerPeriodicTask(
      dailyReminderWorkerName,
      dailyReminderWorkerName,
      frequency: const Duration(hours: 2),
      constraints: Constraints(
        networkType: NetworkType.not_required,
      ),
      existingWorkPolicy: ExistingWorkPolicy.replace,
    );
  }

  Future<void> triggerImmediateSync() async {
    await Workmanager().registerOneOffTask(
      '${syncWorkerName}_immediate',
      syncWorkerName,
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );
  }

  Future<void> cancelAllTasks() async {
    await Workmanager().cancelAll();
  }

  Future<void> cancelSyncTask() async {
    await Workmanager().cancelByUniqueName(syncWorkerName);
  }
}
