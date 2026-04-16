import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/designsystem/theme/app_colors.dart';
import '../../../core/designsystem/theme/app_typography.dart';
import '../../../core/gamification/xp_engine.dart';
import '../../../domain/model/achievement.dart' as domain;
import '../../../data/local/database/app_database.dart';
import '../../../data/repository/preferences_repository.dart';

final achievementsViewModelProvider = ChangeNotifierProvider((ref) {
  return AchievementsViewModel(ref);
});

class AchievementsViewModel extends ChangeNotifier {
  final Ref _ref;
  
  List<domain.Achievement> _achievements = [];
  domain.AchievementCategory? _selectedCategory;
  bool _isLoading = false;
  int _unlockedCount = 0;
  int _totalXpEarned = 0;
  int _currentLevel = 1;
  int _currentXp = 0;

  List<domain.Achievement> get achievements => _selectedCategory == null
      ? _achievements
      : _achievements.where((a) => a.category == _selectedCategory).toList();
  
  domain.AchievementCategory? get selectedCategory => _selectedCategory;
  bool get isLoading => _isLoading;
  int get unlockedCount => _unlockedCount;
  int get totalXpEarned => _totalXpEarned;
  int get currentLevel => _currentLevel;
  int get currentXp => _currentXp;

  AchievementsViewModel(this._ref) {
    loadAchievements();
  }

  Future<void> loadAchievements() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = _ref.read(appDatabaseProvider);
      final prefs = _ref.read(preferencesRepositoryProvider);
      
      _currentXp = await prefs.getTotalXp() ?? 0;
      _currentLevel = LevelSystem.getCurrentLevel(_currentXp);
      
      final unlockedAchievements = await db.getUnlockedAchievements();
      final unlockedIds = unlockedAchievements.map((a) => a.id).toSet();
      
      final habitCount = (await db.getActiveHabits()).length;
      
      _achievements = domain.PredefinedAchievements.all.map((predefined) {
        final isUnlocked = unlockedIds.contains(predefined.id);
        
        int progress = 0;
        if (predefined.requiredCompletions != null) {
          progress = isUnlocked 
              ? predefined.requiredCompletions!
              : _calculateCompletionsProgress(db);
        } else if (predefined.requiredStreak != null) {
          progress = isUnlocked 
              ? predefined.requiredStreak!
              : _calculateStreakProgress(db);
        } else if (predefined.requiredXp != null) {
          progress = _currentXp;
        }

        return domain.Achievement(
          id: predefined.id,
          title: predefined.title,
          description: predefined.description,
          iconEmoji: predefined.iconEmoji,
          requiredXp: predefined.requiredXp,
          requiredStreak: predefined.requiredStreak,
          requiredCompletions: predefined.requiredCompletions,
          isUnlocked: isUnlocked,
          unlockedAt: isUnlocked ? DateTime.now() : null,
          category: predefined.category,
          currentProgress: progress,
        );
      }).toList();

      _unlockedCount = _achievements.where((a) => a.isUnlocked).length;
      _totalXpEarned = _unlockedCount * 10;
    } catch (e) {
      debugPrint('Error loading achievements: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  int _calculateCompletionsProgress(AppDatabase db) {
    return 0;
  }

  int _calculateStreakProgress(AppDatabase db) {
    return 0;
  }

  void setCategory(domain.AchievementCategory? category) {
    _selectedCategory = category;
    notifyListeners();
  }
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase.instance;
});

final preferencesRepositoryProvider = Provider<PreferencesRepository>((ref) {
  return PreferencesRepository();
});

class AchievementListScreen extends ConsumerWidget {
  const AchievementListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.watch(achievementsViewModelProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text('Achievements', style: AppTypography.h2),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          _buildStatsBar(viewModel),
          _buildCategoryTabs(viewModel),
          Expanded(
            child: viewModel.isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: viewModel.achievements.length,
                    itemBuilder: (context, index) {
                      return _buildAchievementCard(viewModel.achievements[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsBar(AchievementsViewModel viewModel) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: AppColors.surface,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            icon: Icons.emoji_events,
            value: '${viewModel.unlockedCount}/${domain.PredefinedAchievements.all.length}',
            label: 'Unlocked',
            color: AppColors.accentYellow,
          ),
          _buildStatItem(
            icon: Icons.star,
            value: '${viewModel.totalXpEarned}',
            label: 'XP Earned',
            color: AppColors.primary,
          ),
          _buildStatItem(
            icon: Icons.trending_up,
            value: 'L${viewModel.currentLevel}',
            label: 'Level',
            color: AppColors.secondary,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTypography.h3.copyWith(color: color),
        ),
        Text(
          label,
          style: AppTypography.caption.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryTabs(AchievementsViewModel viewModel) {
    final categories = [null, ...domain.AchievementCategory.values];
    final labels = ['All', 'Streaks', 'Completion', 'XP', 'Special', 'Mood'];

    return Container(
      height: 50,
      color: AppColors.surface,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = viewModel.selectedCategory == category;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => viewModel.setCategory(category),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: Text(
                    labels[index],
                    style: AppTypography.bodyMedium.copyWith(
                      color: isSelected ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAchievementCard(domain.Achievement achievement) {
    final isLocked = !achievement.isUnlocked;
    final color = _getCategoryColor(achievement.category);
    final progress = achievement.progress;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isLocked ? AppColors.surface : color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isLocked ? AppColors.border : color,
          width: isLocked ? 1 : 2,
        ),
        boxShadow: isLocked
            ? null
            : [
                BoxShadow(
                  color: color.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _buildAchievementIcon(achievement, color, isLocked),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        achievement.title,
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isLocked
                              ? AppColors.textSecondary
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        achievement.description,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (isLocked) ...[
                        const SizedBox(height: 8),
                        _buildProgressBar(progress, color),
                        const SizedBox(height: 4),
                        Text(
                          _getProgressText(achievement),
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (achievement.isUnlocked)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      size: 12,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Unlocked',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.success,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (isLocked)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.textHint.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Locked',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textHint,
                    fontSize: 10,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAchievementIcon(domain.Achievement achievement, Color color, bool isLocked) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: isLocked 
            ? AppColors.surfaceVariant 
            : color.withOpacity(0.15),
        shape: BoxShape.circle,
        border: Border.all(
          color: isLocked ? AppColors.border : color,
          width: 2,
        ),
      ),
      child: Center(
        child: Text(
          achievement.iconEmoji,
          style: TextStyle(
            fontSize: 24,
            color: isLocked ? Colors.grey : null,
          ),
        ),
      ),
    );
  }

  Widget _buildProgressBar(double progress, Color color) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: progress,
        backgroundColor: AppColors.border,
        valueColor: AlwaysStoppedAnimation<Color>(color),
        minHeight: 6,
      ),
    );
  }

  String _getProgressText(domain.Achievement achievement) {
    final progress = achievement.currentProgress;
    final target = achievement.requiredStreak ?? 
                   achievement.requiredCompletions ?? 
                   achievement.requiredXp ?? 0;
    return '$progress / $target';
  }

  Color _getCategoryColor(domain.AchievementCategory category) {
    switch (category) {
      case domain.AchievementCategory.streak:
        return const Color(0xFFFF7043);
      case domain.AchievementCategory.completion:
        return AppColors.primary;
      case domain.AchievementCategory.xp:
        return const Color(0xFFFFD700);
      case domain.AchievementCategory.mood:
        return AppColors.secondary;
      case domain.AchievementCategory.special:
        return const Color(0xFFEC407A);
    }
  }
}
