import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/designsystem/theme/app_colors.dart';
import '../../../core/designsystem/theme/app_typography.dart';
import '../../../core/designsystem/theme/app_shapes.dart';
import '../../../domain/model/habit.dart';
import 'habits_viewmodel.dart';

class AddHabitSheet extends ConsumerStatefulWidget {
  final Habit? editHabit;

  const AddHabitSheet({super.key, this.editHabit});

  @override
  ConsumerState<AddHabitSheet> createState() => _AddHabitSheetState();
}

class _AddHabitSheetState extends ConsumerState<AddHabitSheet> {
  int _currentStep = 0;
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _motivationController = TextEditingController();

  String _name = '';
  String _description = '';
  HabitCategory _category = HabitCategory.health;
  String _iconEmoji = '💚';
  String _colorHex = '#4CAF82';
  int _xpValue = 1;
  HabitFrequency _frequency = HabitFrequency.daily;
  List<int> _targetDaysOfWeek = [1, 3, 5];
  int _targetDayOfMonth = 1;
  bool _reminderEnabled = false;
  String _reminderTime = '08:00';
  bool _isOneTimeTask = false;
  DateTime? _oneTimeTaskDate;

  final List<Map<String, dynamic>> _templates = [
    {'name': 'Wake Early', 'emoji': '🌅', 'category': HabitCategory.health},
    {'name': 'Drink Water', 'emoji': '💧', 'category': HabitCategory.water},
    {'name': 'Exercise', 'emoji': '🏃', 'category': HabitCategory.fitness},
    {'name': 'Read', 'emoji': '📖', 'category': HabitCategory.learning},
    {'name': 'Meditate', 'emoji': '🧘', 'category': HabitCategory.mind},
    {'name': 'Sleep Early', 'emoji': '😴', 'category': HabitCategory.sleep},
    {'name': 'Healthy Meal', 'emoji': '🥗', 'category': HabitCategory.food},
    {'name': 'Take Vitamins', 'emoji': '💊', 'category': HabitCategory.health},
  ];

  final List<String> _emojiOptions = [
    '💧', '🏃', '📖', '🧘', '💊', '🥗', '🌅', '😴', '💪', '🎯',
    '✍️', '🧠', '💤', '🚿', '🛁', '❄️', '🍎', '🏋️', '🚴', '🎵',
  ];

  final List<String> _colorOptions = [
    '#4CAF82', '#FF7043', '#7C6FCD', '#42A5F5', '#5C6BC0',
    '#FF8A00', '#EC407A', '#26C6DA',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.editHabit != null) {
      final habit = widget.editHabit!;
      _name = habit.name;
      _description = habit.description;
      _nameController.text = habit.name;
      _descriptionController.text = habit.description;
      _category = habit.category;
      _iconEmoji = habit.iconEmoji;
      _colorHex = habit.colorHex;
      _xpValue = habit.xpValue;
      _frequency = habit.frequency;
      _targetDaysOfWeek = habit.targetDaysOfWeek;
      _targetDayOfMonth = habit.targetDayOfMonth;
      _reminderEnabled = habit.reminderEnabled;
      _reminderTime = habit.reminderTime;
      _isOneTimeTask = habit.isOneTimeTask;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _motivationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.editHabit != null;
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      height: screenHeight * 0.9,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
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
          _buildHeader(isEditing),
          _buildProgressIndicator(),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _buildStepContent(),
            ),
          ),
          _buildNavigationButtons(isEditing),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isEditing) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            isEditing ? 'Edit Habit' : 'Create New Habit',
            style: AppTypography.h2,
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(5, (index) {
          final isCompleted = index < _currentStep;
          final isCurrent = index == _currentStep;
          return Row(
            children: [
              Container(
                width: isCurrent ? 12 : 8,
                height: isCurrent ? 12 : 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCompleted || isCurrent
                      ? AppColors.primary
                      : AppColors.border,
                ),
                child: isCompleted
                    ? const Icon(Icons.check, size: 8, color: Colors.white)
                    : null,
              ),
              if (index < 4)
                Container(
                  width: 24,
                  height: 2,
                  color: index < _currentStep
                      ? AppColors.primary
                      : AppColors.border,
                ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildBasicInfoStep();
      case 1:
        return _buildCategoryIconStep();
      case 2:
        return _buildFrequencyStep();
      case 3:
        return _buildMotivationStep();
      case 4:
        return _buildReminderStep();
      default:
        return const SizedBox();
    }
  }

  Widget _buildBasicInfoStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What habit do you want to build?',
            style: AppTypography.h3,
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _nameController,
            style: AppTypography.body,
            decoration: InputDecoration(
              hintText: 'Enter habit name',
              filled: true,
              fillColor: AppColors.surfaceVariant,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              counterText: '${_name.length}/50',
            ),
            maxLength: 50,
            onChanged: (value) => setState(() => _name = value),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _descriptionController,
            decoration: InputDecoration(
              hintText: 'Description (optional)',
              filled: true,
              fillColor: AppColors.surfaceVariant,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            maxLines: 2,
            onChanged: (value) => setState(() => _description = value),
          ),
          const SizedBox(height: 24),
          Text(
            'Quick add',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _templates.length,
              itemBuilder: (context, index) {
                final template = _templates[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    label: Text(
                      '${template['emoji']} ${template['name']}',
                      style: AppTypography.caption,
                    ),
                    onPressed: () {
                      setState(() {
                        _name = template['name'] as String;
                        _nameController.text = _name;
                        _iconEmoji = template['emoji'] as String;
                        _category = template['category'] as HabitCategory;
                      });
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryIconStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Choose a category', style: AppTypography.h3),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            crossAxisCount: 4,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1,
            physics: const NeverScrollableScrollPhysics(),
            children: HabitCategory.values.map((cat) {
              final isSelected = _category == cat;
              final color = _parseColor(cat.color);
              return GestureDetector(
                onTap: () => setState(() {
                  _category = cat;
                  _iconEmoji = cat.defaultEmoji;
                  _colorHex = cat.color;
                }),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected ? color : color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: isSelected ? null : Border.all(color: color),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(cat.defaultEmoji, style: const TextStyle(fontSize: 24)),
                      const SizedBox(height: 4),
                      Text(
                        cat.name[0].toUpperCase() + cat.name.substring(1),
                        style: AppTypography.caption.copyWith(
                          color: isSelected ? Colors.white : color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (isSelected)
                        const Icon(Icons.check, size: 12, color: Colors.white),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          Text('Choose an emoji icon', style: AppTypography.h3),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: _emojiOptions.length,
            itemBuilder: (context, index) {
              final emoji = _emojiOptions[index];
              final isSelected = _iconEmoji == emoji;
              return GestureDetector(
                onTap: () => setState(() => _iconEmoji = emoji),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryLight
                        : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                    border: isSelected
                        ? Border.all(color: AppColors.primary, width: 2)
                        : null,
                  ),
                  child: Center(
                    child: Text(emoji, style: const TextStyle(fontSize: 24)),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFrequencyStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('How often?', style: AppTypography.h3),
          const SizedBox(height: 16),
          if (!_isOneTimeTask) ...[
            ...HabitFrequency.values.map((freq) {
              final isSelected = _frequency == freq;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _frequency = freq),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _getFrequencyName(freq),
                      style: AppTypography.bodyMedium.copyWith(
                        color: isSelected ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              );
            }),
            if (_frequency == HabitFrequency.weekly) ...[
              const SizedBox(height: 16),
              Text(
                'Which days?',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(7, (index) {
                  final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                  final isSelected = _targetDaysOfWeek.contains(index);
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          _targetDaysOfWeek.remove(index);
                        } else {
                          _targetDaysOfWeek.add(index);
                        }
                        if (_targetDaysOfWeek.isEmpty) {
                          _targetDaysOfWeek = [index];
                        }
                      });
                    },
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.surfaceVariant,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          days[index],
                          style: AppTypography.caption.copyWith(
                            color: isSelected
                                ? Colors.white
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
            if (_frequency == HabitFrequency.monthly) ...[
              const SizedBox(height: 16),
              Text('Which day of the month?', style: AppTypography.bodyMedium),
              const SizedBox(height: 8),
              SizedBox(
                height: 100,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: 31,
                  itemBuilder: (context, index) {
                    final day = index + 1;
                    final isSelected = _targetDayOfMonth == day;
                    return GestureDetector(
                      onTap: () => setState(() => _targetDayOfMonth = day),
                      child: Container(
                        width: 40,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            '$day',
                            style: AppTypography.bodyMedium.copyWith(
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text('This is a one-time task'),
            subtitle: const Text('Not recurring'),
            value: _isOneTimeTask,
            onChanged: (value) => setState(() => _isOneTimeTask = value),
            activeColor: AppColors.primary,
            contentPadding: EdgeInsets.zero,
          ),
          if (_isOneTimeTask) ...[
            const SizedBox(height: 16),
            Text('Select date', style: AppTypography.bodyMedium),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _oneTimeTaskDate ?? DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (date != null) {
                  setState(() => _oneTimeTaskDate = date);
                }
              },
              child: Text(
                _oneTimeTaskDate != null
                    ? '${_oneTimeTaskDate!.day}/${_oneTimeTaskDate!.month}/${_oneTimeTaskDate!.year}'
                    : 'Pick a date',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMotivationStep() {
    final previewColor = _parseColor(_colorHex);
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Personalize your habit', style: AppTypography.h3),
          const SizedBox(height: 24),
          Text(
            'Color',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _colorOptions.map((colorHex) {
              final isSelected = _colorHex == colorHex;
              final color = _parseColor(colorHex);
              return GestureDetector(
                onTap: () => setState(() => _colorHex = colorHex),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(color: AppColors.textPrimary, width: 3)
                        : null,
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, color: Colors.white, size: 20)
                      : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          Text('Preview', style: AppTypography.bodyMedium),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: previewColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(_iconEmoji, style: const TextStyle(fontSize: 24)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _name.isEmpty ? 'Habit Name' : _name,
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        _category.name,
                        style: AppTypography.caption.copyWith(
                          color: previewColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '+$_xpValue XP',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('XP Value', style: AppTypography.h3),
          const SizedBox(height: 12),
          Row(
            children: List.generate(5, (index) {
              final xp = index + 1;
              final isSelected = _xpValue == xp;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _xpValue = xp),
                  child: Container(
                    margin: EdgeInsets.only(right: index < 4 ? 8 : 0),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        '$xp',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isSelected
                              ? Colors.white
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Higher XP = more challenging habit',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Why do you want to build this habit?',
            style: AppTypography.bodyMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _motivationController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'e.g. To feel more energetic every day',
              filled: true,
              fillColor: AppColors.surfaceVariant,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReminderStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Set a reminder (optional)', style: AppTypography.h3),
          const SizedBox(height: 24),
          SwitchListTile(
            title: const Text('Remind me'),
            value: _reminderEnabled,
            onChanged: (value) => setState(() => _reminderEnabled = value),
            activeColor: AppColors.primary,
            contentPadding: EdgeInsets.zero,
          ),
          if (_reminderEnabled) ...[
            const SizedBox(height: 16),
            Text('Time', style: AppTypography.bodyMedium),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () async {
                final time = await showTimePicker(
                  context: context,
                  initialTime: _parseTimeOfDay(_reminderTime),
                );
                if (time != null) {
                  setState(() {
                    _reminderTime =
                        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                  });
                }
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_reminderTime, style: AppTypography.h3),
                    const Icon(Icons.access_time),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Repeat: Every ${_getFrequencyName(_frequency).toLowerCase()}',
              style: AppTypography.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNavigationButtons(bool isEditing) {
    final viewModel = ref.watch(habitsViewModelProvider);
    final isLastStep = _currentStep == 4;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            if (_currentStep > 0)
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _currentStep--),
                  child: const Text('Back'),
                ),
              ),
            if (_currentStep > 0) const SizedBox(width: 16),
            Expanded(
              flex: _currentStep == 0 ? 2 : 1,
              child: ElevatedButton(
                onPressed: viewModel.isSaving
                    ? null
                    : isLastStep
                        ? () => _saveHabit(isEditing)
                        : () => setState(() => _currentStep++),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: viewModel.isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        isLastStep
                            ? (isEditing ? 'Save Changes' : 'Create Habit')
                            : 'Next',
                        style: const TextStyle(color: Colors.white),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getFrequencyName(HabitFrequency freq) {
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

  Color _parseColor(String hex) {
    final hexColor = hex.replaceAll('#', '');
    return Color(int.parse('FF$hexColor', radix: 16));
  }

  Future<void> _saveHabit(bool isEditing) async {
    if (_name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a habit name')),
      );
      return;
    }

    final viewModel = ref.read(habitsViewModelProvider.notifier);
    final params = AddHabitParams(
      name: _name,
      description: _description,
      frequency: _frequency,
      category: _category,
      iconEmoji: _iconEmoji,
      colorHex: _colorHex,
      xpValue: _xpValue,
      targetDaysOfWeek: _targetDaysOfWeek,
      targetDayOfMonth: _targetDayOfMonth,
      reminderEnabled: _reminderEnabled,
      reminderTime: _reminderTime,
      isOneTimeTask: _isOneTimeTask,
      oneTimeTaskDate: _oneTimeTaskDate,
    );

    bool success;
    if (isEditing && widget.editHabit != null) {
      success = await viewModel.editHabit(widget.editHabit!.id, params);
    } else {
      success = await viewModel.addHabit(params);
    }

    if (success && mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditing ? 'Habit updated!' : 'Habit created! Syncing to Sheet...',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  TimeOfDay _parseTimeOfDay(String timeStr) {
    try {
      final parts = timeStr.split(':');
      return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    } catch (e) {
      return const TimeOfDay(hour: 8, minute: 0);
    }
  }
}
