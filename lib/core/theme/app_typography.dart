import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Typography scale. Headings use a wide, italic, uppercase "HUD" style;
/// body copy stays upright for readability.
class AppTypography {
  AppTypography._();

  static TextStyle get _base => GoogleFonts.exo2(color: AppColors.textPrimary, height: 1.3);

  /// Wide italic HUD heading (use with uppercase strings).
  static TextStyle get hudDisplay => _base.copyWith(
    fontSize: 30,
    fontWeight: FontWeight.w800,
    fontStyle: FontStyle.italic,
    letterSpacing: 1.2,
    height: 1.1,
  );

  static TextStyle get hudHeadline => _base.copyWith(
    fontSize: 22,
    fontWeight: FontWeight.w800,
    fontStyle: FontStyle.italic,
    letterSpacing: 1.1,
  );

  static TextStyle get hudTitle => _base.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    fontStyle: FontStyle.italic,
    letterSpacing: 1.0,
  );

  static TextStyle get hudLabel => _base.copyWith(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    fontStyle: FontStyle.italic,
    letterSpacing: 1.0,
    color: AppColors.textSecondary,
  );

  static TextStyle get title => _base.copyWith(fontSize: 17, fontWeight: FontWeight.w700);

  static TextStyle get subtitle =>
      _base.copyWith(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textSecondary);

  static TextStyle get body => _base.copyWith(fontSize: 15, fontWeight: FontWeight.w500);

  static TextStyle get bodyMedium => _base.copyWith(fontSize: 13.5, fontWeight: FontWeight.w500);

  static TextStyle get label => _base.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700);

  static TextStyle get caption =>
      _base.copyWith(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textSecondary);

  static TextStyle get button => _base.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w800,
    fontStyle: FontStyle.italic,
    letterSpacing: 1.2,
  );

  /// Big numeric value (stats, KPI counters).
  static TextStyle get number => _base.copyWith(
    fontSize: 26,
    fontWeight: FontWeight.w800,
    fontStyle: FontStyle.italic,
    letterSpacing: 0.5,
  );
}
