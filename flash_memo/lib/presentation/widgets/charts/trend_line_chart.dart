import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/study_log_repository.dart';
import '../../../../l10n/app_text.dart';

/// 近30天学习趋势折线图
/// 展示每日学习总量（新学+复习）的变化趋势
class TrendLineChart extends StatelessWidget {
  final List<DailyStudyStat> data;

  const TrendLineChart({
    super.key,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = AppTheme.isLight(context);
    final color = theme.colorScheme.primary;

    if (data.isEmpty) {
      return Center(child: Text(tr('暂无数据')));
    }

    final maxValue = data.map((d) => d.totalWords).reduce((a, b) => a > b ? a : b);
    final topY = ((maxValue ~/ 5) + 1) * 5;

    final spots = List.generate(data.length, (index) {
      return FlSpot(index.toDouble(), data[index].totalWords.toDouble());
    });

    return AspectRatio(
      aspectRatio: 2.2,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: topY.toDouble(),
          lineTouchData: LineTouchData(
            enabled: true,
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (touchedSpots) {
                return touchedSpots.map((spot) {
                  final stat = data[spot.x.toInt()];
                  return LineTooltipItem(
                    '${stat.label}\n总量: ${stat.totalWords}',
                    theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: isLight ? Colors.white : Colors.black,
                    ) ?? const TextStyle(),
                  );
                }).toList();
              },
            ),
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
                interval: (data.length ~/ 5).clamp(1, data.length).toDouble(),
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
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.3,
              barWidth: 2.5,
              color: color,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, bar, index) {
                  return FlDotCirclePainter(
                    radius: 3,
                    color: color,
                    strokeWidth: 1.5,
                    strokeColor: theme.scaffoldBackgroundColor,
                  );
                },
              ),
              belowBarData: BarAreaData(
                show: true,
                color: color.withValues(alpha: 0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
