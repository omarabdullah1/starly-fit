import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/body_math.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../data/models/body_metric.dart';

/// Field selector + neon line chart of a member's body metrics over time.
class MetricChartCard extends StatefulWidget {
  const MetricChartCard({super.key, required this.metrics});

  /// Any order; sorted ascending internally.
  final List<BodyMetric> metrics;

  @override
  State<MetricChartCard> createState() => _MetricChartCardState();
}

class _MetricChartCardState extends State<MetricChartCard> {
  int _field = 0;

  @override
  Widget build(BuildContext context) {
    final field = MetricField.values[_field];
    final points = [...widget.metrics]..sort((a, b) => a.date.compareTo(b.date));
    final data = points
        .where((m) => field.read(m) != null)
        .map((m) => (m.date, field.read(m)!))
        .toList();

    final first = data.isEmpty ? null : data.first.$2;
    final last = data.isEmpty ? null : data.last.$2;
    final delta = first == null || last == null ? null : last - first;
    final good = delta == null || delta == 0
        ? null
        : field.higherIsBetter
        ? delta > 0
        : delta < 0;

    return Column(
      children: [
        HudChipBar(
          padding: EdgeInsets.zero,
          options: [for (final f in MetricField.values) f.label],
          selected: _field,
          onChanged: (i) => setState(() => _field = i),
        ),
        SizedBox(height: 10.h),
        HudCard(
          padding: EdgeInsets.fromLTRB(12.w, 14.h, 16.w, 10.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    BodyMath.fmt(last),
                    style: AppTypography.number.copyWith(color: AppColors.primary),
                  ),
                  SizedBox(width: 4.w),
                  Padding(
                    padding: EdgeInsets.only(bottom: 4.h),
                    child: Text(field.unit, style: AppTypography.caption),
                  ),
                  const Spacer(),
                  if (delta != null && good != null)
                    Text(
                      '${delta > 0 ? '▲' : '▼'} ${delta.abs().toStringAsFixed(1)} ${field.unit}',
                      style: AppTypography.label.copyWith(
                        color: good ? AppColors.success : AppColors.danger,
                      ),
                    ),
                ],
              ),
              SizedBox(height: 12.h),
              SizedBox(
                height: 170.h,
                child: data.length < 2
                    ? Center(
                        child: Text(
                          data.isEmpty
                              ? 'No ${field.label} data yet'
                              : 'Add one more entry to see the trend',
                          style: AppTypography.caption,
                        ),
                      )
                    : _Chart(data: data),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Chart extends StatelessWidget {
  const _Chart({required this.data});

  final List<(DateTime, double)> data;

  @override
  Widget build(BuildContext context) {
    final spots = [for (var i = 0; i < data.length; i++) FlSpot(i.toDouble(), data[i].$2)];
    final values = data.map((e) => e.$2);
    final minY = values.reduce((a, b) => a < b ? a : b);
    final maxY = values.reduce((a, b) => a > b ? a : b);
    final pad = ((maxY - minY).abs() * 0.2).clamp(0.5, double.infinity);
    final step = (data.length / 4).ceil().clamp(1, 1000);

    return LineChart(
      LineChartData(
        minY: minY - pad,
        maxY: maxY + pad,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: AppColors.border, strokeWidth: 1, dashArray: [4, 4]),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (v, meta) => Text(
                v.toStringAsFixed(v.abs() >= 100 ? 0 : 1),
                style: AppTypography.caption.copyWith(fontSize: 9.5),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 22,
              getTitlesWidget: (v, meta) {
                final i = v.toInt();
                if (i < 0 || i >= data.length || i % step != 0) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    DateX.short(data[i].$1),
                    style: AppTypography.caption.copyWith(fontSize: 9.5),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.surfaceHigh,
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  '${BodyMath.fmt(s.y)}\n${DateX.short(data[s.x.toInt()].$1)}',
                  AppTypography.label.copyWith(color: AppColors.primary),
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            preventCurveOverShooting: true,
            color: AppColors.primary,
            barWidth: 3,
            shadow: const Shadow(color: AppColors.glow, blurRadius: 8),
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, _, _, _) => FlDotCirclePainter(
                radius: 3.5,
                color: AppColors.background,
                strokeColor: AppColors.primary,
                strokeWidth: 2,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.28),
                  AppColors.primary.withValues(alpha: 0.0),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }
}
