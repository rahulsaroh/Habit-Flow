import 'package:flutter/services.dart';

class HapticService {
  static final HapticService _instance = HapticService._internal();
  factory HapticService() => _instance;
  HapticService._internal();

  Future<void> lightTap() async {
    await HapticFeedback.lightImpact();
  }

  Future<void> mediumTap() async {
    await HapticFeedback.mediumImpact();
  }

  Future<void> heavyTap() async {
    await HapticFeedback.heavyImpact();
  }

  Future<void> selectionClick() async {
    await HapticFeedback.selectionClick();
  }

  Future<void> success() async {
    await HapticFeedback.lightImpact();
    await Future.delayed(const Duration(milliseconds: 50));
    await HapticFeedback.lightImpact();
  }

  Future<void> error() async {
    await HapticFeedback.vibrate();
    await Future.delayed(const Duration(milliseconds: 50));
    await HapticFeedback.vibrate();
  }

  Future<void> achievement() async {
    await HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 50));
    await HapticFeedback.heavyImpact();
  }

  Future<void> levelUp() async {
    await HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await HapticFeedback.heavyImpact();
  }

  Future<void> habitCompleted() async {
    await HapticFeedback.lightImpact();
  }

  Future<void> buttonPress() async {
    await HapticFeedback.lightImpact();
  }

  Future<void> cardPress() async {
    await HapticFeedback.selectionClick();
  }
}
