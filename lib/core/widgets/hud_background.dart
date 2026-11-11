import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Animated "game HUD" backdrop: navy gradient, fine scan lines, perspective
/// light rails and pulsing nodes.
class HudBackground extends StatefulWidget {
  const HudBackground({super.key, required this.child, this.rails = true});

  final Widget child;

  /// Draw the diagonal perspective rails (disable on dense screens).
  final bool rails;

  @override
  State<HudBackground> createState() => _HudBackgroundState();
}

class _HudBackgroundState extends State<HudBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) => CustomPaint(
                painter: _HudPainter(t: _ctrl.value, rails: widget.rails),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _HudPainter extends CustomPainter {
  _HudPainter({required this.t, required this.rails});

  final double t;
  final bool rails;

  @override
  void paint(Canvas canvas, Size size) {
    // Fine horizontal scan lines.
    final scan = Paint()
      ..color = AppColors.gridLine
      ..strokeWidth = 1;
    for (double y = 0; y < size.height; y += 4) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), scan);
    }

    if (!rails) return;

    // Perspective rails converging to a vanishing point.
    final vp = Offset(size.width / 2, size.height * 0.32);
    final rail = Paint()
      ..strokeWidth = 1
      ..shader = LinearGradient(
        colors: [
          AppColors.primary.withValues(alpha: 0.0),
          AppColors.primary.withValues(alpha: 0.22),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Offset.zero & size);
    for (final fx in [-0.9, -0.25, 1.25, 1.9]) {
      canvas.drawLine(vp, Offset(size.width * fx, size.height), rail);
    }

    // Pulsing nodes travelling along the side rails.
    final glow = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    final core = Paint()..color = AppColors.primary.withValues(alpha: 0.9);
    for (var i = 0; i < 2; i++) {
      final p = (t + i * 0.5) % 1.0;
      final eased = math.pow(p, 1.6).toDouble();
      final target = Offset(size.width * (i == 0 ? -0.25 : 1.25), size.height);
      final pos = Offset.lerp(vp, target, eased)!;
      final r = 2 + 3 * eased;
      canvas.drawCircle(pos, r * 2.2, glow);
      canvas.drawCircle(pos, r, core);
    }
  }

  @override
  bool shouldRepaint(covariant _HudPainter old) => old.t != t || old.rails != rails;
}
