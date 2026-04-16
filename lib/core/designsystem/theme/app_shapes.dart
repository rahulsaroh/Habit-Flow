import 'package:flutter/material.dart';

class AppShapes {
  AppShapes._();

  static const double cardRadiusValue = 16.0;
  static const double buttonRadiusValue = 12.0;
  static const double chipRadiusValue = 20.0;
  static const double bottomSheetRadiusValue = 24.0;
  static const double inputRadiusValue = 12.0;
  static const double fabRadiusValue = 16.0;

  static BorderRadius get card => BorderRadius.circular(cardRadiusValue);
  static BorderRadius get button => BorderRadius.circular(buttonRadiusValue);
  static BorderRadius get chip => BorderRadius.circular(chipRadiusValue);
  static BorderRadius get bottomSheet => BorderRadius.circular(bottomSheetRadiusValue);
  static BorderRadius get input => BorderRadius.circular(inputRadiusValue);
  static BorderRadius get fab => BorderRadius.circular(fabRadiusValue);

  static RoundedRectangleBorder get cardShape => RoundedRectangleBorder(borderRadius: card);
  static RoundedRectangleBorder get buttonShape => RoundedRectangleBorder(borderRadius: button);
  static RoundedRectangleBorder get chipShape => RoundedRectangleBorder(borderRadius: chip);
}