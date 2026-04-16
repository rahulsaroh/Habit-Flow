import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/designsystem/theme/app_colors.dart';
import '../../../core/designsystem/theme/app_typography.dart';
import '../../../domain/model/habit.dart';
import '../../../domain/model/mood_entry.dart';
import 'progress_viewmodel.dart';

class ProgressTabScreen extends ConsumerStatefulWidget {
  const ProgressTabScreen({super.key});

  @override
  ConsumerState<ProgressTabScreen> createState() => _ProgressTabScreenState();
}

class _ProgressTabScreenState extends ConsumerState<ProgressTabScreen> {
  @override
  Widget build(BuildContext context) {
    final viewModel = ref.watch(progressViewModelProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text('Progress', style: AppTypography.h2),
        actions: [
          IconButton(
            icon: const Icon(Icons.share, color: AppColors.textSecondary),
            onPressed: () => _exportReport(context, viewModel),
          ),
        ],
      ),
      body: viewModel.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => viewModel.loadProgressData(),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildDateRangeFilter(viewModel),
                  const SizedBox(height: 16),
                  _buildOverviewCards(viewModel),
                  const SizedBox(height: 24),
                  _buildHeatmapSection(viewModel),
                  const SizedBox(height: 24),
                  _buildXpLevelSection(viewModel),
                  const SizedBox(height: 24),
                  _buildHabitPerformanceSection(viewModel),
                  const SizedBox(height: 24),
                  _buildMoodCorrelationSection(viewModel),
                  const SizedBox(height: 24),
                  _buildCategoryBreakdown(viewModel),
                  const SizedBox(height: 24),
                  _buildPerfectDaysSection(viewModel),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildDateRangeFilter(ProgressViewModel viewModel) {
    return Row(
      children: [
        _buildRangeChip(viewModel, DateRange.week, 'Week'),
        const SizedBox(width: 8),
        _buildRangeChip(viewModel, DateRange.month, 'Month'),
        const SizedBox(width: 8),
        _buildRangeChip(viewModel, DateRange.threeMonths, '3 Months'),
      ],
    );
  }

  Widget _buildRangeChip(ProgressViewModel viewModel, DateRange range, String label) {
    final isSelected = viewModel.selectedRange == range;
    return GestureDetector(
      onTap: () => viewModel.setDateRange(range),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.bodyMedium.copyWith(
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewCards(ProgressViewModel viewModel) {
    final stats = viewModel.overviewStats;

    return SizedBox(
      height: 140,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildOverviewCard(
            title: 'Total Completions',
            value: '${stats.totalCompletions}',
            subtitle: 'Habits Completed',
            change: stats.percentChange,
            isPrimary: true,
          ),
          const SizedBox(width: 12),
          _buildCompletionRateCard(stats.completionRate),
          const SizedBox(width: 12),
          _buildStreakCard(stats.bestStreak),
        ],
      ),
    );
  }

  Widget _buildOverviewCard({
    required String title,
    required String value,
    required String subtitle,
    required int change,
    required bool isPrimary,
  }) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: isPrimary ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                change >= 0 ? Icons.arrow_upward : Icons.arrow_downward,
                size: 14,
                color: change >= 0 ? AppColors.success : AppColors.error,
              ),
              const SizedBox(width: 4),
              Text(
                '${change.abs()}%',
                style: AppTypography.caption.copyWith(
                  color: change >= 0 ? AppColors.success : AppColors.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompletionRateCard(int rate) {
    return Container(
      width: 120,
      padding: const EdgeInsets.all(16),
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
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 60,
            height: 60,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: rate / 100,
                  strokeWidth: 8,
                  backgroundColor: AppColors.border,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
                Text(
                  '$rate%',
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Rate',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakCard(int streak) {
    return Container(
      width: 120,
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🔥', style: TextStyle(fontSize: 24)),
          const Spacer(),
          Text(
            '$streak days',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Best Streak',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeatmapSection(ProgressViewModel viewModel) {
    return Container(
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Activity', style: AppTypography.h3),
          const SizedBox(height: 16),
          _buildHeatmapGrid(viewModel.heatmapData),
        ],
      ),
    );
  }

  Widget _buildHeatmapGrid(List<DayCompletion> data) {
    if (data.isEmpty) {
      return Container(
        height: 100,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border, style: BorderStyle.solid),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            'No data yet',
            style: AppTypography.body.copyWith(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 2,
      runSpacing: 2,
      children: data.map((day) {
        final percent = day.completionPercent;
        Color color;
        
        if (percent == 0) {
          color = AppColors.surfaceVariant;
        } else if (percent < 0.25) {
          color = AppColors.primary.withOpacity(0.25);
        } else if (percent < 0.5) {
          color = AppColors.primary.withOpacity(0.5);
        } else if (percent < 0.75) {
          color = AppColors.primary.withOpacity(0.75);
        } else if (percent == 1.0) {
          color = const Color(0xFFFFD600);
        } else {
          color = AppColors.primary;
        }

        return Tooltip(
          message: '${day.date.day} ${_getMonthAbbr(day.date.month)} · ${day.completedCount}/${day.totalCount} habits · ${day.xpEarned} XP',
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );
      }).toList(),
    );
  }

  String _getMonthAbbr(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }

  Widget _buildXpLevelSection(ProgressViewModel viewModel) {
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
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFFFD600), width: 2),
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
                      viewModel.levelName,
                      style: AppTypography.bodyMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Level ${viewModel.currentLevel}',
                      style: AppTypography.caption.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${viewModel.currentXp} XP',
                    style: AppTypography.bodyMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${viewModel.xpToNextLevel} to next',
                    style: AppTypography.caption.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: viewModel.currentXp / (viewModel.currentLevel * 500),
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(const Color(0xFFFFD600)),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHabitPerformanceSection(ProgressViewModel viewModel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Habit Performance', style: AppTypography.h3),
            IconButton(
              icon: const Icon(Icons.sort, color: AppColors.textSecondary),
              onPressed: () {},
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...viewModel.habitPerformance.map((stats) => _buildHabitPerformanceCard(stats)),
        if (viewModel.habitPerformance.isEmpty)
          _buildEmptyState('No habits yet'),
      ],
    );
  }

  Widget _buildHabitPerformanceCard(HabitStats stats) {
    final color = _parseColor(stats.habit.colorHex);
    final rateColor = stats.completionRate >= 70
        ? AppColors.success
        : stats.completionRate >= 40
            ? AppColors.warning
            : AppColors.error;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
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
      child: ExpansionTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(stats.habit.iconEmoji, style: const TextStyle(fontSize: 20)),
          ),
        ),
        title: Text(
          stats.habit.name,
          style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: rateColor.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '${stats.completionRate}%',
            style: AppTypography.caption.copyWith(color: rateColor),
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatItem('Current', '${stats.currentStreak}', 'days'),
                    _buildStatItem('Best', '${stats.bestStreak}', 'days'),
                    _buildStatItem('Total', '${stats.totalCompletions}', 'times'),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: stats.completionRate / 100,
                    backgroundColor: AppColors.border,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, String unit) {
    return Column(
      children: [
        Text(
          value,
          style: AppTypography.h3.copyWith(color: AppColors.primary),
        ),
        Text(
          '$label ($unit)',
          style: AppTypography.caption.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildMoodCorrelationSection(ProgressViewModel viewModel) {
    final insight = viewModel.generateInsight();
    
    return Container(
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Mood Insights', style: AppTypography.h3),
          const SizedBox(height: 16),
          SizedBox(
            height: 100,
            child: _buildMoodChart(viewModel.moodCorrelation),
          ),
          if (insight != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Text('💡', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      insight,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMoodChart(MoodCorrelationData? data) {
    if (data == null || data.moodByDay.isEmpty) {
      return _buildEmptyState('No mood data yet');
    }

    return CustomPaint(
      size: const Size(double.infinity, 100),
      painter: _MoodLinePainter(data),
    );
  }

  Widget _buildCategoryBreakdown(ProgressViewModel viewModel) {
    return Container(
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Categories', style: AppTypography.h3),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: CustomPaint(
                  painter: _DonutPainter(viewModel.categoryBreakdown),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: viewModel.categoryBreakdown.entries.map((entry) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: _parseColor(entry.key.color),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            entry.key.name[0].toUpperCase() + entry.key.name.substring(1),
                            style: AppTypography.caption,
                          ),
                          const Spacer(),
                          Text(
                            '${entry.value.round()}%',
                            style: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPerfectDaysSection(ProgressViewModel viewModel) {
    return Container(
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Perfect Days', style: AppTypography.h3),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('⭐', style: TextStyle(fontSize: 32)),
              const SizedBox(width: 12),
              Text(
                '${viewModel.perfectDays.length}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFFFD600),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'perfect days',
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          if (viewModel.perfectDays.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: viewModel.perfectDays.take(10).map((day) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD600).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${day.date.day}/${day.date.month}',
                    style: AppTypography.caption,
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border, style: BorderStyle.solid),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          message,
          style: AppTypography.body.copyWith(color: AppColors.textSecondary),
        ),
      ),
    );
  }

  void _exportReport(BuildContext context, ProgressViewModel viewModel) {
    final stats = viewModel.overviewStats;
    final report = '''
📊 HabitFlow Progress Report

Overview:
• Total Completions: ${stats.totalCompletions}
• Completion Rate: ${stats.completionRate}%
• Best Streak: ${stats.bestStreak} days

Level ${viewModel.currentLevel}: ${viewModel.levelName}
XP: ${viewModel.currentXp} / ${viewModel.currentLevel * 500}

Perfect Days: ${viewModel.perfectDays.length}
    ''';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Report: $report'),
        action: SnackBarAction(
          label: 'Share',
          onPressed: () {},
        ),
      ),
    );
  }

  Color _parseColor(String hex) {
    final hexColor = hex.replaceAll('#', '');
    return Color(int.parse('FF$hexColor', radix: 16));
  }
}

class _MoodLinePainter extends CustomPainter {
  final MoodCorrelationData data;

  _MoodLinePainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.moodByDay.isEmpty) return;

    final paint = Paint()
      ..color = AppColors.secondary
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final points = <Offset>[];
    final entries = data.moodByDay.entries.toList();
    
    for (int i = 0; i < entries.length && i < 7; i++) {
      final x = (i + 0.5) * (size.width / 7);
      final score = entries[i].value.score;
      final y = size.height - (score / 5 * size.height);
      points.add(Offset(x, y));
    }

    if (points.length >= 2) {
      final path = Path()..moveTo(points[0].dx, points[0].dy);
      for (int i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      canvas.drawPath(path, paint);
    }

    for (final point in points) {
      canvas.drawCircle(point, 4, Paint()..color = AppColors.secondary);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _DonutPainter extends CustomPainter {
  final Map<HabitCategory, double> data;

  _DonutPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 5;
    final strokeWidth = 12.0;

    double startAngle = -90;
    for (final entry in data.entries) {
      final sweepAngle = entry.value * 360 / 100;
      final color = _parseColor(entry.key.color);
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle * 3.14159 / 180,
        sweepAngle * 3.14159 / 180,
        false,
        paint,
      );
      startAngle += sweepAngle;
    }
  }

  Color _parseColor(String hex) {
    final hexColor = hex.replaceAll('#', '');
    return Color(int.parse('FF$hexColor', radix: 16));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
