import 'package:equatable/equatable.dart';

class UserStats extends Equatable {
  final int totalXp;
  final int currentLevel;
  final String levelName;
  final int currentStreak;
  final int longestStreak;
  final int totalHabitsCompleted;
  final int perfectDays;
  final DateTime joinedDate;

  const UserStats({
    this.totalXp = 0,
    this.currentLevel = 1,
    this.levelName = 'Beginner',
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.totalHabitsCompleted = 0,
    this.perfectDays = 0,
    required this.joinedDate,
  });

  int get xpForNextLevel {
    switch (currentLevel) {
      case 1:
        return 100;
      case 2:
        return 250;
      case 3:
        return 500;
      case 4:
        return 1000;
      case 5:
        return 2000;
      case 6:
        return 4000;
      case 7:
        return 8000;
      default:
        return 10000;
    }
  }

  int get xpToNextLevel => xpForNextLevel - totalXp;

  double get levelProgress {
    int previousLevelXp = 0;
    switch (currentLevel) {
      case 2:
        previousLevelXp = 100;
        break;
      case 3:
        previousLevelXp = 250;
        break;
      case 4:
        previousLevelXp = 500;
        break;
      case 5:
        previousLevelXp = 1000;
        break;
      case 6:
        previousLevelXp = 2000;
        break;
      case 7:
        previousLevelXp = 4000;
        break;
      case 8:
        previousLevelXp = 8000;
        break;
      default:
        previousLevelXp = 0;
    }
    return ((totalXp - previousLevelXp) / (xpForNextLevel - previousLevelXp))
        .clamp(0.0, 1.0);
  }

  static String getLevelName(int level) {
    switch (level) {
      case 1:
        return 'Beginner';
      case 2:
        return 'Consistent';
      case 3:
        return 'Dedicated';
      case 4:
        return 'Disciplined';
      case 5:
        return 'Master';
      case 6:
        return 'Elite';
      case 7:
        return 'Champion';
      case 8:
        return 'Legend';
      default:
        return 'Beginner';
    }
  }

  static int getLevelFromXp(int xp) {
    if (xp >= 8000) return 8;
    if (xp >= 4000) return 7;
    if (xp >= 2000) return 6;
    if (xp >= 1000) return 5;
    if (xp >= 500) return 4;
    if (xp >= 250) return 3;
    if (xp >= 100) return 2;
    return 1;
  }

  UserStats copyWith({
    int? totalXp,
    int? currentLevel,
    String? levelName,
    int? currentStreak,
    int? longestStreak,
    int? totalHabitsCompleted,
    int? perfectDays,
    DateTime? joinedDate,
  }) {
    return UserStats(
      totalXp: totalXp ?? this.totalXp,
      currentLevel: currentLevel ?? this.currentLevel,
      levelName: levelName ?? this.levelName,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      totalHabitsCompleted: totalHabitsCompleted ?? this.totalHabitsCompleted,
      perfectDays: perfectDays ?? this.perfectDays,
      joinedDate: joinedDate ?? this.joinedDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalXp': totalXp,
      'currentLevel': currentLevel,
      'levelName': levelName,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'totalHabitsCompleted': totalHabitsCompleted,
      'perfectDays': perfectDays,
      'joinedDate': joinedDate.millisecondsSinceEpoch,
    };
  }

  factory UserStats.fromJson(Map<String, dynamic> json) {
    return UserStats(
      totalXp: json['totalXp'] as int? ?? 0,
      currentLevel: json['currentLevel'] as int? ?? 1,
      levelName: json['levelName'] as String? ?? 'Beginner',
      currentStreak: json['currentStreak'] as int? ?? 0,
      longestStreak: json['longestStreak'] as int? ?? 0,
      totalHabitsCompleted: json['totalHabitsCompleted'] as int? ?? 0,
      perfectDays: json['perfectDays'] as int? ?? 0,
      joinedDate: json['joinedDate'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['joinedDate'] as int)
          : DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [
        totalXp,
        currentLevel,
        levelName,
        currentStreak,
        longestStreak,
        totalHabitsCompleted,
        perfectDays,
        joinedDate,
      ];
}

class OverviewStats extends Equatable {
  final int totalCompletions;
  final int completionRate;
  final int bestStreak;
  final double changePercent;

  const OverviewStats({
    this.totalCompletions = 0,
    this.completionRate = 0,
    this.bestStreak = 0,
    this.changePercent = 0,
  });

  @override
  List<Object?> get props => [
        totalCompletions,
        completionRate,
        bestStreak,
        changePercent,
      ];
}

class DayXp extends Equatable {
  final String date;
  final int xp;
  final int completions;

  const DayXp({required this.date, required this.xp, this.completions = 0});

  @override
  List<Object?> get props => [date, xp, completions];
}

class DayCompletion extends Equatable {
  final String date;
  final int completed;
  final int total;
  final int xp;

  const DayCompletion({
    required this.date,
    required this.completed,
    required this.total,
    required this.xp,
  });

  double get percentage => total > 0 ? completed / total : 0;

  @override
  List<Object?> get props => [date, completed, total, xp];
}

class HabitStats extends Equatable {
  final String habitId;
  final String habitName;
  final String iconEmoji;
  final String colorHex;
  final int completionRate;
  final int currentStreak;
  final int bestStreak;
  final int totalCompletions;
  final DateTime startDate;

  const HabitStats({
    required this.habitId,
    required this.habitName,
    required this.iconEmoji,
    required this.colorHex,
    this.completionRate = 0,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.totalCompletions = 0,
    required this.startDate,
  });

  @override
  List<Object?> get props => [
        habitId,
        habitName,
        iconEmoji,
        colorHex,
        completionRate,
        currentStreak,
        bestStreak,
        totalCompletions,
        startDate,
      ];
}

class MoodCorrelationData extends Equatable {
  final List<int> moodScores;
  final List<int> habitCounts;

  const MoodCorrelationData({
    required this.moodScores,
    required this.habitCounts,
  });

  @override
  List<Object?> get props => [moodScores, habitCounts];
}