import 'package:flutter/material.dart';

/// Central color palette for the GYMICS dark-charcoal & gold HUD design language.
class AppColors {
  AppColors._();

  // ── Brand / Primary (Amber Gold from GYMICS identity) ───────────
  /// Vibrant amber-gold used for primary actions, active states and glows.
  static const Color primary = Color(0xFFFFB800);

  /// Deeper amber used as the gradient end of primary buttons.
  static const Color primaryDeep = Color(0xFFD48800);

  /// Muted amber-bronze for inactive progress segments and outlines.
  static const Color primaryMuted = Color(0xFF5C4308);

  /// Translucent gold used behind selected chips / tabs.
  static const Color primarySoft = Color(0x1FFFB800);

  /// Glow color for gold shadows.
  static const Color glow = Color(0x66FFB800);

  // ── Neutrals / Surfaces (Obsidian & Matte Charcoal) ─────────────
  /// Deep obsidian app background.
  static const Color background = Color(0xFF0A0A0C);

  /// Slightly raised charcoal used for gradients and the nav bar.
  static const Color backgroundRaised = Color(0xFF111115);

  /// Card surface.
  static const Color surface = Color(0xFF16161B);

  /// Elevated surface (inputs, tiles inside cards).
  static const Color surfaceHigh = Color(0xFF1E1E25);

  /// Subtle border used across cards and inputs.
  static const Color border = Color(0xFF2B2B34);

  /// Brighter border used for focused / highlighted cards.
  static const Color borderBright = Color(0xFF3E3E4A);

  /// Background grid / scan lines.
  static const Color gridLine = Color(0xFF141418);

  // ── Typography ──────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA0A0AC);
  static const Color textHint = Color(0xFF686874);

  /// Text drawn on top of the gold primary gradient.
  static const Color onPrimary = Color(0xFF0A0A0C);

  // ── Semantic ────────────────────────────────────────────────────
  static const Color success = Color(0xFF3DDC97);
  static const Color warning = Color(0xFFFFB800);
  static const Color danger = Color(0xFFFF5C7A);
  static const Color info = Color(0xFF4C8DFF);
  static const Color gold = Color(0xFFFFD166);
  static const Color violet = Color(0xFF9B7BFF);

  // ── Gradients ───────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFFFD447), primaryDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF1B1B21), Color(0xFF121216)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFF141418), background],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
