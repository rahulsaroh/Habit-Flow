import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/designsystem/theme/app_colors.dart';
import '../../../core/designsystem/theme/app_typography.dart';
import '../../../domain/model/mood_entry.dart';
import 'mood_viewmodel.dart';
import 'mood_detail_sheet.dart';

class MoodJournalScreen extends ConsumerStatefulWidget {
  const MoodJournalScreen({super.key});

  @override
  ConsumerState<MoodJournalScreen> createState() => _MoodJournalScreenState();
}

class _MoodJournalScreenState extends ConsumerState<MoodJournalScreen> {
  DateTime _selectedMonth = DateTime.now();
  DateTime? _selectedDate;

  @override
  Widget build(BuildContext context) {
    final viewModel = ref.watch(moodJournalViewModelProvider);
    
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text('Mood Journal', style: AppTypography.h2),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => viewModel.loadMoodData(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              _buildCalendar(viewModel),
              _buildMoodChart(viewModel),
              _buildMoodInsights(viewModel),
              _buildMonthlySummary(viewModel),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCalendar(MoodJournalViewModel viewModel) {
    return Container(
      margin: const EdgeInsets.all(16),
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
        children: [
          _buildMonthHeader(),
          const SizedBox(height: 16),
          _buildWeekDayHeaders(),
          const SizedBox(height: 8),
          _buildCalendarGrid(viewModel),
        ],
      ),
    );
  }

  Widget _buildMonthHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () {
            setState(() {
              _selectedMonth = DateTime(
                _selectedMonth.year,
                _selectedMonth.month - 1,
              );
            });
          },
        ),
        Text(
          '${_getMonthName(_selectedMonth.month)} ${_selectedMonth.year}',
          style: AppTypography.h3,
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: _selectedMonth.month < DateTime.now().month ||
                  _selectedMonth.year < DateTime.now().year
              ? () {
                  setState(() {
                    _selectedMonth = DateTime(
                      _selectedMonth.year,
                      _selectedMonth.month + 1,
                    );
                  });
                }
              : null,
        ),
      ],
    );
  }

  Widget _buildWeekDayHeaders() {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: days
          .map((day) => SizedBox(
                width: 40,
                child: Center(
                  child: Text(
                    day,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ))
          .toList(),
    );
  }

  Widget _buildCalendarGrid(MoodJournalViewModel viewModel) {
    final firstDayOfMonth = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    final lastDayOfMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0);
    final firstWeekday = firstDayOfMonth.weekday;
    final daysInMonth = lastDayOfMonth.day;
    
    final today = DateTime.now();
    final moodMap = viewModel.moodMap;

    final cells = <Widget>[];
    
    for (int i = 1; i < firstWeekday; i++) {
      cells.add(const SizedBox(width: 40, height: 48));
    }
    
    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(_selectedMonth.year, _selectedMonth.month, day);
      final dateKey = _formatDateKey(date);
      final mood = moodMap[dateKey];
      final isToday = date.year == today.year &&
          date.month == today.month &&
          date.day == today.day;
      final isFuture = date.isAfter(today);

      cells.add(
        GestureDetector(
          onTap: isFuture
              ? null
              : () {
                  setState(() => _selectedDate = date);
                  if (mood != null) {
                    _showMoodDetail(context, mood);
                  }
                },
          child: Container(
            width: 40,
            height: 48,
            decoration: BoxDecoration(
              color: isToday ? AppColors.primaryLight : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$day',
                  style: AppTypography.bodyMedium.copyWith(
                    color: isFuture
                        ? AppColors.textHint
                        : isToday
                            ? AppColors.primary
                            : AppColors.textPrimary,
                    fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                if (mood != null)
                  Text(mood.mood.emoji, style: const TextStyle(fontSize: 16))
                else if (!isFuture)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.border,
                        width: 1,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: cells,
    );
  }

  Widget _buildMoodChart(MoodJournalViewModel viewModel) {
    final weekMoods = viewModel.weekMoods;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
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
          Text('Last 7 Days', style: AppTypography.h3),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: weekMoods.isEmpty
                ? Center(
                    child: Text(
                      'No mood data yet',
                      style: AppTypography.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                : CustomPaint(
                    size: const Size(double.infinity, 120),
                    painter: _MoodChartPainter(weekMoods),
                  ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(7, (index) {
              final date = DateTime.now().subtract(Duration(days: 6 - index));
              return Text(
                _getDayAbbrev(date.weekday),
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildMoodInsights(MoodJournalViewModel viewModel) {
    final insights = viewModel.getInsights();
    
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Insights', style: AppTypography.h3),
          const SizedBox(height: 12),
          ...insights.map((insight) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Text(insight['emoji'] as String, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    insight['text'] as String,
                    style: AppTypography.body,
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildMonthlySummary(MoodJournalViewModel viewModel) {
    final summary = viewModel.getMonthlySummary();
    if (summary == null) return const SizedBox();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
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
          Text('This Month', style: AppTypography.h3),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: CustomPaint(
                  painter: _DonutChartPainter(summary['distribution'] as Map<MoodType, double>),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: (summary['legend'] as List<Map<String, dynamic>>)
                      .map((item) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                Text(item['emoji'] as String,
                                    style: const TextStyle(fontSize: 14)),
                                const SizedBox(width: 8),
                                Text(
                                  '${item['label']} ${item['percent']}%',
                                  style: AppTypography.caption,
                                ),
                              ],
                            ),
                          ))
                      .toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getMonthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }

  String _getDayAbbrev(int weekday) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[weekday - 1];
  }

  String _formatDateKey(DateTime date) {
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  void _showMoodDetail(BuildContext context, MoodEntry mood) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => MoodDetailSheet(mood: mood),
    );
  }
}

class _MoodChartPainter extends CustomPainter {
  final List<MoodEntry> moods;

  _MoodChartPainter(this.moods);

  @override
  void paint(Canvas canvas, Size size) {
    if (moods.isEmpty) return;

    final paint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.primary.withOpacity(0.3),
          AppColors.primary.withOpacity(0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final points = <Offset>[];
    final chartHeight = size.height - 20;

    for (int i = 0; i < moods.length; i++) {
      final x = (i + 0.5) * (size.width / 7);
      final y = chartHeight - (moods[i].mood.score - 1) * (chartHeight / 4);
      points.add(Offset(x, y));
    }

    if (points.length >= 2) {
      final path = Path()..moveTo(points[0].dx, points[0].dy);
      for (int i = 1; i < points.length; i++) {
        final p0 = points[i - 1];
        final p1 = points[i];
        final midX = (p0.dx + p1.dx) / 2;
        path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }

      canvas.drawPath(path, paint);

      final fillPath = Path()..addPath(path, Offset.zero);
      fillPath.lineTo(points.last.dx, size.height);
      fillPath.lineTo(points.first.dx, size.height);
      fillPath.close();
      canvas.drawPath(fillPath, fillPaint);
    }

    for (final point in points) {
      final color = _getMoodColor(moods[points.indexOf(point)].mood);
      canvas.drawCircle(point, 5, Paint()..color = color);
    }

    final labels = ['😞', '😕', '😐', '😊', '🤩'];
    for (int i = 0; i < labels.length; i++) {
      final y = chartHeight - i * (chartHeight / 4);
    }
  }

  Color _getMoodColor(MoodType mood) {
    switch (mood) {
      case MoodType.awful:
        return const Color(0xFFF44336);
      case MoodType.bad:
        return const Color(0xFFFF7043);
      case MoodType.okay:
        return const Color(0xFFFFB300);
      case MoodType.good:
        return const Color(0xFF4CAF82);
      case MoodType.amazing:
        return const Color(0xFF7C6FCD);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _DonutChartPainter extends CustomPainter {
  final Map<MoodType, double> distribution;

  _DonutChartPainter(this.distribution);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 5;
    final strokeWidth = 12.0;

    double startAngle = -90;
    for (final entry in distribution.entries) {
      final sweepAngle = entry.value * 360 / 100;
      final paint = Paint()
        ..color = _getMoodColor(entry.key)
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

  Color _getMoodColor(MoodType mood) {
    switch (mood) {
      case MoodType.awful:
        return const Color(0xFFF44336);
      case MoodType.bad:
        return const Color(0xFFFF7043);
      case MoodType.okay:
        return const Color(0xFFFFB300);
      case MoodType.good:
        return const Color(0xFF4CAF82);
      case MoodType.amazing:
        return const Color(0xFF7C6FCD);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
