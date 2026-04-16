import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/designsystem/theme/app_colors.dart';
import '../../../core/designsystem/theme/app_typography.dart';
import '../../../domain/model/mood_entry.dart';
import '../habits/habits_viewmodel.dart';

class MoodSelectionSheet extends ConsumerStatefulWidget {
  final MoodType? initialMood;

  const MoodSelectionSheet({super.key, this.initialMood});

  @override
  ConsumerState<MoodSelectionSheet> createState() => _MoodSelectionSheetState();
}

class _MoodSelectionSheetState extends ConsumerState<MoodSelectionSheet>
    with SingleTickerProviderStateMixin {
  MoodType? _selectedMood;
  final _noteController = TextEditingController();
  final List<String> _selectedTags = [];
  bool _isSaving = false;

  late AnimationController _celebrationController;
  late Animation<double> _celebrationScale;

  static const List<Map<String, dynamic>> _activityTags = [
    {'emoji': '💼', 'label': 'Work'},
    {'emoji': '🏃', 'label': 'Exercise'},
    {'emoji': '👨‍👩‍👧', 'label': 'Family'},
    {'emoji': '❤️', 'label': 'Love'},
    {'emoji': '😴', 'label': 'Sleep'},
    {'emoji': '🎮', 'label': 'Entertainment'},
    {'emoji': '🤝', 'label': 'Social'},
    {'emoji': '📖', 'label': 'Learning'},
    {'emoji': '🍕', 'label': 'Food'},
    {'emoji': '🌿', 'label': 'Nature'},
  ];

  @override
  void initState() {
    super.initState();
    _selectedMood = widget.initialMood;
    _celebrationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _celebrationScale = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(
        parent: _celebrationController,
        curve: Curves.elasticOut,
      ),
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    _celebrationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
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
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('How are you feeling?', style: AppTypography.h2),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          _buildMoodSelector(),
          _buildNoteInput(),
          _buildActivityTags(),
          _buildSaveButton(),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
        ],
      ),
    );
  }

  Widget _buildMoodSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: MoodType.values.map((mood) {
          final isSelected = _selectedMood == mood;
          final color = _parseColor(mood.color);
          
          return GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              setState(() => _selectedMood = mood);
            },
            child: AnimatedBuilder(
              animation: _celebrationController,
              builder: (context, child) {
                final scale = isSelected && mood == MoodType.amazing
                    ? _celebrationScale.value
                    : (isSelected ? 1.3 : 1.0);
                return Transform.scale(
                  scale: scale,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: isSelected ? color.withOpacity(0.2) : Colors.transparent,
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(color: color, width: 3)
                              : null,
                        ),
                        child: Center(
                          child: Text(
                            mood.emoji,
                            style: TextStyle(fontSize: isSelected ? 48 : 40),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 200),
                        opacity: isSelected ? 1 : 0,
                        child: Text(
                          mood.label,
                          style: AppTypography.caption.copyWith(
                            color: color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildNoteInput() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Add a note (optional)',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _noteController,
            maxLines: 3,
            maxLength: 200,
            decoration: InputDecoration(
              hintText: "What's on your mind today?",
              hintStyle: AppTypography.body.copyWith(
                color: AppColors.textHint,
              ),
              filled: true,
              fillColor: AppColors.surfaceVariant,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              counterText: '${_noteController.text.length}/200',
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityTags() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What did you do today?',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _activityTags.length,
              itemBuilder: (context, index) {
                final tag = _activityTags[index];
                final isSelected = _selectedTags.contains(tag['label']);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(
                      '${tag['emoji']} ${tag['label']}',
                      style: AppTypography.caption,
                    ),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedTags.add(tag['label']);
                        } else {
                          _selectedTags.remove(tag['label']);
                        }
                      });
                    },
                    backgroundColor: AppColors.surfaceVariant,
                    selectedColor: AppColors.primaryLight,
                    checkmarkColor: AppColors.primary,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _selectedMood == null || _isSaving ? null : _saveMood,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'Save Mood',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }

  Color _parseColor(String hex) {
    final hexColor = hex.replaceAll('#', '');
    return Color(int.parse('FF$hexColor', radix: 16));
  }

  Future<void> _saveMood() async {
    if (_selectedMood == null) return;

    setState(() => _isSaving = true);

    try {
      final moodRepo = ref.read(moodRepositoryProvider);
      final result = await moodRepo.saveMood(
        _selectedMood!,
        note: _noteController.text,
        activityTags: _selectedTags,
      );

      if (result.isSuccess && mounted) {
        if (_selectedMood == MoodType.amazing) {
          _celebrationController.forward().then((_) {
            _showCelebration();
          });
        }
        Navigator.pop(context, _selectedMood);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showCelebration() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Text('🎉 ', style: TextStyle(fontSize: 20)),
            Text(
              'Awesome! You\'re feeling amazing!',
              style: AppTypography.body.copyWith(color: Colors.white),
            ),
          ],
        ),
        backgroundColor: _parseColor(MoodType.amazing.color),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}

final moodRepositoryProvider = Provider<MoodRepository>((ref) {
  return MoodRepository(ref.read(appDatabaseProvider));
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase.instance;
});

class AppDatabase {
  static final AppDatabase instance = AppDatabase._internal();
  AppDatabase._internal();
  
  Future<int> insertMoodEntry(MoodEntry entry) async => 0;
  Future<MoodEntry?> getMoodForDate(String date) async => null;
  Future<List<MoodEntry>> getMoodsForDateRange(String from, String to) async => [];
}

class MoodRepository {
  final AppDatabase _db;

  MoodRepository(this._db);

  Future<Result<MoodEntry>> saveMood(MoodType mood, {String note = '', List<String> activityTags = const []}) async {
    try {
      final entry = MoodEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        date: _getTodayString(),
        mood: mood,
        note: note,
        activityTags: activityTags,
        createdAt: DateTime.now(),
      );
      await _db.insertMoodEntry(entry);
      return Result.success(entry);
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  String _getTodayString() {
    final now = DateTime.now();
    const months = ['January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'];
    return '${now.day} ${months[now.month - 1]} ${now.year}';
  }

  Future<Result<MoodEntry?>> getMoodForToday() async {
    try {
      final mood = await _db.getMoodForDate(_getTodayString());
      return Result.success(mood);
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  Future<Result<List<MoodEntry>>> getMoodHistory(int days) async {
    try {
      final now = DateTime.now();
      final from = now.subtract(Duration(days: days));
      final fromStr = _formatDate(from);
      final to = _getTodayString();
      final moods = await _db.getMoodsForDateRange(fromStr, to);
      return Result.success(moods);
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  String _formatDate(DateTime date) {
    const months = ['January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

class Result<T> {
  final T? data;
  final String? error;
  final bool isSuccess;

  Result._({this.data, this.error, required this.isSuccess});

  factory Result.success(T data) => Result._(data: data, isSuccess: true);
  factory Result.failure(String error) => Result._(error: error, isSuccess: false);
}
