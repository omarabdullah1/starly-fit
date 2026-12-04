import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_colors.dart';

/// Gradient glass card with a hairline border; [highlighted] adds the
/// cyan outline + glow used for selected / important tiles.
class HudCard extends StatelessWidget {
  const HudCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.highlighted = false,
    this.accent,
    this.radius,
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final bool highlighted;

  /// Optional left accent bar color.
  final Color? accent;
  final double? radius;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius ?? 12.r);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: AppColors.cardGradient,
        border: Border.all(
          color: highlighted ? AppColors.primary : AppColors.border,
          width: highlighted ? 1.2 : 1,
        ),
        boxShadow: highlighted ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.22), blurRadius: 16)] : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          splashColor: AppColors.primarySoft,
          highlightColor: AppColors.primarySoft,
          child: Stack(
            children: [
              if (accent != null)
                Positioned(
                  left: 0,
                  top: 10.h,
                  bottom: 10.h,
                  child: Container(
                    width: 3,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: [BoxShadow(color: accent!, blurRadius: 6)],
                    ),
                  ),
                ),
              Padding(padding: padding ?? EdgeInsets.all(14.r), child: child),
            ],
          ),
        ),
      ),
    );
  }
}
