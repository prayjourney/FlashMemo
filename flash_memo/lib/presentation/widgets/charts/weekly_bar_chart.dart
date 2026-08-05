import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/study_log_repository.dart';

/// 近7天学习量分组柱状图
/// 展示每天的新学单词数 vs 复习单词数
class WeeklyBarChart extends StatelessWidget {
  final List<DailyStudyStat> data;
  final bool isLight;

  const WeeklyBarChart({
    super.key,
    required this.data,
    required this.isLight,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxValue = data.isEmpty
        ? 1
        : data
            .map((d) => d.wordsNew + d.wordsReviewed)
            .reduce((a, b) => a > b ? a : b);
    final topY = ((maxValue ~/ 5) + 1) * 5;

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
                final label = rodIndex == 0 ? '新学' : '复习';
                final value = rodIndex == 0 ? stat.wordsNew : stat.wordsReviewed;
                return BarTooltipItem(
                  '$label: $value',
                  theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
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
                reservedSize: 28,
                interval: topY > 10 ? (topY ~/ 4).toDouble() : 1,
                getTitlesWidget: (value, meta) {
                  if (value >= meta.max - 0.001) {
                    return const SizedBox();
                  }
                  return Text(
                    value.toInt().toString(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      color: value == 0
                          ? (isLight ? AppTheme.lightTextTertiary : AppTheme.darkTextTertiary)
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
                    ? const Color(0xFF007AFF)
                    : theme.dividerColor.withOpacity(0.25),
                strokeWidth: 1,
              );
            },
          ),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(data.length, (index) {
            final stat = data[index];
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: stat.wordsNew.toDouble(),
                  color: const Color(0xFF34C759),
                  width: 8,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                ),
                BarChartRodData(
                  toY: stat.wordsReviewed.toDouble(),
                  color: theme.colorScheme.primary,
                  width: 8,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
