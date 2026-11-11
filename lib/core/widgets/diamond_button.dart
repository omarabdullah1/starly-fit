import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_colors.dart';

/// Rotated-square glowing action button from the HUD design.
class DiamondButton extends StatefulWidget {
  const DiamondButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size,
    this.filled = true,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final double? size;
  final bool filled;
  final String? tooltip;

  @override
  State<DiamondButton> createState() => _DiamondButtonState();
}

class _DiamondButtonState extends State<DiamondButton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size ?? 46.r;
    final button = GestureDetector(
      onTap: widget.onPressed == null
          ? null
          : () {
              HapticFeedback.mediumImpact();
              widget.onPressed!();
            },
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) => Transform.rotate(
          angle: math.pi / 4,
          child: Container(
            width: s,
            height: s,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8.r),
              gradient: widget.filled ? AppColors.primaryGradient : null,
              color: widget.filled ? null : AppColors.surfaceHigh,
              border: widget.filled ? null : Border.all(color: AppColors.borderBright),
              boxShadow: widget.filled
                  ? [BoxShadow(color: AppColors.glow, blurRadius: 10 + 10 * _pulse.value)]
                  : null,
            ),
            child: Transform.rotate(angle: -math.pi / 4, child: child),
          ),
        ),
        child: Icon(
          widget.icon,
          size: s * 0.42,
          color: widget.filled ? AppColors.onPrimary : AppColors.textPrimary,
        ),
      ),
    );
    return widget.tooltip == null ? button : Tooltip(message: widget.tooltip!, child: button);
  }
}
