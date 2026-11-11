import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

enum NeonVariant { primary, ghost, danger }

/// Glowing gradient button with a press-scale micro-interaction.
class NeonButton extends StatefulWidget {
  const NeonButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.variant = NeonVariant.primary,
    this.expand = true,
    this.height,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final NeonVariant variant;
  final bool expand;
  final double? height;

  @override
  State<NeonButton> createState() => _NeonButtonState();
}

class _NeonButtonState extends State<NeonButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  @override
  Widget build(BuildContext context) {
    final isPrimary = widget.variant == NeonVariant.primary;
    final isDanger = widget.variant == NeonVariant.danger;
    final fg = isPrimary
        ? AppColors.onPrimary
        : isDanger
        ? AppColors.danger
        : AppColors.textPrimary;

    final decoration = BoxDecoration(
      borderRadius: BorderRadius.circular(8.r),
      gradient: isPrimary && _enabled ? AppColors.primaryGradient : null,
      color: isPrimary ? (_enabled ? null : AppColors.primaryMuted) : AppColors.surfaceHigh,
      border: isPrimary
          ? null
          : Border.all(
              color: isDanger ? AppColors.danger.withValues(alpha: 0.6) : AppColors.borderBright,
            ),
      boxShadow: isPrimary && _enabled
          ? [
              BoxShadow(
                color: AppColors.glow,
                blurRadius: _pressed ? 8 : 18,
                spreadRadius: _pressed ? 0 : 1,
              ),
            ]
          : null,
    );

    final content = widget.loading
        ? SizedBox(
            width: 20.r,
            height: 20.r,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 18.r, color: fg),
                SizedBox(width: 8.w),
              ],
              Flexible(
                child: Text(
                  widget.label.toUpperCase(),
                  style: AppTypography.button.copyWith(color: fg),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
        onTap: _enabled
            ? () {
                HapticFeedback.lightImpact();
                widget.onPressed!();
              }
            : null,
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1,
          duration: const Duration(milliseconds: 110),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: widget.height ?? 50.h,
            width: widget.expand ? double.infinity : null,
            padding: EdgeInsets.symmetric(horizontal: 18.w),
            alignment: Alignment.center,
            decoration: decoration,
            child: content,
          ),
        ),
      ),
    );
  }
}
