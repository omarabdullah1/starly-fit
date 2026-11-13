import 'package:flutter/material.dart';

/// Central color palette for the Starly Fit HUD design language
/// (dark navy surfaces + neon cyan glow).
class AppColors {
  AppColors._();

  // ── Brand / Primary ─────────────────────────────────────────────
  /// Neon cyan used for primary actions, active states and glows.
  static const Color primary = Color(0xFF2BE4F4);

  /// Deeper cyan used as the gradient end of primary buttons.
  static const Color primaryDeep = Color(0xFF12B5D6);

  /// Muted cyan for inactive progress segments and outlines.
  static const Color primaryMuted = Color(0xFF1B5C6B);

  /// Translucent cyan used behind selected chips / tabs.
  static const Color primarySoft = Color(0x1F2BE4F4);

  /// Glow color for neon shadows.
  static const Color glow = Color(0x662BE4F4);

  // ── Neutrals / Surfaces ─────────────────────────────────────────
  /// Deep navy app background.
  static const Color background = Color(0xFF070D16);

  /// Slightly raised background used for gradients and the nav bar.
  static const Color backgroundRaised = Color(0xFF0C1522);

  /// Card surface.
  static const Color surface = Color(0xFF111B28);

  /// Elevated surface (inputs, tiles inside cards).
  static const Color surfaceHigh = Color(0xFF172333);

  /// Subtle border used across cards and inputs.
  static const Color border = Color(0xFF1F2D3D);

  /// Brighter border used for focused / highlighted cards.
  static const Color borderBright = Color(0xFF2A3B4F);

  /// Background grid lines.
  static const Color gridLine = Color(0xFF0F1B29);

  // ── Typography ──────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFFEAF2FA);
  static const Color textSecondary = Color(0xFF8A9BB0);
  static const Color textHint = Color(0xFF5A6B80);

  /// Text drawn on top of the cyan primary gradient.
  static const Color onPrimary = Color(0xFF04222A);

  // ── Semantic ────────────────────────────────────────────────────
  static const Color success = Color(0xFF3DDC97);
  static const Color warning = Color(0xFFFFB547);
  static const Color danger = Color(0xFFFF5C7A);
  static const Color info = Color(0xFF4C8DFF);
  static const Color gold = Color(0xFFFFD166);
  static const Color violet = Color(0xFF9B7BFF);

  // ── Gradients ───────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF4DF0FA), primaryDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF142131), Color(0xFF0E1723)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFF0B1422), background],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
