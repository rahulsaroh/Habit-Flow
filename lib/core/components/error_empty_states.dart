import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class ErrorState extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onRetry;
  final IconData icon;

  const ErrorState({
    super.key,
    this.title = 'Something went wrong',
    this.message = 'Please try again later',
    this.onRetry,
    this.icon = Icons.error_outline_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 80,
              color: AppColors.error.withOpacity(0.6),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final String title;
  final String message;
  final String emoji;
  final Widget? action;

  const EmptyState({
    super.key,
    this.title = 'Nothing here yet',
    this.message = 'Get started by adding something',
    this.emoji = '📭',
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              emoji,
              style: const TextStyle(fontSize: 64),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: 24),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyHabitsState extends StatelessWidget {
  final VoidCallback? onAddHabit;

  const EmptyHabitsState({super.key, this.onAddHabit});

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      title: 'No habits yet',
      message: 'Start building your routine by adding your first habit',
      emoji: '🌱',
      action: onAddHabit != null
          ? ElevatedButton.icon(
              onPressed: onAddHabit,
              icon: const Icon(Icons.add),
              label: const Text('Add Habit'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
            )
          : null,
    );
  }
}

class EmptyMoodState extends StatelessWidget {
  final VoidCallback? onLogMood;

  const EmptyMoodState({super.key, this.onLogMood});

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      title: 'No mood logs yet',
      message: 'Track how you feel to see patterns over time',
      emoji: '🌟',
      action: onLogMood != null
          ? ElevatedButton.icon(
              onPressed: onLogMood,
              icon: const Icon(Icons.mood),
              label: const Text('Log Mood'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
            )
          : null,
    );
  }
}

class EmptyAchievementsState extends StatelessWidget {
  const EmptyAchievementsState({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      title: 'No achievements yet',
      message: 'Complete habits to unlock achievements',
      emoji: '🏆',
    );
  }
}

class EmptyChartState extends StatelessWidget {
  final String message;

  const EmptyChartState({
    super.key,
    this.message = 'Complete habits to see your progress',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            '📅',
            style: TextStyle(fontSize: 48),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
