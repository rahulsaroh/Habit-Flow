import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/designsystem/theme/app_colors.dart';
import '../../core/designsystem/theme/app_typography.dart';
import '../../core/gamification/xp_engine.dart';

class LevelUpOverlay extends StatefulWidget {
  final int oldLevel;
  final int newLevel;
  final VoidCallback onDismiss;

  const LevelUpOverlay({
    super.key,
    required this.oldLevel,
    required this.newLevel,
    required this.onDismiss,
  });

  @override
  State<LevelUpOverlay> createState() => _LevelUpOverlayState();
}

class _LevelUpOverlayState extends State<LevelUpOverlay>
    with TickerProviderStateMixin {
  late AnimationController _confettiController;
  late AnimationController _badgeController;
  late AnimationController _textController;
  late Animation<double> _badgeScale;
  late Animation<double> _textOpacity;
  late Animation<Offset> _textSlide;

  final List<_ConfettiPiece> _confetti = [];
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    
    _confettiController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );
    
    _badgeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _textController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _badgeScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _badgeController, curve: Curves.elasticOut),
    );
    
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeIn),
    );
    
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeOut),
    );

    _generateConfetti();
    
    _badgeController.forward();
    _textController.forward();
    _confettiController.forward();

    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) {
        widget.onDismiss();
      }
    });
  }

  void _generateConfetti() {
    final colors = [
      AppColors.primary,
      AppColors.secondary,
      AppColors.accent,
      const Color(0xFFFFD700),
      const Color(0xFFFF5722),
      Colors.pink,
      Colors.cyan,
    ];
    
    for (int i = 0; i < 50; i++) {
      _confetti.add(_ConfettiPiece(
        x: _random.nextDouble() * 400 - 50,
        color: colors[_random.nextInt(colors.length)],
        size: _random.nextDouble() * 10 + 5,
        speed: _random.nextDouble() * 200 + 100,
        angle: _random.nextDouble() * 2 * pi,
        rotationSpeed: _random.nextDouble() * 5 - 2.5,
      ));
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _badgeController.dispose();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final newLevelConfig = LevelSystem.levels[widget.newLevel - 1];

    return Material(
      color: Colors.black54,
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: _confettiController,
            builder: (context, child) {
              return CustomPaint(
                size: MediaQuery.of(context).size,
                painter: _ConfettiPainter(
                  confetti: _confetti,
                  progress: _confettiController.value,
                ),
              );
            },
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '🎉',
                  style: const TextStyle(fontSize: 48),
                ),
                const SizedBox(height: 16),
                ScaleTransition(
                  scale: _badgeScale,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Color(newLevelConfig.badgeColor),
                        width: 4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Color(newLevelConfig.badgeColor).withOpacity(0.5),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        '${widget.newLevel}',
                        style: AppTypography.h1.copyWith(
                          color: Color(newLevelConfig.badgeColor),
                          fontSize: 48,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SlideTransition(
                  position: _textSlide,
                  child: FadeTransition(
                    opacity: _textOpacity,
                    child: Column(
                      children: [
                        Text(
                          'Level Up!',
                          style: AppTypography.h1.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'You are now ${newLevelConfig.name}!',
                          style: AppTypography.h3.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              newLevelConfig.emoji,
                              style: const TextStyle(fontSize: 32),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              newLevelConfig.name,
                              style: AppTypography.h2.copyWith(
                                color: Color(newLevelConfig.badgeColor),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 100,
            left: 0,
            right: 0,
            child: FadeTransition(
              opacity: _textOpacity,
              child: Center(
                child: Text(
                  'Tap to continue',
                  style: AppTypography.caption.copyWith(
                    color: Colors.white54,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfettiPiece {
  double x;
  final Color color;
  final double size;
  final double speed;
  double angle;
  final double rotationSpeed;

  _ConfettiPiece({
    required this.x,
    required this.color,
    required this.size,
    required this.speed,
    required this.angle,
    required this.rotationSpeed,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiPiece> confetti;
  final double progress;

  _ConfettiPainter({required this.confetti, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    for (final piece in confetti) {
      final y = piece.size + (size.height + 50 - piece.size) * progress;
      final drift = sin(progress * pi * 2 + piece.x / 50) * 30;
      
      canvas.save();
      canvas.translate(piece.x + drift, y);
      canvas.rotate(piece.angle + progress * piece.rotationSpeed);
      
      final paint = Paint()..color = piece.color;
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: piece.size,
          height: piece.size * 0.6,
        ),
        paint,
      );
      
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class AchievementUnlockNotification extends StatefulWidget {
  final String emoji;
  final String name;
  final int xpReward;
  final VoidCallback onDismiss;

  const AchievementUnlockNotification({
    super.key,
    required this.emoji,
    required this.name,
    required this.xpReward,
    required this.onDismiss,
  });

  @override
  State<AchievementUnlockNotification> createState() =>
      _AchievementUnlockNotificationState();
}

class _AchievementUnlockNotificationState
    extends State<AchievementUnlockNotification> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) {
        widget.onDismiss();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary, width: 2),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Text(widget.emoji, style: const TextStyle(fontSize: 32)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Achievement Unlocked!',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    widget.name,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '+${widget.xpReward} XP',
                style: AppTypography.caption.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
