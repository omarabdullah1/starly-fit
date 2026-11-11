import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';

/// Horizontal day picker. [isOff] dims trainer days off; [dotCount] shows
/// booked sessions as small dots.
class DayStrip extends StatefulWidget {
  const DayStrip({
    super.key,
    required this.days,
    required this.selected,
    required this.onSelect,
    this.isOff,
    this.dotCount,
  });

  final List<DateTime> days;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;
  final bool Function(DateTime day)? isOff;
  final int Function(DateTime day)? dotCount;

  @override
  State<DayStrip> createState() => _DayStripState();
}

class _DayStripState extends State<DayStrip> {
  late final ScrollController _ctrl;

  @override
  void initState() {
    super.initState();
    final idx = widget.days.indexWhere((d) => DateX.sameDay(d, widget.selected));
    _ctrl = ScrollController(
      initialScrollOffset: (idx.clamp(0, 999) * 62.0 - 40).clamp(0, double.infinity),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final today = DateX.today();
    return SizedBox(
      height: 78.h,
      child: ListView.separated(
        controller: _ctrl,
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        itemCount: widget.days.length,
        separatorBuilder: (_, _) => SizedBox(width: 8.w),
        itemBuilder: (context, i) {
          final d = widget.days[i];
          final sel = DateX.sameDay(d, widget.selected);
          final off = widget.isOff?.call(d) ?? false;
          final dots = widget.dotCount?.call(d) ?? 0;
          final isToday = DateX.sameDay(d, today);
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              widget.onSelect(d);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 54.w,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10.r),
                gradient: sel ? AppColors.primaryGradient : null,
                color: sel ? null : AppColors.surface,
                border: Border.all(
                  color: sel
                      ? Colors.transparent
                      : isToday
                      ? AppColors.primaryMuted
                      : AppColors.border,
                ),
                boxShadow: sel ? const [BoxShadow(color: AppColors.glow, blurRadius: 14)] : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateX.dayName(d).toUpperCase(),
                    style: AppTypography.hudLabel.copyWith(
                      color: sel ? AppColors.onPrimary : AppColors.textSecondary,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    '${d.day}',
                    style: AppTypography.number.copyWith(
                      fontSize: 20,
                      color: sel
                          ? AppColors.onPrimary
                          : off
                          ? AppColors.textHint
                          : AppColors.textPrimary,
                      decoration: off ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var k = 0; k < dots.clamp(0, 4); k++)
                        Container(
                          width: 4,
                          height: 4,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: sel ? AppColors.onPrimary : AppColors.primary,
                          ),
                        ),
                      if (dots == 0) const SizedBox(height: 4),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
