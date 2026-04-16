import 'package:flutter/material.dart';

class AppAnimations {
  AppAnimations._();

  static const Duration defaultTransition = Duration(milliseconds: 280);
  static const Duration checkboxCheck = Duration(milliseconds: 200);
  static const Duration screenTransition = Duration(milliseconds: 250);

  static const Curve defaultCurve = Curves.easeInOut;
  static const Curve springCurve = Curves.easeOutBack;

  static const Curve spring = Curves.elasticOut;

  static Animation<double> get defaultAnimation => CurvedAnimation(
        parent: AlwaysStoppedAnimation(1.0),
        curve: defaultCurve,
      );

  static Animation<double> get checkboxAnimation => CurvedAnimation(
        parent: AlwaysStoppedAnimation(1.0),
        curve: Curves.easeOutCubic,
      );

  static const int springStiffness = 400;
  static const double springDampingRatio = 0.7;

  static void animateCheckbox(
    AnimationController controller,
    VoidCallback onComplete,
  ) {
    controller.reset();
    controller.duration = checkboxCheck;
    controller.forward().then((_) => onComplete());
  }
}