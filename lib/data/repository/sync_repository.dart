import 'dart:convert';
import 'package:http/http.dart' as http;
import '../local/database/app_database.dart';
import '../../domain/model/habit.dart';
import '../../domain/model/habit_entry.dart';
import '../remote/google_sheets/sheet_dtos.dart';
import 'preferences_repository.dart';
import '../../core/utils/date_utils.dart' as app_date;

class Result<T> {
  final T? data;
  final String? error;
  final bool isSuccess;

  Result._({this.data, this.error, required this.isSuccess});

  factory Result.success(T data) => Result._(data: data, isSuccess: true);

  factory Result.failure(String error) =>
      Result._(error: error, isSuccess: false);
}

class SyncRepository {
  final AppDatabase _db;
  final PreferencesRepository _prefs;
  static const String _baseUrl = 'https://sheets.googleapis.com/v4';

  SyncRepository(this._db, this._prefs);

  Future<Result<Unit>> initializeSheet() async {
    try {
      final sheetId = await _prefs.getGoogleSheetId();
      if (sheetId.isEmpty) {
        return Result.failure('No Google Sheet configured');
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/spreadsheets/$sheetId'),
        headers: {'Authorization': 'Bearer ${await _getAccessToken()}'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final sheetResponse = SheetValuesResponse.fromJson(data);
        
        final titles = sheetResponse.sheets?.map((s) => s.title).toList() ?? [];
        final requiredSheets = ['Daily', 'Weekly', 'Monthly', 'Settings'];
        
        for (final sheetName in requiredSheets) {
          if (!titles.contains(sheetName)) {
            await _createSheet(sheetName, sheetId);
          }
        }
        
        return Result.success(Unit());
      } else {
        return Result.failure('Failed to initialize sheet: ${response.statusCode}');
      }
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  Future<Result<Unit>> syncToSheet() async {
    try {
      final sheetId = await _prefs.getGoogleSheetId();
      if (sheetId.isEmpty) {
        return Result.failure('No Google Sheet configured');
      }

      final unsyncedEntries = await _db.getUnsyncedEntries();
      if (unsyncedEntries.isEmpty) {
        return Result.success(Unit());
      }

      final habits = await _db.getAllHabits();
      final habitMap = {for (var h in habits) h.id: h};

      for (final entry in unsyncedEntries) {
        final habit = habitMap[entry.habitId];
        if (habit != null && entry.isCompleted) {
          await _updateCellInSheet(
            sheetId,
            habit.targetSheet,
            entry.date,
            habit.columnIndex + 1,
            '✓',
          );
        }
      }

      await _db.markEntriesSynced(unsyncedEntries.map((e) => e.id).toList());
      await _prefs.setLastSyncTimestamp(DateTime.now().millisecondsSinceEpoch);
      
      return Result.success(Unit());
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  Future<Result<SyncResult>> syncFromSheet() async {
    try {
      final sheetId = await _prefs.getGoogleSheetId();
      if (sheetId.isEmpty) {
        return Result.failure('No Google Sheet configured');
      }

      int habitsAdded = 0;
      int entriesAdded = 0;
      int moodsAdded = 0;

      final response = await http.get(
        Uri.parse('$_baseUrl/spreadsheets/$sheetId?ranges=Settings!A1:Z100'),
        headers: {'Authorization': 'Bearer ${await _getAccessToken()}'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final sheetResponse = SheetValuesResponse.fromJson(data);

        if (sheetResponse.values != null && sheetResponse.values!.isNotEmpty) {
          final habits = _parseHabitsFromSheet(sheetResponse.values!);
          for (final habit in habits) {
            final existing = await _db.getHabitById(habit.id);
            if (existing == null) {
              await _db.insertHabit(habit);
              habitsAdded++;
            }
          }
        }
      }

      final dailyResponse = await http.get(
        Uri.parse('$_baseUrl/spreadsheets/$sheetId?ranges=Daily!A1:Z1000'),
        headers: {'Authorization': 'Bearer ${await _getAccessToken()}'},
      );

      if (dailyResponse.statusCode == 200) {
        final data = json.decode(dailyResponse.body);
        final sheetResponse = SheetValuesResponse.fromJson(data);

        if (sheetResponse.values != null && sheetResponse.values!.isNotEmpty) {
          final entries = await _parseEntriesFromSheet(sheetResponse.values!);
          for (final entry in entries) {
            final existing = await _db.getHabitEntry(entry.habitId, entry.date);
            if (existing == null) {
              await _db.insertHabitEntry(entry);
              entriesAdded++;
            }
          }
        }
      }

      await _prefs.setLastSyncTimestamp(DateTime.now().millisecondsSinceEpoch);
      
      return Result.success(SyncResult(
        habitsAdded: habitsAdded,
        entriesAdded: entriesAdded,
        moodsAdded: moodsAdded,
      ));
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  Future<Result<List<String>>> detectNewHabitsFromSheet() async {
    try {
      final sheetId = await _prefs.getGoogleSheetId();
      if (sheetId.isEmpty) {
        return Result.success([]);
      }

      final habits = await _db.getAllHabits();
      final existingNames = habits.map((h) => h.name.toLowerCase()).toSet();

      final response = await http.get(
        Uri.parse('$_baseUrl/spreadsheets/$sheetId?ranges=Settings!A1:Z100'),
        headers: {'Authorization': 'Bearer ${await _getAccessToken()}'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final sheetResponse = SheetValuesResponse.fromJson(data);

        if (sheetResponse.values != null && sheetResponse.values!.isNotEmpty) {
          final sheetHabits = _parseHabitsFromSheet(sheetResponse.values!);
          final newHabits = sheetHabits
              .where((h) => !existingNames.contains(h.name.toLowerCase()))
              .map((h) => h.name)
              .toList();
          return Result.success(newHabits);
        }
      }

      return Result.success([]);
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  List<Habit> _parseHabitsFromSheet(List<List<String>> values) {
    if (values.isEmpty || values.length < 2) return [];
    
    final habits = <Habit>[];
    final header = values[0].map((s) => s.toLowerCase()).toList();
    
    final nameIdx = header.indexOf('name');
    final categoryIdx = header.indexOf('category');
    final emojiIdx = header.indexOf('emoji');
    final colorIdx = header.indexOf('color');
    final freqIdx = header.indexOf('frequency');
    final xpIdx = header.indexOf('xp');
    
    if (nameIdx == -1) return [];
    
    for (int i = 1; i < values.length; i++) {
      final row = values[i];
      if (row.isEmpty || row[nameIdx].isEmpty) continue;
      
      final categoryStr = categoryIdx != -1 && categoryIdx < row.length 
          ? row[categoryIdx] 
          : 'health';
      final category = HabitCategory.values.firstWhere(
        (c) => c.name.toLowerCase() == categoryStr.toLowerCase(),
        orElse: () => HabitCategory.health,
      );
      
      final freqStr = freqIdx != -1 && freqIdx < row.length 
          ? row[freqIdx] 
          : 'daily';
      final frequency = HabitFrequency.values.firstWhere(
        (f) => f.name.toLowerCase() == freqStr.toLowerCase(),
        orElse: () => HabitFrequency.daily,
      );
      
      final xpValue = xpIdx != -1 && xpIdx < row.length 
          ? int.tryParse(row[xpIdx]) ?? 1 
          : 1;
      
      habits.add(Habit(
        id: 'sheet_$i',
        name: row[nameIdx],
        category: category,
        iconEmoji: emojiIdx != -1 && emojiIdx < row.length 
            ? row[emojiIdx] 
            : category.defaultEmoji,
        colorHex: colorIdx != -1 && colorIdx < row.length 
            ? row[colorIdx] 
            : category.color,
        frequency: frequency,
        xpValue: xpValue,
        columnIndex: i - 1,
        createdAt: DateTime.now(),
      ));
    }
    
    return habits;
  }

  Future<List<HabitEntry>> _parseEntriesFromSheet(List<List<String>> values) async {
    if (values.isEmpty || values.length < 2) return [];
    
    final entries = <HabitEntry>[];
    final habits = await _db.getActiveHabits();
    
    for (int col = 1; col < values[0].length && col <= habits.length; col++) {
      final habit = habits[col - 1];
      
      for (int row = 1; row < values.length; row++) {
        if (row >= values.length || col >= values[row].length) continue;
        
        final cellValue = values[row][col];
        if (cellValue.isNotEmpty && (cellValue == '✓' || cellValue == 'x')) {
          final dateStr = values[row][0];
          if (dateStr.isEmpty) continue;
          
          final dateObj = app_date.DateUtils.fromString(dateStr);
          entries.add(HabitEntry(
            id: 'entry_${habit.id}_$row',
            habitId: habit.id,
            date: dateStr,
            dayOfWeek: app_date.DateUtils.getDayOfWeek(dateObj),
            weekNumber: app_date.DateUtils.getWeekNumber(dateObj),
            month: app_date.DateUtils.getMonth(dateObj),
            year: app_date.DateUtils.getYear(dateObj),
            isCompleted: true,
            completedAt: DateTime.now(),
            isSynced: true,
          ));
        }
      }
    }
    
    return entries;
  }

  Future<Unit> _createSheet(String title, String spreadsheetId) async {
    final request = BatchUpdateRequest(
      requests: [
        Request(
          addSheet: AddSheetRequest(
            properties: SheetProperties(title: title),
          ),
        ),
      ],
    );

    await http.post(
      Uri.parse('$_baseUrl/spreadsheets/$spreadsheetId:batchUpdate'),
      headers: {
        'Authorization': 'Bearer ${await _getAccessToken()}',
        'Content-Type': 'application/json',
      },
      body: json.encode(request.toJson()),
    );
    
    return Unit();
  }

  Future<Unit> _updateCellInSheet(
    String spreadsheetId,
    String sheetName,
    String date,
    int column,
    String value,
  ) async {
    final range = '$sheetName!${String.fromCharCode(64 + column)}1';
    
    final request = {
      'values': [[value]],
    };

    await http.put(
      Uri.parse('$_baseUrl/spreadsheets/$spreadsheetId/values/$range?valueInputOption=USER_ENTERED'),
      headers: {
        'Authorization': 'Bearer ${await _getAccessToken()}',
        'Content-Type': 'application/json',
      },
      body: json.encode(request),
    );
    
    return Unit();
  }

  Future<String> _getAccessToken() async {
    return 'mock_token';
  }
}

class SyncResult {
  final int habitsAdded;
  final int entriesAdded;
  final int moodsAdded;

  SyncResult({
    required this.habitsAdded,
    required this.entriesAdded,
    required this.moodsAdded,
  });
}

class Unit {
  const Unit();
}

class PreferencesRepository {
  static const String _keyGoogleSheetId = 'google_sheet_id';
  static const String _keyLastSyncTimestamp = 'last_sync_timestamp';
  
  Future<String> getGoogleSheetId() async => '';
  Future<void> setGoogleSheetId(String value) async {}
  Future<int> getLastSyncTimestamp() async => 0;
  Future<void> setLastSyncTimestamp(int value) async {}
}
