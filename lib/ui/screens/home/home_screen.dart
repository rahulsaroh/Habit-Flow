import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/designsystem/theme/app_colors.dart';
import '../../../core/designsystem/theme/app_typography.dart';
import '../../../core/designsystem/theme/app_shapes.dart';
import '../../../domain/model/habit.dart';
import '../../../domain/model/mood_entry.dart';
import '../../../domain/model/habit_entry.dart';
import '../../../core/utils/date_utils.dart' as app_date;
import '../../../data/worker/sync_worker.dart';
import '../mood/mood_selection_sheet.dart';
import 'home_viewmodel.dart';

class HomeTabScreen extends ConsumerStatefulWidget {
  const HomeTabScreen({super.key});

  @override
  ConsumerState<HomeTabScreen> createState() => _HomeTabScreenState();
}

class _HomeTabScreenState extends ConsumerState<HomeTabScreen>
    with TickerProviderStateMixin {
  late AnimationController _xpAnimationController;
  late Animation<double> _xpAnimation;

  @override
  void initState() {
    super.initState();
    _xpAnimationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _xpAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _xpAnimationController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _xpAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = ref.watch(homeViewModelProvider);
    final greeting = viewModel.getGreeting();
    final emoji = viewModel.getGreetingEmoji();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: viewModel.onRefresh,
          color: AppColors.primary,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _buildTopBar(viewModel, greeting, emoji),
              ),
              SliverToBoxAdapter(
                child: _buildMoodCard(viewModel),
              ),
              SliverToBoxAdapter(
                child: _buildSummaryCard(viewModel),
              ),
              SliverToBoxAdapter(
                child: _buildDateStrip(viewModel),
              ),
              SliverToBoxAdapter(
                child: _buildHabitHeader(viewModel),
              ),
              SliverToBoxAdapter(
                child: _buildStatusChips(viewModel),
              ),
              SliverToBoxAdapter(
                child: _buildFilterChips(viewModel),
              ),
              _buildHabitList(viewModel),
              SliverToBoxAdapter(
                child: _buildSyncStatusBar(viewModel),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(HomeViewModel viewModel, String greeting, String emoji) {
    final today = DateTime.now();
    
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(viewModel.userAvatar, style: const TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$greeting $emoji',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  viewModel.userName.isNotEmpty ? viewModel.userName : 'Friend!',
                  style: AppTypography.h2.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                color: AppColors.textPrimary,
                onPressed: () {},
              ),
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${today.day}',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMoodCard(HomeViewModel viewModel) {
    if (viewModel.moodForToday != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.success.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(viewModel.moodForToday!.mood.emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Text(
                'Mood logged ✓',
                style: AppTypography.bodyMedium.copyWith(color: AppColors.success),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: () => _showMoodSelectionSheet(context, viewModel),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primaryLight, Colors.white],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'How are you feeling today?',
                  style: AppTypography.body.copyWith(color: AppColors.textPrimary),
                ),
              ),
              ...MoodType.values.map((mood) => _buildMoodButton(mood, viewModel)),
            ],
          ),
        ),
      ),
    );
  }

  void _showMoodSelectionSheet(BuildContext context, HomeViewModel viewModel) async {
    final result = await showModalBottomSheet<MoodType>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => MoodSelectionSheet(
        initialMood: viewModel.moodForToday?.mood,
      ),
    );

    if (result != null) {
      await viewModel.onMoodSelected(result);
    }
  }

  Widget _buildMoodButton(MoodType mood, HomeViewModel viewModel) {
    return GestureDetector(
      onTap: () => _showMoodSelectionSheet(context, viewModel),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(mood.emoji, style: const TextStyle(fontSize: 28)),
      ),
    );
  }

  Widget _buildSummaryCard(HomeViewModel viewModel) {
    final summary = viewModel.summaryStats;
    final percentage = summary.totalCount > 0 
        ? (summary.completedCount / summary.totalCount) 
        : 0.0;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Text(
            "Today's Progress",
            style: AppTypography.caption.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: CircularProgressIndicator(
                    value: percentage,
                    strokeWidth: 10,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${summary.completedCount}/${summary.totalCount}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Done',
                      style: AppTypography.caption.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildStatChip('🔥', '${summary.currentStreak}', 'streak'),
              _buildStatChip('⭐', '${summary.totalXp}', 'XP today'),
              _buildStatChip('🎯', '${summary.completionRate}%', 'rate'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(String emoji, String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 4),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateStrip(HomeViewModel viewModel) {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final days = List.generate(7, (i) => weekStart.add(Duration(days: i)));

    return Container(
      height: 80,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: days.length,
        itemBuilder: (context, index) {
          final day = days[index];
          final isToday = _isSameDay(day, now);
          final isSelected = _isSameDay(day, viewModel.selectedDate);
          final hasCompletion = _hasCompletionForDay(viewModel, day);

          return GestureDetector(
            onTap: () => viewModel.setSelectedDate(day),
            child: Container(
              width: 50,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _getDayLetter(day.weekday),
                    style: AppTypography.caption.copyWith(
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${day.day}',
                    style: AppTypography.bodyMedium.copyWith(
                      color: isSelected ? Colors.white : AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (hasCompletion)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.white : AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHabitHeader(HomeViewModel viewModel) {
    final remaining = viewModel.summaryStats.totalCount - 
        viewModel.summaryStats.completedCount;
    
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Text("Today's Habits", style: AppTypography.h3),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.error,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$remaining remaining',
              style: AppTypography.caption.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(HomeViewModel viewModel) {
    final categories = [null, ...HabitCategory.values];
    
    return Container(
      height: 50,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = viewModel.selectedCategory == category;
          
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(category?.name ?? 'All'),
              selected: isSelected,
              onSelected: (_) => viewModel.setSelectedCategory(category),
              backgroundColor: AppColors.surface,
              selectedColor: AppColors.primary,
              labelStyle: AppTypography.body.copyWith(
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusChips(HomeViewModel viewModel) {
    final statuses = {
      'All': HabitStatusFilter.all,
      'Pending': HabitStatusFilter.pending,
      'Completed': HabitStatusFilter.completed,
    };

    return Container(
      height: 50,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: statuses.entries.map((e) {
          final isSelected = viewModel.selectedStatus == e.value;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(e.key),
              selected: isSelected,
              onSelected: (_) => viewModel.setSelectedStatus(e.value),
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              labelStyle: AppTypography.body.copyWith(
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildHabitList(HomeViewModel viewModel) {
    if (viewModel.isLoading) {
      return const SliverToBoxAdapter(
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (viewModel.todayHabits.isEmpty) {
      return SliverToBoxAdapter(
        child: _buildEmptyState(),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final habit = viewModel.todayHabits[index];
          return _buildHabitCard(habit, viewModel);
        },
        childCount: viewModel.todayHabits.length,
      ),
    );
  }

  Widget _buildHabitCard(HabitWithCompletion habit, HomeViewModel viewModel) {
    final color = _parseColor(habit.colorHex);
    
    return Dismissible(
      key: Key(habit.habitId),
      direction: DismissDirection.horizontal,
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          await viewModel.onHabitChecked(habit.habitId, true);
        } else {
          await viewModel.onHabitChecked(habit.habitId, false);
        }
        // prevent the Dismissible from removing the item from the list
        return false;
      },
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.success,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 24),
        child: const Icon(Icons.check, color: Colors.white),
      ),
      secondaryBackground: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(Icons.close, color: Colors.white),
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: habit.isCompleted ? color.withOpacity(0.08) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              offset: const Offset(0, 2),
              blurRadius: 8,
            ),
          ],
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.all(12),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(habit.isCompleted ? 0.3 : 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(habit.iconEmoji, style: const TextStyle(fontSize: 24)),
            ),
          ),
          title: Text(
            habit.habitName,
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              decoration: habit.isCompleted ? TextDecoration.lineThrough : null,
              color: habit.isCompleted ? AppColors.textSecondary : AppColors.textPrimary,
            ),
          ),
          subtitle: habit.streak > 0
              ? Row(
                  children: [
                    const Text('🔥', style: TextStyle(fontSize: 12)),
                    const SizedBox(width: 4),
                    Text(
                      '${habit.streak} day streak',
                      style: AppTypography.caption,
                    ),
                  ],
                )
              : null,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '+${habit.xpValue} XP',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  viewModel.onHabitChecked(habit.habitId, !habit.isCompleted);
                  _xpAnimationController.forward(from: 0);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: habit.isCompleted ? color : Colors.transparent,
                    border: Border.all(color: color, width: 2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: habit.isCompleted
                      ? const Icon(Icons.check, color: Colors.white, size: 18)
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text('🌱', style: TextStyle(fontSize: 60)),
              ),
            ),
            const SizedBox(height: 24),
            Text('No habits yet!', style: AppTypography.h2),
            const SizedBox(height: 8),
            Text(
              'Start building your routine',
              style: AppTypography.body.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('+ Add Your First Habit'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncStatusBar(HomeViewModel viewModel) {
    String statusText;
    Color statusColor;
    IconData statusIcon;

    final status = viewModel.syncStatus;
    if (status.isSynced) {
      statusText = 'Synced · just now';
      statusColor = AppColors.success;
      statusIcon = Icons.circle;
    } else if (status.isSyncing) {
      statusText = 'Syncing...';
      statusColor = AppColors.warning;
      statusIcon = Icons.sync;
    } else if (status.isError) {
      statusText = 'Tap to retry';
      statusColor = AppColors.error;
      statusIcon = Icons.error_outline;
    } else if (status.isOffline) {
      statusText = 'Offline';
      statusColor = AppColors.textSecondary;
      statusIcon = Icons.cloud_off;
    } else {
      statusText = 'Synced';
      statusColor = AppColors.success;
      statusIcon = Icons.circle;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(statusIcon, size: 8, color: statusColor),
          const SizedBox(width: 8),
          Text(
            statusText,
            style: AppTypography.caption.copyWith(color: statusColor),
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _hasCompletionForDay(HomeViewModel viewModel, DateTime day) {
    return viewModel.todayHabits.any((h) => h.isCompleted);
  }

  String _getDayLetter(int weekday) {
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return days[weekday - 1];
  }

  Color _parseColor(String hex) {
    final hexColor = hex.replaceAll('#', '');
    return Color(int.parse('FF$hexColor', radix: 16));
  }
}
