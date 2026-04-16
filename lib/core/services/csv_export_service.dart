import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../domain/model/habit.dart';
import '../../domain/model/habit_entry.dart';
import '../../data/local/database/app_database.dart';
import '../../core/utils/date_utils.dart' as app_date;

class CsvExportService {
  static final CsvExportService _instance = CsvExportService._internal();
  factory CsvExportService() => _instance;
  CsvExportService._internal();

  static const List<String> _sheetNames = [
    '=== DAILY HABITS ===',
    '=== WEEKLY HABITS ===',
    '=== MONTHLY HABITS ===',
    '=== QUARTERLY HABITS ===',
    '=== YEARLY HABITS ===',
  ];

  static const List<HabitFrequency> _frequencies = [
    HabitFrequency.daily,
    HabitFrequency.weekly,
    HabitFrequency.monthly,
    HabitFrequency.quarterly,
    HabitFrequency.yearly,
  ];

  Future<String> exportHabitsToCsv() async {
    final db = AppDatabase.instance;
    final habits = await db.getAllHabits();
    
    final buffer = StringBuffer();
    
    for (int i = 0; i < _frequencies.length; i++) {
      final frequency = _frequencies[i];
      final sheetName = _sheetNames[i];
      
      final filteredHabits = habits.where((h) => h.frequency == frequency).toList();
      if (filteredHabits.isEmpty) continue;
      
      buffer.writeln(sheetName);
      
      final headerRow = <String>['Date', ...filteredHabits.map((h) => h.name)];
      buffer.writeln(headerRow.join(','));
      
      final allEntries = await _getAllEntriesForHabits(db, filteredHabits);
      final dates = _getDateRange(allEntries);
      
      for (final date in dates) {
        final row = <String>[date];
        
        for (final habit in filteredHabits) {
          final entry = allEntries[habit.id]?.firstWhere(
            (e) => e.date == date,
            orElse: () => HabitEntry(
              id: '',
              habitId: habit.id,
              date: date,
              dayOfWeek: '',
              weekNumber: '',
              month: '',
              year: 0,
              isCompleted: false,
            ),
          );
          row.add(entry != null && entry.isCompleted ? '●' : '○');
        }
        
        buffer.writeln(row.join(','));
      }
      
      buffer.writeln();
    }
    
    return buffer.toString();
  }

  Future<Map<String, List<HabitEntry>>> _getAllEntriesForHabits(AppDatabase db, List<Habit> habits) async {
    final result = <String, List<HabitEntry>>{};
    
    for (final habit in habits) {
      final entries = await db.getEntriesForHabit(habit.id);
      result[habit.id] = entries;
    }
    
    return result;
  }

  List<String> _getDateRange(Map<String, List<HabitEntry>> entries) {
    final allDates = <String>{};
    
    for (final entryList in entries.values) {
      for (final entry in entryList) {
        if (entry.isCompleted) {
          allDates.add(entry.date);
        }
      }
    }
    
    if (allDates.isEmpty) {
      final today = app_date.DateUtils.getTodayString();
      allDates.add(today);
    }
    
    final sortedDates = allDates.toList()..sort((a, b) {
      final dateA = app_date.DateUtils.fromString(a);
      final dateB = app_date.DateUtils.fromString(b);
      return dateA.compareTo(dateB);
    });
    
    return sortedDates;
  }

  Future<String> exportHabitHistoryToCsv() async {
    final db = AppDatabase.instance;
    final habits = await db.getAllHabits();
    
    final buffer = StringBuffer();
    buffer.writeln('=== HABIT HISTORY ===');
    buffer.writeln('Date,Habit,Frequency,IsCompleted');
    
    for (final habit in habits) {
      final entries = await db.getEntriesForHabit(habit.id);
      for (final entry in entries) {
        buffer.writeln([
          entry.date,
          _escapeCsv(habit.name),
          habit.frequency.name,
          entry.isCompleted ? '●' : '○',
          entry.completedAt != null ? _formatDateForExport(entry.completedAt!) : '',
        ].join(','));
      }
    }
    
    return buffer.toString();
  }

  Future<String> exportMoodHistoryToCsv() async {
    final db = AppDatabase.instance;
    final entries = await db.getAllMoodEntries();
    
    final buffer = StringBuffer();
    buffer.writeln('=== MOOD HISTORY ===');
    buffer.writeln('Date,Mood,Emoji,Note,Activities');
    
    for (final entry in entries) {
      buffer.writeln([
        entry.date,
        entry.mood.index,
        entry.mood.emoji,
        _escapeCsv(entry.note),
        _escapeCsv(entry.activityTags.join(';')),
      ].join(','));
    }
    
    return buffer.toString();
  }

  Future<String> exportAllDataToCsv() async {
    final habits = await exportHabitsToCsv();
    final history = await exportHabitHistoryToCsv();
    final mood = await exportMoodHistoryToCsv();
    
    return '$habits\n$history\n$mood';
  }

  Future<File> saveExportedFile(String content, String fileName) async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/$fileName');
    await file.writeAsString(content);
    return file;
  }

  String _monthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }

  String _formatDateForExport(DateTime date) {
    return '${date.day}-${_monthName(date.month).substring(0, 3)}-${date.year.toString().substring(2)}';
  }

  String _escapeCsv(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }
}

class CsvImportService {
  static final CsvImportService _instance = CsvImportService._internal();
  factory CsvImportService() => _instance;
  CsvImportService._internal();

  Future<int> importHabitsFromCsv(String csvContent) async {
    final lines = csvContent.split('\n');
    
    int imported = 0;
    HabitFrequency? currentFrequency;
    List<String> currentHabitNames = [];
    String? currentDate;
    
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;
      
      if (line.startsWith('=== DAILY HABITS ===')) {
        currentFrequency = HabitFrequency.daily;
        currentHabitNames = [];
        continue;
      } else if (line.startsWith('=== WEEKLY HABITS ===')) {
        currentFrequency = HabitFrequency.weekly;
        currentHabitNames = [];
        continue;
      } else if (line.startsWith('=== MONTHLY HABITS ===')) {
        currentFrequency = HabitFrequency.monthly;
        currentHabitNames = [];
        continue;
      } else if (line.startsWith('=== QUARTERLY HABITS ===')) {
        currentFrequency = HabitFrequency.quarterly;
        currentHabitNames = [];
        continue;
      } else if (line.startsWith('=== YEARLY HABITS ===')) {
        currentFrequency = HabitFrequency.yearly;
        currentHabitNames = [];
        continue;
      }
      
      if (line.startsWith('Date,')) {
        final headers = _parseCsvLine(line);
        currentHabitNames = headers.skip(1).where((name) => name.trim().isNotEmpty).toList();
        continue;
      }
      
      if (currentHabitNames.isEmpty) continue;
      
      try {
        final values = _parseCsvLine(line);
        if (values.isEmpty) continue;
        
        currentDate = values[0].trim();
        if (currentDate.isEmpty || !currentDate.contains('-')) continue;
        
        for (int j = 1; j < values.length && j - 1 < currentHabitNames.length; j++) {
          final habitName = currentHabitNames[j - 1].trim();
          if (habitName.isEmpty) continue;
          
          final isCompleted = values[j].toUpperCase() == 'TRUE' || 
                             values[j] == '●' || 
                             values[j].toUpperCase() == 'YES';
          
          if (isCompleted) {
            final db = AppDatabase.instance;
            var existingHabit = (await db.getAllHabits()).where(
              (h) => h.name == habitName && h.frequency == (currentFrequency ?? HabitFrequency.daily),
            ).firstOrNull;
            
            if (existingHabit == null) {
              final newHabit = Habit(
                id: DateTime.now().millisecondsSinceEpoch.toString() + j.toString(),
                name: habitName,
                description: '',
                frequency: currentFrequency ?? HabitFrequency.daily,
                category: HabitCategory.health,
                iconEmoji: '📌',
                colorHex: '#4CAF82',
                xpValue: 1,
                createdAt: DateTime.now(),
              );
              await db.insertHabit(newHabit);
              existingHabit = newHabit;
              imported++;
            }
            
            if (existingHabit != null) {
              final existingEntry = await db.getHabitEntry(existingHabit.id, currentDate!);
              if (existingEntry == null) {
                final dateObj = app_date.DateUtils.fromString(currentDate!);
                final entry = HabitEntry(
                  id: DateTime.now().millisecondsSinceEpoch.toString() + j.toString(),
                  habitId: existingHabit.id,
                  date: currentDate!,
                  dayOfWeek: app_date.DateUtils.getDayOfWeek(dateObj),
                  weekNumber: app_date.DateUtils.getWeekNumber(dateObj),
                  month: app_date.DateUtils.getMonth(dateObj),
                  year: app_date.DateUtils.getYear(dateObj),
                  isCompleted: true,
                  completedAt: DateTime.now(),
                );
                await db.insertHabitEntry(entry);
              }
            }
          }
        }
      } catch (e) {
        // Skip invalid rows
      }
    }
    
    return imported;
  }

  List<String> _parseCsvLine(String line) {
    final values = <String>[];
    var current = StringBuffer();
    var inQuotes = false;
    
    for (int i = 0; i < line.length; i++) {
      final char = line[i];
      
      if (inQuotes) {
        if (char == '"') {
          if (i + 1 < line.length && line[i + 1] == '"') {
            current.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          current.write(char);
        }
      } else {
        if (char == '"') {
          inQuotes = true;
        } else if (char == ',') {
          values.add(current.toString());
          current = StringBuffer();
        } else {
          current.write(char);
        }
      }
    }
    
    values.add(current.toString());
    return values;
  }
}
