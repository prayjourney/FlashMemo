import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/study_log_repository.dart';
import '../../../../l10n/app_text.dart';

/// 学习时长柱状图
/// 展示每日学习时长（分钟），适合近7天或近30天视图
class DurationBarChart extends StatelessWidget {
  final List<DailyStudyStat> data;

  const DurationBarChart({
    super.key,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = AppTheme.isLight(context);
    const color = AppTheme.orange;

    if (data.isEmpty) {
      return Center(child: Text(tr('暂无数据')));
    }

    final maxDuration = data
        .map((d) => d.durationSeconds)
        .reduce((a, b) => a > b ? a : b);
    final maxMinutes = (maxDuration / 60).ceil();
    final topY = ((maxMinutes ~/ 5) + 1) * 5;

    return AspectRatio(
      aspectRatio: 1.8,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: topY.toDouble(),
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final stat = data[groupIndex];
                final minutes = (stat.durationSeconds / 60).ceil();
                final hours = stat.durationSeconds ~/ 3600;
                final remMin = (stat.durationSeconds % 3600) ~/ 60;
                String timeText;
                if (hours > 0) {
                  timeText = tr('{hours}小时{remMin}分钟', {'hours': '$hours', 'remMin': '$remMin'});
                } else {
                  timeText = tr('{minutes}分钟', {'minutes': '$minutes'});
                }
                return BarTooltipItem(
                  timeText,
                  theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: isLight ? Colors.white : Colors.black,
                  ) ?? const TextStyle(),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: topY > 10 ? (topY ~/ 4).toDouble() : 1,
                getTitlesWidget: (value, meta) {
                  if (value >= meta.max - 0.001) {
                    return const SizedBox();
                  }
                  return Text(
                    tr('{value}分', {'value': '${value.toInt()}'}),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 9,
                      color: value == 0
                          ? AppTheme.textTertiary(context)
                          : null,
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= data.length) return const SizedBox();
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      data[index].label,
                      style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
                    ),
                  );
                },
              ),
            ),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: topY > 10 ? (topY ~/ 4).toDouble() : 1,
            getDrawingHorizontalLine: (value) {
              return FlLine(
                color: value == 0
                    ? AppTheme.blue
                    : theme.dividerColor.withValues(alpha: 0.25),
                strokeWidth: 1,
              );
            },
          ),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(data.length, (index) {
            final stat = data[index];
            final minutes = stat.durationSeconds / 60;
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: minutes,
                  color: color,
                  width: 10,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
