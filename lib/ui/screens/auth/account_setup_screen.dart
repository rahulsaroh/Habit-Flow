import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/designsystem/theme/app_colors.dart';
import '../../../../core/designsystem/theme/app_typography.dart';
import '../../../../core/designsystem/theme/app_shapes.dart';
import '../../../../data/repository/preferences_repository.dart';

class AccountSetupScreen extends StatefulWidget {
  const AccountSetupScreen({super.key});

  @override
  State<AccountSetupScreen> createState() => _AccountSetupScreenState();
}

class _AccountSetupScreenState extends State<AccountSetupScreen> {
  final _nameController = TextEditingController();
  final _prefsRepo = PreferencesRepository();
  String _userName = '';
  int _currentStep = 0;
  int _selectedAvatarIndex = 0;
  final List<String> _avatars = ['🐻', '🦊', '🐼', '🐨', '🦁', '🐯', '🐸', '🐧'];
  final List<String> _goals = [
    '💪 Get Fit',
    '🧘 Mindfulness',
    '📖 Learning',
    '💧 Stay Hydrated',
    '😴 Better Sleep',
    '🥗 Eat Healthy',
  ];
  final List<int> _selectedGoals = [];
  int _reminderHour = 8;
  int _reminderMinute = 0;
  bool _reminderEnabled = true;
  final List<int> _selectedDays = [1, 2, 3, 4, 5];
  final _sheetIdController = TextEditingController();
  bool _isLoading = false;

  final List<String> _dayNames = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  void dispose() {
    _nameController.dispose();
    _sheetIdController.dispose();
    super.dispose();
  }

  void _completeSetup() async {
    setState(() => _isLoading = true);
    
    await _prefsRepo.setUserName(_nameController.text.isNotEmpty ? _nameController.text : 'User');
    await _prefsRepo.setUserAvatarIndex(_selectedAvatarIndex);
    await _prefsRepo.setReminderTimeHour(_reminderHour);
    await _prefsRepo.setReminderTimeMinute(_reminderMinute);
    await _prefsRepo.setIsOnboarded(true);
    
    if (mounted) {
      context.go('/main');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: _currentStep > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
                onPressed: () {
                  setState(() => _currentStep--);
                },
              )
            : null,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  Row(
                    children: List.generate(5, (index) => _buildStepDot(index)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _getStepTitle(),
                    style: AppTypography.h2,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: _buildCurrentStep(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _onNext,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppShapes.button,
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          _currentStep == 4 ? 'Start Tracking' : 'Continue',
                          style: AppTypography.h3.copyWith(color: Colors.white),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepDot(int index) {
    final isActive = index == _currentStep;
    final isCompleted = index < _currentStep;
    
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        height: 4,
        decoration: BoxDecoration(
          color: isCompleted || isActive
              ? AppColors.primary
              : AppColors.border,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  String _getStepTitle() {
    switch (_currentStep) {
      case 0:
        return 'What should we call you?';
      case 1:
        return "What's your main goal?";
      case 2:
        return 'When should we remind you?';
      case 3:
        return 'Connect Google Sheets';
      case 4:
        return "You're all set!";
      default:
        return '';
    }
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _buildStep1();
      case 1:
        return _buildStep2();
      case 2:
        return _buildStep3();
      case 3:
        return _buildStep4();
      case 4:
        return _buildStep5();
      default:
        return const SizedBox();
    }
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _nameController,
          decoration: InputDecoration(
            labelText: 'Your Name',
            hintText: 'Enter your name',
            border: OutlineInputBorder(
              borderRadius: AppShapes.input,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Choose an avatar',
          style: AppTypography.h3,
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: List.generate(
            _avatars.length,
            (index) => _buildAvatarOption(index),
          ),
        ),
      ],
    );
  }

  Widget _buildAvatarOption(int index) {
    final isSelected = index == _selectedAvatarIndex;
    
    return GestureDetector(
      onTap: () => setState(() => _selectedAvatarIndex = index),
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryLight : AppColors.surfaceVariant,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: Center(
          child: Text(
            _avatars[index],
            style: const TextStyle(fontSize: 30),
          ),
        ),
      ),
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 2.5,
          ),
          itemCount: _goals.length,
          itemBuilder: (context, index) {
            final isSelected = _selectedGoals.contains(index);
            return GestureDetector(
              onTap: () {
                setState(() {
                  if (isSelected) {
                    _selectedGoals.remove(index);
                  } else {
                    _selectedGoals.add(index);
                  }
                });
              },
              child: Container(
                decoration: BoxDecoration(
                  color:
                      isSelected ? AppColors.primary : AppColors.surfaceVariant,
                  borderRadius: AppShapes.card,
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Center(
                  child: Text(
                    _goals[index],
                    style: AppTypography.body.copyWith(
                      color: isSelected ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Enable daily reminder',
              style: AppTypography.body,
            ),
            const Spacer(),
            Switch(
              value: _reminderEnabled,
              onChanged: (value) {
                setState(() => _reminderEnabled = value);
              },
              activeColor: AppColors.primary,
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_reminderEnabled) ...[
          Text(
            'Select time',
            style: AppTypography.h3,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$_reminderHour',
                style: AppTypography.display,
              ),
              Text(
                ':',
                style: AppTypography.display,
              ),
              Text(
                _reminderMinute.toString().padLeft(2, '0'),
                style: AppTypography.display,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Slider(
            value: _reminderHour.toDouble(),
            min: 0,
            max: 23,
            divisions: 23,
            onChanged: (value) {
              setState(() => _reminderHour = value.toInt());
            },
            activeColor: AppColors.primary,
          ),
          const SizedBox(height: 24),
          Text(
            'Select days',
            style: AppTypography.h3,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              7,
              (index) => _buildDayChip(index),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDayChip(int index) {
    final isSelected = _selectedDays.contains(index);
    
    return GestureDetector(
      onTap: () {
        setState(() {
          if (isSelected) {
            _selectedDays.remove(index);
          } else {
            _selectedDays.add(index);
          }
        });
      },
      child: Container(
        width: 40,
        height: 40,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surfaceVariant,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            _dayNames[index],
            style: AppTypography.body.copyWith(
              color: isSelected ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep4() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.table_chart,
            size: 40,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Sync your data to Google Sheets',
          style: AppTypography.h2,
        ),
        const SizedBox(height: 8),
        Text(
          'Keep your data backed up and accessible',
          style: AppTypography.body.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 32),
        TextFormField(
          controller: _sheetIdController,
          decoration: InputDecoration(
            labelText: 'Sheet ID or URL',
            hintText: 'Paste your Google Sheet ID',
            prefixIcon: const Icon(Icons.link),
            border: OutlineInputBorder(
              borderRadius: AppShapes.input,
            ),
          ),
        ),
        const SizedBox(height: 24),
        TextButton(
          onPressed: () {
            setState(() => _currentStep = 4);
          },
          child: Text(
            'I\'ll set this up later',
            style: AppTypography.body.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep5() {
    return Column(
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: AppColors.accentYellow,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.celebration,
            size: 60,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 32),
        Text(
          "You're all set, $_userName! 🎉",
          style: AppTypography.h1,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: AppShapes.chip,
          ),
          child: Text(
            'Level 1 — Beginner',
            style: AppTypography.body.copyWith(
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }

  void _onNext() {
    if (_currentStep == 0) {
      _userName = _nameController.text.isNotEmpty ? _nameController.text : 'User';
    }
    if (_currentStep < 4) {
      setState(() => _currentStep++);
    } else {
      _completeSetup();
    }
  }
}
