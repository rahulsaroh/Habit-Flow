import '../local/database/app_database.dart';
import '../../domain/model/mood_entry.dart';
import '../../core/utils/date_utils.dart' as app_date;
import 'package:uuid/uuid.dart';

class MoodRepository {
  final AppDatabase _db;
  final Uuid _uuid = const Uuid();

  MoodRepository(this._db);

  Future<Result<MoodEntry>> saveMood(MoodType mood, {String note = '', List<String> activityTags = const []}) async {
    try {
      final today = app_date.DateUtils.getTodayString();
      final existing = await _db.getMoodForDate(today);

      if (existing != null) {
        final updated = existing.copyWith(
          mood: mood,
          note: note,
          activityTags: activityTags,
        );
        await _db.insertMoodEntry(updated);
        return Result.success(updated);
      } else {
        final entry = MoodEntry(
          id: _uuid.v4(),
          date: today,
          mood: mood,
          note: note,
          activityTags: activityTags,
          createdAt: DateTime.now(),
        );
        await _db.insertMoodEntry(entry);
        return Result.success(entry);
      }
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  Future<Result<MoodEntry?>> getMoodForToday() async {
    try {
      final today = app_date.DateUtils.getTodayString();
      final mood = await _db.getMoodForDate(today);
      return Result.success(mood);
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  Future<Result<List<MoodEntry>>> getMoodHistory(int days) async {
    try {
      final now = DateTime.now();
      final from = now.subtract(Duration(days: days));
      final fromStr =
          '${from.day} ${app_date.DateUtils.getMonth(from).substring(0, 1).toUpperCase()}${app_date.DateUtils.getMonth(from).substring(1)} ${from.year}';
      final to = app_date.DateUtils.getTodayString();
      final moods = await _db.getMoodsForDateRange(fromStr, to);
      return Result.success(moods);
    } catch (e) {
      return Result.failure(e.toString());
    }
  }
}

class Result<T> {
  final T? data;
  final String? error;
  final bool isSuccess;

  Result._({this.data, this.error, required this.isSuccess});

  factory Result.success(T data) => Result._(data: data, isSuccess: true);

  factory Result.failure(String error) =>
      Result._(error: error, isSuccess: false);
}