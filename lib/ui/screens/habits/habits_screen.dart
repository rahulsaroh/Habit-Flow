import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/designsystem/theme/app_colors.dart';
import '../../../core/designsystem/theme/app_typography.dart';
import '../../../core/designsystem/theme/app_shapes.dart';
import '../../../domain/model/habit.dart';
import '../../../data/worker/sync_worker.dart';
import 'habits_viewmodel.dart';
import 'add_habit_sheet.dart';

class HabitsTabScreen extends ConsumerStatefulWidget {
  const HabitsTabScreen({super.key});

  @override
  ConsumerState<HabitsTabScreen> createState() => _HabitsTabScreenState();
}

class _HabitsTabScreenState extends ConsumerState<HabitsTabScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  bool _isFabExpanded = true;
  double _lastScrollPosition = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _tabController.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (!_tabController.indexIsChanging) {
      final viewModel = ref.read(habitsViewModelProvider.notifier);
      final tabs = HabitFrequency.values;
      if (_tabController.index < tabs.length) {
        viewModel.setSelectedTab(tabs[_tabController.index]);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = ref.watch(habitsViewModelProvider);
    final tabs = HabitFrequency.values;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            floating: true,
            pinned: true,
            backgroundColor: AppColors.surface,
            elevation: 0,
            expandedHeight: viewModel.showSearch ? 120 : 56,
            title: viewModel.showSearch
                ? null
                : Text('My Habits', style: AppTypography.h2),
            actions: viewModel.showSearch
                ? null
                : [
                    IconButton(
                      icon: const Icon(Icons.search, color: AppColors.textSecondary),
                      onPressed: () {
                        viewModel.toggleSearch();
                        if (viewModel.showSearch) {
                          Future.delayed(const Duration(milliseconds: 100), () {
                            _searchFocusNode.requestFocus();
                          });
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.sort, color: AppColors.textSecondary),
                      onPressed: () => _showSortOptions(context),
                    ),
                  ],
            flexibleSpace: viewModel.showSearch
                ? FlexibleSpaceBar(
                    background: Container(
                      color: AppColors.surface,
                      padding: const EdgeInsets.fromLTRB(16, 56, 16, 8),
                      child: TextField(
                        controller: _searchController,
                        focusNode: _searchFocusNode,
                        decoration: InputDecoration(
                          hintText: 'Search habits...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _searchController.clear();
                              viewModel.setSearchQuery('');
                              viewModel.toggleSearch();
                            },
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceVariant,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onChanged: viewModel.setSearchQuery,
                      ),
                    ),
                  )
                : null,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: Container(
                color: AppColors.surface,
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textSecondary,
                  indicatorColor: AppColors.primary,
                  indicatorWeight: 3,
                  labelStyle: AppTypography.bodyMedium,
                  tabs: tabs.map((t) => Tab(text: _getTabName(t))).toList(),
                ),
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: tabs.map((tab) => _buildHabitList(viewModel, tab)).toList(),
        ),
      ),
      floatingActionButton: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        child: FloatingActionButton.extended(
          onPressed: () => _showAddHabitSheet(context),
          backgroundColor: AppColors.primary,
          icon: const Icon(Icons.add, color: Colors.white),
          label: Text(
            'Add Habit',
            style: AppTypography.body.copyWith(color: Colors.white),
          ),
        ),
      ),
    );
  }

  String _getTabName(HabitFrequency freq) {
    switch (freq) {
      case HabitFrequency.daily:
        return 'Daily';
      case HabitFrequency.weekly:
        return 'Weekly';
      case HabitFrequency.monthly:
        return 'Monthly';
      case HabitFrequency.quarterly:
        return 'Quarterly';
      case HabitFrequency.yearly:
        return 'Yearly';
    }
  }

  Widget _buildHabitList(HabitsViewModel viewModel, HabitFrequency tab) {
    if (viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final habits = viewModel.habitsByFrequency[tab] ?? [];
    
    if (habits.isEmpty) {
      return _buildEmptyState(tab);
    }

    final groupedByCategory = <HabitCategory, List<Habit>>{};
    for (final habit in habits) {
      groupedByCategory.putIfAbsent(habit.category, () => []).add(habit);
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80),
      itemCount: groupedByCategory.length,
      itemBuilder: (context, index) {
        final category = groupedByCategory.keys.elementAt(index);
        final categoryHabits = groupedByCategory[category]!;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                '${_getCategoryEmoji(category)} ${_getCategoryName(category)}',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ...categoryHabits.map((habit) => _buildHabitCard(habit, viewModel)),
          ],
        );
      },
    );
  }

  Widget _buildEmptyState(HabitFrequency tab) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.checklist,
            size: 64,
            color: AppColors.primary.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'No ${_getTabName(tab).toLowerCase()} habits yet',
            style: AppTypography.h3,
          ),
          const SizedBox(height: 8),
          Text(
            'Tap + to add your first habit',
            style: AppTypography.body.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildHabitCard(Habit habit, HabitsViewModel viewModel) {
    final color = _parseColor(habit.colorHex);
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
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
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(habit.iconEmoji, style: const TextStyle(fontSize: 24)),
          ),
        ),
        title: Text(
          habit.name,
          style: AppTypography.bodyMedium.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _getFrequencyText(habit),
              style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
            ),
            if (habit.streak > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    const Text('🔥', style: TextStyle(fontSize: 12)),
                    const SizedBox(width: 4),
                    Text(
                      '${habit.streak} days',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(
              value: habit.isActive,
              onChanged: (value) {
                if (value) {
                  viewModel.activateHabit(habit.id);
                } else {
                  viewModel.archiveHabit(habit.id);
                }
              },
              activeColor: AppColors.primary,
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
              onSelected: (value) {
                if (value == 'edit') {
                  _showEditHabitSheet(context, habit);
                } else if (value == 'delete') {
                  _showDeleteConfirmation(context, habit);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 20),
                      SizedBox(width: 8),
                      Text('Edit'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, size: 20, color: AppColors.error),
                      SizedBox(width: 8),
                      Text('Delete', style: TextStyle(color: AppColors.error)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _getFrequencyText(Habit habit) {
    if (habit.isOneTimeTask) {
      return 'One-time task';
    }
    
    switch (habit.frequency) {
      case HabitFrequency.daily:
        return 'Daily';
      case HabitFrequency.weekly:
        final days = habit.targetDaysOfWeek;
        if (days.isEmpty) return 'Weekly';
        final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        final selected = days.map((d) => dayNames[d % 7]).join(', ');
        return 'Weekly · $selected';
      case HabitFrequency.monthly:
        return 'Monthly · ${_getOrdinal(habit.targetDayOfMonth)}';
      case HabitFrequency.quarterly:
        return 'Quarterly';
      case HabitFrequency.yearly:
        return 'Yearly';
    }
  }

  String _getOrdinal(int day) {
    if (day >= 11 && day <= 13) return '${day}th';
    switch (day % 10) {
      case 1:
        return '${day}st';
      case 2:
        return '${day}nd';
      case 3:
        return '${day}rd';
      default:
        return '${day}th';
    }
  }

  String _getCategoryEmoji(HabitCategory category) {
    switch (category) {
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

  String _getCategoryName(HabitCategory category) {
    return category.name[0].toUpperCase() + category.name.substring(1);
  }

  Color _parseColor(String hex) {
    final hexColor = hex.replaceAll('#', '');
    return Color(int.parse('FF$hexColor', radix: 16));
  }

  void _showSortOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.sort_by_alpha),
            title: const Text('Name'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.calendar_today),
            title: const Text('Created Date'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.star),
            title: const Text('XP Value'),
            onTap: () => Navigator.pop(context),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _showAddHabitSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddHabitSheet(),
    );
  }

  void _showEditHabitSheet(BuildContext context, Habit habit) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddHabitSheet(editHabit: habit),
    );
  }

  void _showDeleteConfirmation(BuildContext context, Habit habit) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 16),
          const Icon(Icons.warning_amber, size: 48, color: AppColors.error),
          const SizedBox(height: 16),
          Text('Delete "${habit.name}"?', style: AppTypography.h3),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'This will remove the habit but preserve your Google Sheet history',
              style: AppTypography.body.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      ref.read(habitsViewModelProvider.notifier).deleteHabit(habit.id);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                    ),
                    child: const Text('Delete'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
