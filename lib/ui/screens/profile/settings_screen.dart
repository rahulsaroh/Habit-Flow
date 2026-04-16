import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../../../core/designsystem/theme/app_colors.dart';
import '../../../core/designsystem/theme/app_typography.dart';
import '../../../core/services/csv_export_service.dart';
import '../../../data/repository/preferences_repository.dart';
import '../habits/habits_viewmodel.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text('Settings', style: AppTypography.h2),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSection('Preferences', [
            _SettingsTile(Icons.notifications, 'Notifications', onTap: () => _showNotificationSettings(context)),
            _SettingsTile(Icons.schedule, 'Daily Reminder Time', trailing: '08:00 AM', onTap: () => _showTimePicker(context, 'reminder')),
            _SettingsTile(Icons.palette, 'App Theme', trailing: 'Light', onTap: () => _showThemeDialog(context)),
            _SettingsTile(Icons.brush, 'Theme Style', trailing: 'Modern', onTap: () => _showThemeStyleDialog(context)),
            _SettingsTile(Icons.language, 'Language', trailing: 'English'),
          ]),
          const SizedBox(height: 16),
          _buildSection('Data & Sync', [
            _SettingsTile(Icons.person, 'Google Account', trailing: 'Connected', onTap: () => _showGoogleAccountDialog(context)),
            _SettingsTile(Icons.table_chart, 'Google Sheet', trailing: 'Daily', onTap: () {}),
            _SettingsTile(Icons.sync, 'Sync Frequency', trailing: 'Every 15 minutes', onTap: () => _showSyncFrequencyDialog(context)),
            _SettingsTile(Icons.refresh, 'Sync Now', onTap: () => _syncNow(context)),
            _SettingsTile(Icons.info, 'Last Synced', trailing: '2 minutes ago'),
            _SettingsTile(Icons.file_upload, 'Export to CSV', onTap: () => _exportToCsv(context)),
            _SettingsTile(Icons.file_download, 'Import from CSV', onTap: () => _importFromCsv(context)),
          ]),
          const SizedBox(height: 16),
          _buildSection('Account & Security', [
            _SettingsTile(Icons.edit, 'Edit Profile', onTap: () {}),
            _SettingsTile(Icons.lock, 'Change Password', onTap: () {}),
            _SettingsTile(Icons.shield, 'Privacy Settings', onTap: () {}),
            _SettingsTile(Icons.delete, 'Delete Account', textColor: AppColors.error, onTap: () => _showDeleteAccountDialog(context)),
          ]),
          const SizedBox(height: 16),
          _buildSection('Support', [
            _SettingsTile(Icons.help, 'Help Center', onTap: () {}),
            _SettingsTile(Icons.message, 'Send Feedback', onTap: () {}),
            _SettingsTile(Icons.star, 'Rate the App', onTap: () {}),
            _SettingsTile(Icons.info, 'About HabitFlow', onTap: () => _showAboutDialog(context)),
          ]),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> tiles) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title, style: AppTypography.bodyMedium),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(children: tiles),
        ),
      ],
    );
  }

  void _showNotificationSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => const _NotificationSettingsSheet(),
    );
  }

  void _showTimePicker(BuildContext context, String type) async {
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
    );
    if (time != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reminder set for ${time.format(context)}')),
      );
    }
  }

  void _showThemeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('App Theme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ThemeOption('Light', true),
            _ThemeOption('Dark', false),
            _ThemeOption('System', false),
          ],
        ),
      ),
    );
  }

  void _showThemeStyleDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Theme Style'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ThemeOption('Modern', true),
            _ThemeOption('Neobrutalism', false),
          ],
        ),
      ),
    );
  }

  void _showGoogleAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Google Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: AppColors.success, size: 48),
            const SizedBox(height: 8),
            const Text('Connected'),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Disconnect'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSyncFrequencyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sync Frequency'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SyncOption('Every 5 minutes', true),
            _SyncOption('Every 15 minutes', false),
            _SyncOption('Every 30 minutes', false),
            _SyncOption('Every hour', false),
          ],
        ),
      ),
    );
  }

  void _syncNow(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Syncing...')),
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

  void _showDeleteAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text(
          'Are you sure you want to delete your account? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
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
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? trailing;
  final VoidCallback? onTap;
  final Color? textColor;

  const _SettingsTile(
    this.icon,
    this.title, {
    this.trailing,
    this.onTap,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: (textColor ?? AppColors.primary).withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: textColor ?? AppColors.primary,
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: AppTypography.bodyMedium.copyWith(color: textColor),
      ),
      trailing: onTap != null
          ? const Icon(Icons.chevron_right, color: AppColors.textSecondary)
          : trailing != null
              ? Text(
                  trailing!,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                )
              : null,
      onTap: onTap,
    );
  }
}

class _ThemeOption extends StatelessWidget {
  final String label;
  final bool isSelected;

  const _ThemeOption(this.label, this.isSelected);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(label),
      trailing: isSelected
          ? const Icon(Icons.check, color: AppColors.primary)
          : null,
      onTap: () => Navigator.pop(context),
    );
  }
}

class _SyncOption extends StatelessWidget {
  final String label;
  final bool isSelected;

  const _SyncOption(this.label, this.isSelected);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(label),
      trailing: isSelected
          ? const Icon(Icons.check, color: AppColors.primary)
          : null,
      onTap: () => Navigator.pop(context),
    );
  }
}

class _NotificationSettingsSheet extends StatefulWidget {
  const _NotificationSettingsSheet({super.key});

  @override
  State<_NotificationSettingsSheet> createState() => _NotificationSettingsSheetState();
}

class _NotificationSettingsSheetState extends State<_NotificationSettingsSheet> {
  bool _dailyReminder = true;
  bool _eveningNudge = true;
  bool _streakAlert = true;
  bool _achievementAlerts = true;
  bool _moodReminder = true;
  bool _weeklySummary = true;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: ListView(
            controller: scrollController,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Reminders', style: AppTypography.h2),
              const SizedBox(height: 24),
              _buildSwitch('Daily Reminder', 'Get reminded to complete your habits', _dailyReminder, (v) => setState(() => _dailyReminder = v)),
              _buildSwitch('Evening Nudge', 'If habits incomplete at 8 PM', _eveningNudge, (v) => setState(() => _eveningNudge = v)),
              _buildSwitch('Streak Risk Alert', 'Warning when streak is at risk', _streakAlert, (v) => setState(() => _streakAlert = v)),
              _buildSwitch('Achievement Alerts', 'When you unlock achievements', _achievementAlerts, (v) => setState(() => _achievementAlerts = v)),
              _buildSwitch('Mood Reminder', 'Log your daily mood', _moodReminder, (v) => setState(() => _moodReminder = v)),
              _buildSwitch('Weekly Summary', 'Your progress every Sunday', _weeklySummary, (v) => setState(() => _weeklySummary = v)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSwitch(String title, String subtitle, bool value, Function(bool) onChanged) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: AppTypography.bodyMedium),
      subtitle: Text(subtitle, style: AppTypography.caption),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: AppColors.primary,
      ),
    );
  }
}
