import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../../../core/designsystem/theme/app_colors.dart';
import '../../../core/designsystem/theme/app_typography.dart';
import '../../../core/gamification/xp_engine.dart';
import '../../../core/services/csv_export_service.dart';
import '../../../data/repository/preferences_repository.dart';
import '../../../main.dart';
import '../../../data/local/database/app_database.dart';

final profileViewModelProvider = ChangeNotifierProvider((ref) {
  return ProfileViewModel(ref);
});

class ProfileViewModel extends ChangeNotifier {
  final Ref _ref;
  
  String _userName = 'User';
  String _email = '';
  int _avatarIndex = 0;
  int _totalXp = 0;
  int _currentLevel = 1;
  int _currentStreak = 0;
  int _totalHabits = 0;
  int _daysTracked = 0;
  int _perfectDays = 0;
  int _longestStreak = 0;
  bool _isDarkMode = false;
  String _themeStyle = 'modern';
  bool _isLoading = true;

  String get userName => _userName;
  String get email => _email;
  int get avatarIndex => _avatarIndex;
  int get totalXp => _totalXp;
  int get currentLevel => _currentLevel;
  int get currentStreak => _currentStreak;
  int get totalHabits => _totalHabits;
  int get daysTracked => _daysTracked;
  int get perfectDays => _perfectDays;
  int get longestStreak => _longestStreak;
  bool get isDarkMode => _isDarkMode;
  String get themeStyle => _themeStyle;
  bool get isLoading => _isLoading;

  String get userAvatar => _avatars[_avatarIndex % _avatars.length];
  String get levelName => LevelSystem.getLevelForXp(_totalXp).name;

  static const List<String> _avatars = ['🐻', '🦊', '🐼', '🐨', '🦁', '🐯', '🐸', '🐧', '🦄', '🐺', '🦝', '🐰', '🐱', '🐶', '🐭', '🐮'];

  ProfileViewModel(this._ref) {
    loadProfile();
  }

  Future<void> loadProfile() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = _ref.read(preferencesRepositoryProvider);
      final db = _ref.read(appDatabaseProvider);
      
      _userName = await prefs.getUserName();
      _email = await prefs.getGoogleAccountEmail();
      _avatarIndex = await prefs.getUserAvatarIndex();
      _totalXp = await prefs.getTotalXp() ?? 0;
      _currentLevel = LevelSystem.getCurrentLevel(_totalXp);
      _currentStreak = await prefs.getCurrentStreak();
      _longestStreak = await prefs.getLongestStreak();
      _perfectDays = await prefs.getPerfectDays();
      _isDarkMode = await prefs.getIsDarkMode();
      _themeStyle = await prefs.getIsNeobrutalismTheme() ? 'neobrutalism' : 'modern';
      
      final habits = await db.getActiveHabits();
      _totalHabits = habits.length;
      
      _daysTracked = DateTime.now().difference(DateTime(2026, 1, 1)).inDays;
    } catch (e) {
      debugPrint('Error loading profile: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setAvatar(int index) async {
    _avatarIndex = index;
    final prefs = _ref.read(preferencesRepositoryProvider);
    await prefs.setUserAvatarIndex(index);
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _isDarkMode = value;
    final prefs = _ref.read(preferencesRepositoryProvider);
    await prefs.setIsDarkMode(value);
    notifyListeners();
  }

  Future<void> setThemeStyle(String style) async {
    _themeStyle = style;
    final prefs = _ref.read(preferencesRepositoryProvider);
    await prefs.setIsNeobrutalismTheme(style == 'neobrutalism');
    notifyListeners();
  }
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase.instance;
});

final preferencesRepositoryProvider = Provider<PreferencesRepository>((ref) {
  return PreferencesRepository();
});

class ProfileTabScreen extends ConsumerWidget {
  const ProfileTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.watch(profileViewModelProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: viewModel.isLoading
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _buildLevelCard(viewModel)),
                SliverToBoxAdapter(child: _buildAchievementPreview(context)),
                SliverToBoxAdapter(child: _buildQuickStats(viewModel)),
                SliverToBoxAdapter(child: _buildSettingsSection(context)),
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
    );
  }

  Widget _buildStatChips(ProfileViewModel viewModel) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildChip('🏅', 'L${viewModel.currentLevel}', viewModel.levelName),
          _buildChip('🔥', '${viewModel.currentStreak}', 'Day Streak'),
          _buildChip('⭐', '${viewModel.totalXp}', 'Total XP'),
        ],
      ),
    );
  }

  Widget _buildChip(String emoji, String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: AppTypography.bodyMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                style: AppTypography.caption.copyWith(
                  color: Colors.white70,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLevelCard(ProfileViewModel viewModel) {
    final levelConfig = LevelSystem.getLevelForXp(viewModel.totalXp);
    final xpToNext = LevelSystem.getXpToNextLevel(viewModel.totalXp);
    
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Color(levelConfig.badgeColor), width: 2),
            ),
            child: Center(
              child: Text(
                '${viewModel.currentLevel}',
                style: AppTypography.h3.copyWith(color: Colors.white),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  levelConfig.name,
                  style: AppTypography.bodyMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: viewModel.totalXp / (levelConfig.maxXp + 100),
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$xpToNext XP to next level',
                  style: AppTypography.caption.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementPreview(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Achievements', style: AppTypography.h3),
              TextButton(
                onPressed: () => context.push(AppRoutes.achievementList),
                child: Text(
                  'See All →',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 80,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 3,
              itemBuilder: (context, index) {
                return Container(
                  width: 80,
                  height: 80,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Center(
                    child: Text('🏆', style: TextStyle(fontSize: 32)),
                  ),
                );
              },
            ),
          ),
          Text(
            'Complete habits to unlock achievements!',
            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats(ProfileViewModel viewModel) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Quick Stats', style: AppTypography.h3),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              _buildStatCard('${viewModel.totalHabits}', 'Total Habits', Icons.checklist),
              _buildStatCard('${viewModel.daysTracked}', 'Days Tracked', Icons.calendar_today),
              _buildStatCard('${viewModel.perfectDays}', 'Perfect Days', Icons.star),
              _buildStatCard('${viewModel.longestStreak}', 'Longest Streak', Icons.local_fire_department),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String value, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 4,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.primary),
              const SizedBox(width: 4),
              Text(value, style: AppTypography.h2.copyWith(color: AppColors.primary)),
            ],
          ),
          Text(label, style: AppTypography.caption),
        ],
      ),
    );
  }

  Widget _buildSettingsSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Settings', style: AppTypography.h3),
          const SizedBox(height: 12),
          _buildSettingsGroup([
            _SettingsItem(Icons.notifications, 'Notifications', onTap: () {}),
            _SettingsItem(Icons.schedule, 'Daily Reminder', trailing: '08:00 AM'),
            _SettingsItem(Icons.palette, 'App Theme', trailing: 'Light'),
            _SettingsItem(Icons.brush, 'Theme Style', trailing: 'Modern'),
          ]),
          const SizedBox(height: 16),
          _buildSettingsGroup([
            _SettingsItem(Icons.person, 'Google Account', trailing: 'Connected'),
            _SettingsItem(Icons.table_chart, 'Google Sheet', trailing: 'Daily'),
            _SettingsItem(Icons.sync, 'Sync Frequency', trailing: '15 min'),
            _SettingsItem(Icons.refresh, 'Sync Now', onTap: () {}),
            _SettingsItem(Icons.file_upload, 'Export to CSV', onTap: () => _exportToCsv(context)),
            _SettingsItem(Icons.file_download, 'Import from CSV', onTap: () => _importFromCsv(context)),
          ]),
          const SizedBox(height: 16),
          _buildSubscriptionCard(context),
          const SizedBox(height: 16),
          _buildSettingsGroup([
            _SettingsItem(Icons.edit, 'Edit Profile', onTap: () {}),
            _SettingsItem(Icons.lock, 'Change Password', onTap: () {}),
            _SettingsItem(Icons.shield, 'Privacy Settings', onTap: () {}),
            _SettingsItem(Icons.delete, 'Delete Account', textColor: AppColors.error, onTap: () {}),
          ]),
          const SizedBox(height: 16),
          _buildSettingsGroup([
            _SettingsItem(Icons.help, 'Help Center', onTap: () {}),
            _SettingsItem(Icons.message, 'Send Feedback', onTap: () {}),
            _SettingsItem(Icons.star, 'Rate the App', onTap: () {}),
            _SettingsItem(Icons.info, 'About HabitFlow', onTap: () => _showAboutDialog(context)),
          ]),
        ],
      ),
    );
  }

  Widget _buildSettingsGroup(List<_SettingsItem> items) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          return Column(
            children: [
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: (item.textColor ?? AppColors.primary).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    item.icon,
                    color: item.textColor ?? AppColors.primary,
                    size: 20,
                  ),
                ),
                title: Text(
                  item.title,
                  style: AppTypography.bodyMedium.copyWith(
                    color: item.textColor,
                  ),
                ),
                trailing: item.onTap != null
                    ? const Icon(Icons.chevron_right, color: AppColors.textSecondary)
                    : item.trailing != null
                        ? Text(
                            item.trailing!,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          )
                        : null,
                onTap: item.onTap,
              ),
              if (index < items.length - 1)
                const Divider(height: 1, indent: 72),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSubscriptionCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Text('🌟', style: TextStyle(fontSize: 32)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HabitFlow Pro',
                  style: AppTypography.bodyMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Unlock unlimited habits & more',
                  style: AppTypography.caption.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => context.push(AppRoutes.subscription),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
            ),
            child: const Text('View Plans'),
          ),
        ],
      ),
    );
  }

  void _showAvatarPicker(BuildContext context, ProfileViewModel viewModel) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => _AvatarPickerSheet(
        currentIndex: viewModel.avatarIndex,
        onSelect: (index) {
          viewModel.setAvatar(index);
          Navigator.pop(context);
        },
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Center(child: Text('🌱', style: TextStyle(fontSize: 32))),
            ),
            const SizedBox(height: 8),
            const Text('HabitFlow'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Version 1.0.0', style: AppTypography.body),
            const SizedBox(height: 8),
            const Text('Made with ❤️'),
            const SizedBox(height: 16),
            Text('Privacy Policy | Terms of Service', style: AppTypography.caption),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportToCsv(BuildContext context) async {
    try {
      final csvService = CsvExportService();
      final content = await csvService.exportAllDataToCsv();
      
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${directory.path}/habitflow_export_$timestamp.csv');
      await file.writeAsString(content);
      
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'HabitFlow Export',
        text: 'My habits and history export from HabitFlow',
      );
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Export successful!')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _importFromCsv(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'txt'],
      );
      
      if (result == null || result.files.isEmpty) return;
      
      final file = File(result.files.single.path!);
      final content = await file.readAsString();
      
      final csvService = CsvImportService();
      final imported = await csvService.importHabitsFromCsv(content);
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported $imported habits successfully!')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    }
  }
}

class _SettingsItem {
  final IconData icon;
  final String title;
  final String? trailing;
  final VoidCallback? onTap;
  final Color? textColor;

  _SettingsItem(this.icon, this.title, {this.trailing, this.onTap, this.textColor});
}

class _AvatarPickerSheet extends StatefulWidget {
  final int currentIndex;
  final Function(int) onSelect;

  const _AvatarPickerSheet({required this.currentIndex, required this.onSelect});

  @override
  State<_AvatarPickerSheet> createState() => _AvatarPickerSheetState();
}

class _AvatarPickerSheetState extends State<_AvatarPickerSheet> {
  late int _selectedIndex;

  static const List<String> _avatars = ['🐻', '🦊', '🐼', '🐨', '🦁', '🐯', '🐸', '🐧', '🦄', '🐺', '🦝', '🐰', '🐱', '🐶', '🐭', '🐮'];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.currentIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Text('Choose Avatar', style: AppTypography.h3),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemCount: _avatars.length,
            itemBuilder: (context, index) {
              final isSelected = _selectedIndex == index;
              return GestureDetector(
                onTap: () => setState(() => _selectedIndex = index),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primaryLight : AppColors.surfaceVariant,
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(color: AppColors.primary, width: 2)
                        : null,
                  ),
                  child: Center(
                    child: Text(_avatars[index], style: const TextStyle(fontSize: 28)),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => widget.onSelect(_selectedIndex),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Save', style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}
