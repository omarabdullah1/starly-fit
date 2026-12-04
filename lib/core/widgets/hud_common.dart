import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../features/auth/data/models/user_role.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'neon_button.dart';

/// Staggered entrance animation used across lists and dashboards.
extension HudEntrance on Widget {
  Widget hudIn([int index = 0]) => animate(delay: (40 * index).ms)
      .fadeIn(duration: 320.ms, curve: Curves.easeOut)
      .slideY(begin: 0.12, end: 0, duration: 320.ms, curve: Curves.easeOutCubic);
}

/// "LOCKER            7/30 >" section title.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.trailing, this.onTap, this.padding});

  final String title;
  final String? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? EdgeInsets.symmetric(vertical: 10.h),
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            Text(title.toUpperCase(), style: AppTypography.hudTitle),
            const Spacer(),
            if (trailing != null)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5.r),
                  border: Border.all(color: AppColors.borderBright),
                ),
                child: Text(trailing!, style: AppTypography.caption),
              ),
            if (onTap != null)
              Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary, size: 22.r),
          ],
        ),
      ),
    );
  }
}

/// Status pill ("APPROVED", "1:1", "3/5").
class HudBadge extends StatelessWidget {
  const HudBadge({super.key, required this.text, this.color = AppColors.primary, this.icon});

  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(5.r),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 11.r, color: color), SizedBox(width: 4.w)],
          Text(
            text.toUpperCase(),
            style: AppTypography.hudLabel.copyWith(fontSize: 9.5, color: color),
          ),
        ],
      ),
    );
  }
}

/// Initials avatar bubble tinted by gender.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.initials,
    this.gender = Gender.male,
    this.size,
    this.online = false,
  });

  final String initials;
  final Gender gender;
  final double? size;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final s = size ?? 44.r;
    final tint = gender == Gender.female ? AppColors.violet : AppColors.primary;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: s,
          height: s,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8.r),
            gradient: LinearGradient(
              colors: [tint.withValues(alpha: 0.35), AppColors.surfaceHigh],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: tint.withValues(alpha: 0.5)),
          ),
          child: Text(initials, style: AppTypography.hudTitle.copyWith(fontSize: s * 0.34)),
        ),
        if (online)
          Positioned(
            top: -2,
            left: -2,
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: AppColors.glow, blurRadius: 6)],
              ),
            ),
          ),
      ],
    );
  }
}

/// Clean geometric 2D crest (replaces the removed 3D avatar stage).
class GymicsCrest extends StatelessWidget {
  const GymicsCrest({
    super.key,
    required this.initials,
    this.badge,
    this.subtitle,
    this.size = 124,
  });

  final String initials;
  final String? badge;
  final String? subtitle;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              colors: [Color(0xFF282210), AppColors.surface, AppColors.background],
              stops: [0.0, 0.7, 1.0],
            ),
            border: Border.all(color: AppColors.primary, width: 2),
            boxShadow: const [BoxShadow(color: AppColors.glow, blurRadius: 22)],
          ),
          alignment: Alignment.center,
          child: Container(
            width: size * 0.8,
            height: size * 0.8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: AppTypography.hudDisplay.copyWith(
                fontSize: size * 0.3,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
        if (badge != null) ...[
          SizedBox(height: 10.h),
          HudBadge(text: badge!, icon: Icons.bolt_rounded),
        ],
        if (subtitle != null) ...[
          SizedBox(height: 4.h),
          Text(subtitle!, style: AppTypography.caption),
        ],
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32.r),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                  padding: EdgeInsets.all(18.r),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primarySoft,
                    border: Border.all(color: AppColors.primaryMuted),
                  ),
                  child: Icon(icon, size: 34.r, color: AppColors.primary),
                )
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scaleXY(begin: 1, end: 1.06, duration: 1400.ms, curve: Curves.easeInOut),
            SizedBox(height: 16.h),
            Text(title.toUpperCase(), style: AppTypography.hudTitle, textAlign: TextAlign.center),
            if (message != null) ...[
              SizedBox(height: 6.h),
              Text(message!, style: AppTypography.subtitle, textAlign: TextAlign.center),
            ],
            if (action != null) ...[
              SizedBox(height: 18.h),
              NeonButton(label: action!, onPressed: onAction, expand: false),
            ],
          ],
        ),
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.4)),
  );
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: Icons.wifi_tethering_error_rounded,
    title: 'Something went wrong',
    message: message,
    action: onRetry == null ? null : 'Retry',
    onAction: onRetry,
  );
}

/// Label-above-input field in the HUD style.
class HudField extends StatelessWidget {
  const HudField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: AppTypography.hudLabel),
          SizedBox(height: 6.h),
          child,
        ],
      ),
    );
  }
}

/// Compact key/value tile ("Weekly goal  DONE").
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.icon,
    this.color = AppColors.primary,
    this.delta,
    this.deltaGoodWhenNegative = false,
  });

  final String label;
  final String value;
  final String? unit;
  final IconData? icon;
  final Color color;
  final double? delta;
  final bool deltaGoodWhenNegative;

  @override
  Widget build(BuildContext context) {
    Color? deltaColor;
    if (delta != null && delta != 0) {
      final good = deltaGoodWhenNegative ? delta! < 0 : delta! > 0;
      deltaColor = good ? AppColors.success : AppColors.danger;
    }
    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[Icon(icon, size: 14.r, color: color), SizedBox(width: 6.w)],
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value,
                  style: AppTypography.number.copyWith(fontSize: 22, color: color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (unit != null) ...[
                SizedBox(width: 4.w),
                Padding(
                  padding: EdgeInsets.only(bottom: 3.h),
                  child: Text(unit!, style: AppTypography.caption),
                ),
              ],
            ],
          ),
          if (deltaColor != null) ...[
            SizedBox(height: 2.h),
            Text(
              '${delta! > 0 ? '+' : ''}${delta!.toStringAsFixed(1)} since start',
              style: AppTypography.caption.copyWith(color: deltaColor, fontSize: 10.5),
            ),
          ],
        ],
      ),
    );
  }
}

void showHudSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
              color: error ? AppColors.danger : AppColors.primary,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}

Future<bool> confirmHud(
  BuildContext context, {
  required String title,
  required String message,
  String confirm = 'Confirm',
  bool danger = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title.toUpperCase(), style: AppTypography.hudTitle),
      content: Text(message, style: AppTypography.bodyMedium),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('CANCEL')),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(
            foregroundColor: danger ? AppColors.danger : AppColors.primary,
          ),
          child: Text(confirm.toUpperCase()),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Notification-like card with an icon tile ("SUCCESS! The invitation was sent").
class HudNotice extends StatelessWidget {
  const HudNotice({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.color = AppColors.primary,
    this.actions,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color color;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10.r),
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.16), AppColors.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(12.r),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38.r,
                  height: 38.r,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Icon(icon, color: color, size: 20.r),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title.toUpperCase(),
                        style: AppTypography.hudTitle.copyWith(fontSize: 13.5),
                      ),
                      SizedBox(height: 3.h),
                      Text(message, style: AppTypography.caption),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (actions != null) ...[const Divider(), actions!],
        ],
      ),
    );
  }
}
