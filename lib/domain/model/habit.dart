import 'package:equatable/equatable.dart';

enum HabitFrequency { daily, weekly, monthly, quarterly, yearly }

enum HabitCategory {
  health,
  fitness,
  mind,
  water,
  sleep,
  food,
  social,
  learning;

  String get color {
    switch (this) {
      case HabitCategory.health:
        return '#4CAF82';
      case HabitCategory.fitness:
        return '#FF7043';
      case HabitCategory.mind:
        return '#7C6FCD';
      case HabitCategory.water:
        return '#42A5F5';
      case HabitCategory.sleep:
        return '#5C6BC0';
      case HabitCategory.food:
        return '#FF8F00';
      case HabitCategory.social:
        return '#EC407A';
      case HabitCategory.learning:
        return '#26C6DA';
    }
  }

  String get defaultEmoji {
    switch (this) {
      case HabitCategory.health:
        return '💚';
      case HabitCategory.fitness:
        return '🧡';
      case HabitCategory.mind:
        return '💜';
      case HabitCategory.water:
        return '💙';
      case HabitCategory.sleep:
        return '🩵';
      case HabitCategory.food:
        return '🧡';
      case HabitCategory.social:
        return '💗';
      case HabitCategory.learning:
        return '🩵';
    }
  }
}

class Habit extends Equatable {
  final String id;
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
  final String reminderTime;
  final int columnIndex;
  final String targetSheet;
  final bool isActive;
  final bool isOneTimeTask;
  final DateTime createdAt;
  final int streak;
  final int bestStreak;
  final int totalCompletions;

  const Habit({
    required this.id,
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
    this.reminderTime = '08:00',
    this.columnIndex = 0,
    this.targetSheet = 'Daily',
    this.isActive = true,
    this.isOneTimeTask = false,
    required this.createdAt,
    this.streak = 0,
    this.bestStreak = 0,
    this.totalCompletions = 0,
  });

  Habit copyWith({
    String? id,
    String? name,
    String? description,
    HabitFrequency? frequency,
    HabitCategory? category,
    String? iconEmoji,
    String? colorHex,
    int? xpValue,
    List<int>? targetDaysOfWeek,
    int? targetDayOfMonth,
    bool? reminderEnabled,
    String? reminderTime,
    int? columnIndex,
    String? targetSheet,
    bool? isActive,
    bool? isOneTimeTask,
    DateTime? createdAt,
    int? streak,
    int? bestStreak,
    int? totalCompletions,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      frequency: frequency ?? this.frequency,
      category: category ?? this.category,
      iconEmoji: iconEmoji ?? this.iconEmoji,
      colorHex: colorHex ?? this.colorHex,
      xpValue: xpValue ?? this.xpValue,
      targetDaysOfWeek: targetDaysOfWeek ?? this.targetDaysOfWeek,
      targetDayOfMonth: targetDayOfMonth ?? this.targetDayOfMonth,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderTime: reminderTime ?? this.reminderTime,
      columnIndex: columnIndex ?? this.columnIndex,
      targetSheet: targetSheet ?? this.targetSheet,
      isActive: isActive ?? this.isActive,
      isOneTimeTask: isOneTimeTask ?? this.isOneTimeTask,
      createdAt: createdAt ?? this.createdAt,
      streak: streak ?? this.streak,
      bestStreak: bestStreak ?? this.bestStreak,
      totalCompletions: totalCompletions ?? this.totalCompletions,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'frequency': frequency.index,
      'category': category.index,
      'iconEmoji': iconEmoji,
      'colorHex': colorHex,
      'xpValue': xpValue,
      'targetDaysOfWeek': targetDaysOfWeek.join(','),
      'targetDayOfMonth': targetDayOfMonth,
      'reminderEnabled': reminderEnabled ? 1 : 0,
      'reminderTime': reminderTime,
      'columnIndex': columnIndex,
      'targetSheet': targetSheet,
      'isActive': isActive ? 1 : 0,
      'isOneTimeTask': isOneTimeTask ? 1 : 0,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'streak': streak,
      'bestStreak': bestStreak,
      'totalCompletions': totalCompletions,
    };
  }

  factory Habit.fromJson(Map<String, dynamic> json) {
    return Habit(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      frequency: HabitFrequency.values[json['frequency'] as int],
      category: HabitCategory.values[json['category'] as int],
      iconEmoji: json['iconEmoji'] as String,
      colorHex: json['colorHex'] as String,
      xpValue: json['xpValue'] as int? ?? 1,
      targetDaysOfWeek: (json['targetDaysOfWeek'] as String?)
              ?.split(',')
              .where((s) => s.isNotEmpty)
              .map((s) => int.parse(s))
              .toList() ??
          [],
      targetDayOfMonth: json['targetDayOfMonth'] as int? ?? 1,
      reminderEnabled: json['reminderEnabled'] == 1,
      reminderTime: json['reminderTime'] as String? ?? '08:00',
      columnIndex: json['columnIndex'] as int? ?? 0,
      targetSheet: json['targetSheet'] as String? ?? 'Daily',
      isActive: json['isActive'] != 0,
      isOneTimeTask: json['isOneTimeTask'] == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
      streak: json['streak'] as int? ?? 0,
      bestStreak: json['bestStreak'] as int? ?? 0,
      totalCompletions: json['totalCompletions'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        frequency,
        category,
        iconEmoji,
        colorHex,
        xpValue,
        targetDaysOfWeek,
        targetDayOfMonth,
        reminderEnabled,
        reminderTime,
        columnIndex,
        targetSheet,
        isActive,
        isOneTimeTask,
        createdAt,
        streak,
        bestStreak,
        totalCompletions,
      ];
}