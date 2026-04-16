import 'package:flutter/foundation.dart';
import '../../../domain/model/habit.dart';
import '../../../domain/model/habit_entry.dart';
import '../../../domain/model/mood_entry.dart';
import '../../../domain/model/achievement.dart';

class XpEngine {
  XpEngine();

  Future<int> calculateXpForCompletion({
    required Habit habit,
    required int currentStreak,
    required bool isPerfectDay,
    required bool isPerfectWeek,
    required DateTime completedAt,
    required bool moodLoggedToday,
  }) async {
    int xp = habit.xpValue;

    xp += _calculateStreakBonus(xp, currentStreak);
    
    if (isPerfectDay) {
      xp += 5;
    }
    
    if (isPerfectWeek) {
      xp += 25;
    }
    
    if (completedAt.hour < 10) {
      xp += 1;
    }
    
    if (moodLoggedToday) {
      xp += 2;
    }

    return xp;
  }

  int _calculateStreakBonus(int baseXp, int streak) {
    final multiplier = 1.0 + (streak * 0.1);
    final cappedMultiplier = multiplier.clamp(1.0, 1.5);
    final bonusXp = (baseXp * cappedMultiplier).round() - baseXp;
    return bonusXp;
  }
}

class LevelSystem {
  static const List<LevelConfig> levels = [
    LevelConfig(level: 1, minXp: 0, maxXp: 99, name: 'Beginner', emoji: '🌱', badgeColor: 0xFF9E9E9E),
    LevelConfig(level: 2, minXp: 100, maxXp: 249, name: 'Consistent', emoji: '🌿', badgeColor: 0xFF4CAF82),
    LevelConfig(level: 3, minXp: 250, maxXp: 499, name: 'Dedicated', emoji: '🌳', badgeColor: 0xFF2196F3),
    LevelConfig(level: 4, minXp: 500, maxXp: 999, name: 'Disciplined', emoji: '💪', badgeColor: 0xFF7C6FCD),
    LevelConfig(level: 5, minXp: 1000, maxXp: 1999, name: 'Master', emoji: '🏅', badgeColor: 0xFFFFD700),
    LevelConfig(level: 6, minXp: 2000, maxXp: 3999, name: 'Elite', emoji: '👑', badgeColor: 0xFFFF7043),
    LevelConfig(level: 7, minXp: 4000, maxXp: 7999, name: 'Champion', emoji: '🏆', badgeColor: 0xFFF44336),
    LevelConfig(level: 8, minXp: 8000, maxXp: 999999, name: 'Legend', emoji: '🌟', badgeColor: 0xFFFF00FF),
  ];

  static LevelConfig getLevelForXp(int xp) {
    for (final level in levels.reversed) {
      if (xp >= level.minXp) {
        return level;
      }
    }
    return levels.first;
  }

  static int getCurrentLevel(int xp) {
    return getLevelForXp(xp).level;
  }

  static int getXpToNextLevel(int currentXp) {
    final current = getLevelForXp(currentXp);
    if (current.level >= levels.length) {
      return 0;
    }
    return current.maxXp - currentXp + 1;
  }

  static int getXpForLevel(int level) {
    if (level < 1 || level > levels.length) return 0;
    return levels[level - 1].minXp;
  }

  static bool didLevelUp(int oldXp, int newXp) {
    final oldLevel = getLevelForXp(oldXp).level;
    final newLevel = getLevelForXp(newXp).level;
    return newLevel > oldLevel;
  }
}

class LevelConfig {
  final int level;
  final int minXp;
  final int maxXp;
  final String name;
  final String emoji;
  final int badgeColor;

  const LevelConfig({
    required this.level,
    required this.minXp,
    required this.maxXp,
    required this.name,
    required this.emoji,
    required this.badgeColor,
  });
}

class AchievementEngine {
  final List<Achievement> _achievements;
  final List<Achievement> _unlockedAchievements = [];
  int _totalXpEarned = 0;

  AchievementEngine() : _achievements = _initializeAchievements();

  static List<Achievement> _initializeAchievements() {
    return [
      Achievement(
        id: 'first_step',
        name: 'First Step',
        description: 'Complete 1 habit ever',
        emoji: '🎯',
        category: AchievementCategory.streak,
        xpReward: 10,
        requirement: const AchievementRequirement(type: RequirementType.totalCompletions, target: 1),
      ),
      Achievement(
        id: 'week_warrior',
        name: 'Week Warrior',
        description: '7-day streak any habit',
        emoji: '⚡',
        category: AchievementCategory.streak,
        xpReward: 10,
        requirement: const AchievementRequirement(type: RequirementType.streak, target: 7),
      ),
      Achievement(
        id: 'month_master',
        name: 'Month Master',
        description: '30-day streak any habit',
        emoji: '👑',
        category: AchievementCategory.streak,
        xpReward: 25,
        requirement: const AchievementRequirement(type: RequirementType.streak, target: 30),
      ),
      Achievement(
        id: 'iron_will',
        name: 'Iron Will',
        description: '60-day streak any habit',
        emoji: '🔩',
        category: AchievementCategory.streak,
        xpReward: 50,
        requirement: const AchievementRequirement(type: RequirementType.streak, target: 60),
      ),
      Achievement(
        id: 'perfect_day',
        name: 'Perfect Day',
        description: 'All habits done in 1 day',
        emoji: '⭐',
        category: AchievementCategory.completion,
        xpReward: 15,
        requirement: const AchievementRequirement(type: RequirementType.perfectDay, target: 1),
      ),
      Achievement(
        id: 'perfect_week',
        name: 'Perfect Week',
        description: '7 consecutive perfect days',
        emoji: '🏆',
        category: AchievementCategory.completion,
        xpReward: 25,
        requirement: const AchievementRequirement(type: RequirementType.perfectWeek, target: 7),
      ),
      Achievement(
        id: 'habit_collector',
        name: 'Habit Collector',
        description: 'Create 5 habits',
        emoji: '📦',
        category: AchievementCategory.completion,
        xpReward: 10,
        requirement: const AchievementRequirement(type: RequirementType.habitCount, target: 5),
      ),
      Achievement(
        id: 'habit_hero',
        name: 'Habit Hero',
        description: 'Create 10 habits',
        emoji: '🦸',
        category: AchievementCategory.completion,
        xpReward: 20,
        requirement: const AchievementRequirement(type: RequirementType.habitCount, target: 10),
      ),
      Achievement(
        id: 'century',
        name: 'Century',
        description: 'Earn 100 total XP',
        emoji: '💯',
        category: AchievementCategory.xp,
        xpReward: 15,
        requirement: const AchievementRequirement(type: RequirementType.totalXp, target: 100),
      ),
      Achievement(
        id: 'level_up',
        name: 'Level Up',
        description: 'Reach Level 2',
        emoji: '🆙',
        category: AchievementCategory.xp,
        xpReward: 10,
        requirement: const AchievementRequirement(type: RequirementType.level, target: 2),
      ),
      Achievement(
        id: 'gold_standard',
        name: 'Gold Standard',
        description: 'Reach Level 5',
        emoji: '🥇',
        category: AchievementCategory.xp,
        xpReward: 25,
        requirement: const AchievementRequirement(type: RequirementType.level, target: 5),
      ),
      Achievement(
        id: 'legend_status',
        name: 'Legend Status',
        description: 'Reach Level 8',
        emoji: '🌟',
        category: AchievementCategory.xp,
        xpReward: 50,
        requirement: const AchievementRequirement(type: RequirementType.level, target: 8),
      ),
      Achievement(
        id: 'mood_tracker',
        name: 'Mood Tracker',
        description: 'Log mood 7 days in a row',
        emoji: '😊',
        category: AchievementCategory.mood,
        xpReward: 10,
        requirement: const AchievementRequirement(type: RequirementType.moodStreak, target: 7),
      ),
      Achievement(
        id: 'self_aware',
        name: 'Self Aware',
        description: 'Log mood 30 days in a row',
        emoji: '🧘',
        category: AchievementCategory.mood,
        xpReward: 25,
        requirement: const AchievementRequirement(type: RequirementType.moodStreak, target: 30),
      ),
      Achievement(
        id: 'early_bird',
        name: 'Early Bird',
        description: 'Complete habit before 7 AM',
        emoji: '🌅',
        category: AchievementCategory.special,
        xpReward: 10,
        requirement: const AchievementRequirement(type: RequirementType.earlyCompletion, target: 1),
      ),
      Achievement(
        id: 'night_owl',
        name: 'Night Owl',
        description: 'Complete habit after 10 PM',
        emoji: '🦉',
        category: AchievementCategory.special,
        xpReward: 10,
        requirement: const AchievementRequirement(type: RequirementType.lateCompletion, target: 1),
      ),
      Achievement(
        id: 'weekend_warrior',
        name: 'Weekend Warrior',
        description: 'Perfect Sat + Sun',
        emoji: '🏄',
        category: AchievementCategory.special,
        xpReward: 15,
        requirement: const AchievementRequirement(type: RequirementType.perfectWeekend, target: 1),
      ),
    ];
  }

  List<Achievement> get allAchievements => _achievements;
  List<Achievement> get unlockedAchievements => _unlockedAchievements;
  int get totalXpEarned => _totalXpEarned;

  List<Achievement> getAchievementsForCategory(AchievementCategory? category) {
    if (category == null) return _achievements;
    return _achievements.where((a) => a.category == category).toList();
  }

  List<Achievement> checkAndUnlockAchievements(AchievementCheckData data) {
    final newlyUnlocked = <Achievement>[];

    for (final achievement in _achievements) {
      if (_unlockedAchievements.any((a) => a.id == achievement.id)) {
        continue;
      }

      if (_checkAchievement(achievement, data)) {
        _unlockedAchievements.add(achievement);
        _totalXpEarned += achievement.xpReward;
        newlyUnlocked.add(achievement);
      }
    }

    return newlyUnlocked;
  }

  bool _checkAchievement(Achievement achievement, AchievementCheckData data) {
    final req = achievement.requirement;
    
    switch (req.type) {
      case RequirementType.totalCompletions:
        return data.totalCompletions >= req.target;
      case RequirementType.streak:
        return data.currentStreak >= req.target;
      case RequirementType.perfectDay:
        return data.perfectDays >= req.target;
      case RequirementType.perfectWeek:
        return data.consecutivePerfectDays >= req.target;
      case RequirementType.habitCount:
        return data.habitCount >= req.target;
      case RequirementType.totalXp:
        return data.totalXp >= req.target;
      case RequirementType.level:
        return data.currentLevel >= req.target;
      case RequirementType.moodStreak:
        return data.moodStreak >= req.target;
      case RequirementType.earlyCompletion:
        return data.earlyCompletions >= req.target;
      case RequirementType.lateCompletion:
        return data.lateCompletions >= req.target;
      case RequirementType.perfectWeekend:
        return data.perfectWeekends >= req.target;
    }
  }

  int getProgress(Achievement achievement, AchievementCheckData data) {
    final req = achievement.requirement;
    
    switch (req.type) {
      case RequirementType.totalCompletions:
        return data.totalCompletions;
      case RequirementType.streak:
        return data.currentStreak;
      case RequirementType.perfectDay:
        return data.perfectDays;
      case RequirementType.perfectWeek:
        return data.consecutivePerfectDays;
      case RequirementType.habitCount:
        return data.habitCount;
      case RequirementType.totalXp:
        return data.totalXp;
      case RequirementType.level:
        return data.currentLevel;
      case RequirementType.moodStreak:
        return data.moodStreak;
      case RequirementType.earlyCompletion:
        return data.earlyCompletions;
      case RequirementType.lateCompletion:
        return data.lateCompletions;
      case RequirementType.perfectWeekend:
        return data.perfectWeekends;
    }
  }
}

class Achievement {
  final String id;
  final String name;
  final String description;
  final String emoji;
  final AchievementCategory category;
  final int xpReward;
  final AchievementRequirement requirement;

  const Achievement({
    required this.id,
    required this.name,
    required this.description,
    required this.emoji,
    required this.category,
    required this.xpReward,
    required this.requirement,
  });

  Achievement copyWith({bool? isUnlocked, DateTime? unlockedAt}) {
    return Achievement(
      id: id,
      name: name,
      description: description,
      emoji: emoji,
      category: category,
      xpReward: xpReward,
      requirement: requirement,
    );
  }
}

enum AchievementCategory { streak, completion, xp, mood, special }

class AchievementRequirement {
  final RequirementType type;
  final int target;

  const AchievementRequirement({
    required this.type,
    required this.target,
  });
}

enum RequirementType {
  totalCompletions,
  streak,
  perfectDay,
  perfectWeek,
  habitCount,
  totalXp,
  level,
  moodStreak,
  earlyCompletion,
  lateCompletion,
  perfectWeekend,
}

class AchievementCheckData {
  final int totalCompletions;
  final int currentStreak;
  final int perfectDays;
  final int consecutivePerfectDays;
  final int habitCount;
  final int totalXp;
  final int currentLevel;
  final int moodStreak;
  final int earlyCompletions;
  final int lateCompletions;
  final int perfectWeekends;

  const AchievementCheckData({
    this.totalCompletions = 0,
    this.currentStreak = 0,
    this.perfectDays = 0,
    this.consecutivePerfectDays = 0,
    this.habitCount = 0,
    this.totalXp = 0,
    this.currentLevel = 1,
    this.moodStreak = 0,
    this.earlyCompletions = 0,
    this.lateCompletions = 0,
    this.perfectWeekends = 0,
  });
}

class StreakCalculator {
  static Future<int> calculateStreak(List<HabitEntry> entries) async {
    if (entries.isEmpty) return 0;

    int streak = 0;
    DateTime? lastCompletedDate;
    
    final sortedEntries = entries.toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    for (final entry in sortedEntries) {
      if (!entry.isCompleted) continue;
      
      final entryDate = DateTime.tryParse(entry.date);
      if (entryDate == null) continue;
      
      if (lastCompletedDate == null) {
        final today = DateTime.now();
        final yesterday = today.subtract(const Duration(days: 1));
        if (_isSameDay(entryDate, today) || _isSameDay(entryDate, yesterday)) {
          streak = 1;
          lastCompletedDate = entryDate;
        } else {
          break;
        }
      } else {
        final diff = lastCompletedDate.difference(entryDate).inDays;
        if (diff == 1) {
          streak++;
          lastCompletedDate = entryDate;
        } else {
          break;
        }
      }
    }
    
    return streak;
  }

  static bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
