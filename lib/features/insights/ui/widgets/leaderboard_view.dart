import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../data/models/insights.dart';

/// Podium (top 3) + ranked list.
class LeaderboardView extends StatelessWidget {
  const LeaderboardView({super.key, required this.entries, this.limit, this.onTap});

  final List<LeaderboardEntry> entries;
  final int? limit;
  final ValueChanged<LeaderboardEntry>? onTap;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 20.h),
        child: Text('No data yet', style: AppTypography.caption, textAlign: TextAlign.center),
      );
    }
    final list = limit == null ? entries : entries.take(limit!).toList();
    final podium = list.take(3).toList();
    final rest = list.skip(3).toList();
    return Column(
      children: [
        _Podium(entries: podium),
        SizedBox(height: 10.h),
        for (var i = 0; i < rest.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: 8.h),
            child: _RankRow(rank: i + 4, entry: rest[i], onTap: onTap).hudIn(i),
          ),
      ],
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium({required this.entries});

  final List<LeaderboardEntry> entries;

  @override
  Widget build(BuildContext context) {
    // Visual order: 2nd, 1st, 3rd.
    final order = <int>[1, 0, 2].where((i) => i < entries.length).toList();
    const heights = [120.0, 90.0, 70.0];
    const colors = [AppColors.gold, Color(0xFFC0CCDA), Color(0xFFD19A66)];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final i in order)
          Expanded(
            child: Column(
              children: [
                InitialsAvatar(
                  initials: _initials(entries[i].name),
                  gender: entries[i].gender,
                  size: i == 0 ? 54.r : 44.r,
                ),
                SizedBox(height: 6.h),
                Text(
                  entries[i].name.split(' ').first,
                  style: AppTypography.label,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${entries[i].score} pts',
                  style: AppTypography.caption.copyWith(color: colors[i]),
                ),
                SizedBox(height: 6.h),
                Container(
                  height: heights[i].h,
                  margin: EdgeInsets.symmetric(horizontal: 6.w),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(10.r)),
                    gradient: LinearGradient(
                      colors: [colors[i].withValues(alpha: 0.4), AppColors.surface],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    border: Border.all(color: colors[i].withValues(alpha: 0.6)),
                    boxShadow: [
                      BoxShadow(color: colors[i].withValues(alpha: 0.25), blurRadius: 14),
                    ],
                  ),
                  alignment: Alignment.topCenter,
                  padding: EdgeInsets.only(top: 10.h),
                  child: Text(
                    '${i + 1}',
                    style: AppTypography.hudDisplay.copyWith(color: colors[i], fontSize: 28),
                  ),
                ).animate().scaleY(
                  begin: 0,
                  end: 1,
                  alignment: Alignment.bottomCenter,
                  duration: 600.ms,
                  delay: (150 * (2 - i)).ms,
                  curve: Curves.easeOutBack,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({required this.rank, required this.entry, this.onTap});

  final int rank;
  final LeaderboardEntry entry;
  final ValueChanged<LeaderboardEntry>? onTap;

  @override
  Widget build(BuildContext context) {
    return HudCard(
      onTap: onTap == null ? null : () => onTap!(entry),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      child: Row(
        children: [
          SizedBox(
            width: 28.w,
            child: Text('#$rank', style: AppTypography.hudLabel.copyWith(color: AppColors.primary)),
          ),
          InitialsAvatar(initials: _initials(entry.name), gender: entry.gender, size: 34.r),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.name, style: AppTypography.label),
                Text(
                  [
                    if (entry.subtitle != null) entry.subtitle!,
                    if (entry.fatDelta != null)
                      'Fat ${entry.fatDelta! > 0 ? '+' : ''}${entry.fatDelta}%',
                    if (entry.muscleDelta != null)
                      'Muscle ${entry.muscleDelta! > 0 ? '+' : ''}${entry.muscleDelta}kg',
                  ].join(' · '),
                  style: AppTypography.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Text('${entry.score}', style: AppTypography.hudTitle.copyWith(color: AppColors.primary)),
        ],
      ),
    );
  }
}

String _initials(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .take(2)
    .map((p) => p.isEmpty ? '' : p[0].toUpperCase())
    .join();
