import '../local/database/app_database.dart';
import '../../domain/model/habit.dart';
import '../../domain/model/habit_entry.dart';
import '../../../core/utils/date_utils.dart' as app_date;
import '../../../core/services/notification_service.dart';
import '../../../core/services/background_task_service.dart';
import 'package:uuid/uuid.dart';

class HabitRepository {
  final AppDatabase _db;
  final Uuid _uuid = const Uuid();

  HabitRepository(this._db);

  Future<Result<List<Habit>>> getAllHabits() async {
    try {
      final habits = await _db.getAllHabits();
      return Result.success(habits);
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  Future<Result<List<Habit>>> getActiveHabits() async {
    try {
      final habits = await _db.getActiveHabits();
      return Result.success(habits);
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  Future<Result<Habit>> addHabit(Habit habit) async {
    try {
      final newHabit = habit.copyWith(
        id: _uuid.v4(),
        createdAt: DateTime.now(),
      );
      await _db.insertHabit(newHabit);
      return Result.success(newHabit);
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  Future<Result<Habit>> updateHabit(Habit habit) async {
    try {
      await _db.updateHabit(habit);
      return Result.success(habit);
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  Future<Result<void>> deleteHabit(String id) async {
    try {
      await _db.deleteHabit(id);
      return Result.success(null);
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  Future<Result<void>> markDone(String habitId, String date) async {
    try {
      final existing = await _db.getHabitEntry(habitId, date);
      if (existing != null) {
        await _db.updateHabitEntry(existing.copyWith(
          isCompleted: true,
          completedAt: DateTime.now(),
          isSynced: false,
        ));
      } else {
        final dateObj = app_date.DateUtils.fromString(date);
        final entry = HabitEntry(
          id: _uuid.v4(),
          habitId: habitId,
          date: date,
          dayOfWeek: app_date.DateUtils.getDayOfWeek(dateObj),
          weekNumber: app_date.DateUtils.getWeekNumber(dateObj),
          month: app_date.DateUtils.getMonth(dateObj),
          year: app_date.DateUtils.getYear(dateObj),
          isCompleted: true,
          completedAt: DateTime.now(),
        );
        await _db.insertHabitEntry(entry);
      }

      final habit = await _db.getHabitById(habitId);
      if (habit != null) {
        final xp = await _db.getTodayXp();
        final completions = await _db.getTodayCompletionsCount();
        final total = await _db.getTodayTotalHabitsCount();

        final notificationService = NotificationService();
        await notificationService.showHabitCompletedNotification(
          habitName: habit.name,
          xpEarned: habit.xpValue,
          streak: habit.streak,
        );

        if (completions >= total && total > 0) {
          await notificationService.showAllHabitsCompletedNotification(
            totalCompleted: completions,
            totalXP: xp,
          );
        }
      }

      BackgroundTaskService().triggerImmediateSync();

      return Result.success(null);
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  Future<Result<void>> markUndone(String habitId, String date) async {
    try {
      final existing = await _db.getHabitEntry(habitId, date);
      if (existing != null) {
        await _db.updateHabitEntry(existing.copyWith(
          isCompleted: false,
          completedAt: null,
          isSynced: false,
        ));
      }
      return Result.success(null);
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  Future<Result<List<HabitEntry>>> getEntriesForToday() async {
    try {
      final today = app_date.DateUtils.getTodayString();
      final entries = await _db.getEntriesForDate(today);
      return Result.success(entries);
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  Future<Result<Habit?>> getHabitById(String id) async {
    try {
      final habit = await _db.getHabitById(id);
      return Result.success(habit);
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  Future<int> getCurrentStreak(String habitId) async {
    return await _db.getCurrentStreak(habitId);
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

  R? fold<R>(R Function(String error) onError, R Function(T data) onSuccess) {
    if (isSuccess) {
      return onSuccess(data as T);
    } else {
      return onError(error!);
    }
  }
}