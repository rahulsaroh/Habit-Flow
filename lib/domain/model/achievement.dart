import 'package:equatable/equatable.dart';

enum AchievementCategory {
  streak,
  completion,
  xp,
  special,
  mood,
}

class Achievement extends Equatable {
  final String id;
  final String title;
  final String description;
  final String iconEmoji;
  final int? requiredXp;
  final int? requiredStreak;
  final int? requiredCompletions;
  final bool isUnlocked;
  final DateTime? unlockedAt;
  final AchievementCategory category;
  final int currentProgress;

  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.iconEmoji,
    this.requiredXp,
    this.requiredStreak,
    this.requiredCompletions,
    this.isUnlocked = false,
    this.unlockedAt,
    required this.category,
    this.currentProgress = 0,
  });

  double get progress {
    if (requiredStreak != null) {
      return (currentProgress / requiredStreak!).clamp(0.0, 1.0);
    }
    if (requiredCompletions != null) {
      return (currentProgress / requiredCompletions!).clamp(0.0, 1.0);
    }
    if (requiredXp != null) {
      return (currentProgress / requiredXp!).clamp(0.0, 1.0);
    }
    return isUnlocked ? 1.0 : 0.0;
  }

  Achievement copyWith({
    String? id,
    String? title,
    String? description,
    String? iconEmoji,
    int? requiredXp,
    int? requiredStreak,
    int? requiredCompletions,
    bool? isUnlocked,
    DateTime? unlockedAt,
    AchievementCategory? category,
    int? currentProgress,
  }) {
    return Achievement(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      iconEmoji: iconEmoji ?? this.iconEmoji,
      requiredXp: requiredXp ?? this.requiredXp,
      requiredStreak: requiredStreak ?? this.requiredStreak,
      requiredCompletions: requiredCompletions ?? this.requiredCompletions,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      category: category ?? this.category,
      currentProgress: currentProgress ?? this.currentProgress,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'iconEmoji': iconEmoji,
      'requiredXp': requiredXp,
      'requiredStreak': requiredStreak,
      'requiredCompletions': requiredCompletions,
      'isUnlocked': isUnlocked ? 1 : 0,
      'unlockedAt': unlockedAt?.millisecondsSinceEpoch,
      'category': category.index,
      'currentProgress': currentProgress,
    };
  }

  factory Achievement.fromJson(Map<String, dynamic> json) {
    return Achievement(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      iconEmoji: json['iconEmoji'] as String,
      requiredXp: json['requiredXp'] as int?,
      requiredStreak: json['requiredStreak'] as int?,
      requiredCompletions: json['requiredCompletions'] as int?,
      isUnlocked: json['isUnlocked'] == 1,
      unlockedAt: json['unlockedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['unlockedAt'] as int)
          : null,
      category: AchievementCategory.values[json['category'] as int],
      currentProgress: json['currentProgress'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        iconEmoji,
        requiredXp,
        requiredStreak,
        requiredCompletions,
        isUnlocked,
        unlockedAt,
        category,
        currentProgress,
      ];
}

class PredefinedAchievements {
  static const List<Achievement> all = [
    Achievement(
      id: 'first_step',
      title: 'First Step',
      description: 'Complete your first habit',
      iconEmoji: '🎯',
      category: AchievementCategory.completion,
      requiredCompletions: 1,
    ),
    Achievement(
      id: 'early_bird',
      title: 'Early Bird',
      description: 'Complete a habit before 8 AM',
      iconEmoji: '🌅',
      category: AchievementCategory.special,
      requiredStreak: 1,
    ),
    Achievement(
      id: 'week_warrior',
      title: 'Week Warrior',
      description: 'Achieve a 7-day streak',
      iconEmoji: '⚡',
      category: AchievementCategory.streak,
      requiredStreak: 7,
    ),
    Achievement(
      id: 'perfect_day',
      title: 'Perfect Day',
      description: 'Complete all habits in one day',
      iconEmoji: '⭐',
      category: AchievementCategory.completion,
      requiredCompletions: 1,
    ),
    Achievement(
      id: 'month_master',
      title: 'Month Master',
      description: 'Achieve a 30-day streak',
      iconEmoji: '👑',
      category: AchievementCategory.streak,
      requiredStreak: 30,
    ),
    Achievement(
      id: 'century',
      title: 'Century',
      description: 'Earn 100 total XP',
      iconEmoji: '💯',
      category: AchievementCategory.xp,
      requiredXp: 100,
    ),
    Achievement(
      id: 'level_up',
      title: 'Level Up',
      description: 'Reach Level 2',
      iconEmoji: '🆙',
      category: AchievementCategory.xp,
      requiredXp: 100,
    ),
    Achievement(
      id: 'habit_hero',
      title: 'Habit Hero',
      description: 'Create 10 habits',
      iconEmoji: '🦸',
      category: AchievementCategory.completion,
      requiredCompletions: 10,
    ),
    Achievement(
      id: 'consistent',
      title: 'Consistent',
      description: '3 habits with 7-day streaks simultaneously',
      iconEmoji: '🏅',
      category: AchievementCategory.streak,
      requiredStreak: 7,
    ),
    Achievement(
      id: 'perfect_week',
      title: 'Perfect Week',
      description: '7 consecutive perfect days',
      iconEmoji: '🏆',
      category: AchievementCategory.completion,
      requiredCompletions: 7,
    ),
    Achievement(
      id: 'legend',
      title: 'Legend',
      description: 'Reach Level 5',
      iconEmoji: '🌟',
      category: AchievementCategory.xp,
      requiredXp: 1000,
    ),
    Achievement(
      id: 'social_streak',
      title: 'Social Streak',
      description: 'Log mood for 7 consecutive days',
      iconEmoji: '😊',
      category: AchievementCategory.mood,
      requiredStreak: 7,
    ),
  ];
}