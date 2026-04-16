import 'package:equatable/equatable.dart';

class HabitEntry extends Equatable {
  final String id;
  final String habitId;
  final String date;
  final String dayOfWeek;
  final String weekNumber;
  final String month;
  final int year;
  final bool isCompleted;
  final DateTime? completedAt;
  final bool isSynced;
  final int syncAttempts;

  const HabitEntry({
    required this.id,
    required this.habitId,
    required this.date,
    required this.dayOfWeek,
    required this.weekNumber,
    required this.month,
    required this.year,
    this.isCompleted = false,
    this.completedAt,
    this.isSynced = false,
    this.syncAttempts = 0,
  });

  HabitEntry copyWith({
    String? id,
    String? habitId,
    String? date,
    String? dayOfWeek,
    String? weekNumber,
    String? month,
    int? year,
    bool? isCompleted,
    DateTime? completedAt,
    bool? isSynced,
    int? syncAttempts,
  }) {
    return HabitEntry(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      date: date ?? this.date,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      weekNumber: weekNumber ?? this.weekNumber,
      month: month ?? this.month,
      year: year ?? this.year,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      isSynced: isSynced ?? this.isSynced,
      syncAttempts: syncAttempts ?? this.syncAttempts,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'habitId': habitId,
      'date': date,
      'dayOfWeek': dayOfWeek,
      'weekNumber': weekNumber,
      'month': month,
      'year': year,
      'isCompleted': isCompleted ? 1 : 0,
      'completedAt': completedAt?.millisecondsSinceEpoch,
      'isSynced': isSynced ? 1 : 0,
      'syncAttempts': syncAttempts,
    };
  }

  factory HabitEntry.fromJson(Map<String, dynamic> json) {
    return HabitEntry(
      id: json['id'] as String,
      habitId: json['habitId'] as String,
      date: json['date'] as String,
      dayOfWeek: json['dayOfWeek'] as String,
      weekNumber: json['weekNumber'] as String,
      month: json['month'] as String,
      year: json['year'] as int,
      isCompleted: json['isCompleted'] == 1,
      completedAt: json['completedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['completedAt'] as int)
          : null,
      isSynced: json['isSynced'] == 1,
      syncAttempts: json['syncAttempts'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        id,
        habitId,
        date,
        dayOfWeek,
        weekNumber,
        month,
        year,
        isCompleted,
        completedAt,
        isSynced,
        syncAttempts,
      ];
}

class HabitWithCompletion {
  final String habitId;
  final String habitName;
  final String iconEmoji;
  final String colorHex;
  final int xpValue;
  final int streak;
  final bool isCompleted;

  const HabitWithCompletion({
    required this.habitId,
    required this.habitName,
    required this.iconEmoji,
    required this.colorHex,
    required this.xpValue,
    required this.streak,
    required this.isCompleted,
  });
}