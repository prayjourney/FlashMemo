import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

/// 单词掌握度分布饼图
/// 基于 review status 展示不同状态的单词占比
class MasteryPieChart extends StatelessWidget {
  final Map<String, int> distribution;
  final bool isLight;

  const MasteryPieChart({
    super.key,
    required this.distribution,
    required this.isLight,
  });

  static const Map<String, String> _statusLabels = {
    'new': '未学习',
    'learning': '学习中',
    'review': '复习中',
    'relearn': '需重学',
  };

  static const Map<String, Color> _statusColors = {
    'new': Color(0xFF8E8E93),
    'learning': Color(0xFFFF9500),
    'review': Color(0xFF34C759),
    'relearn': Color(0xFFFF3B30),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (distribution.isEmpty) {
      return const Center(child: Text('暂无数据'));
    }

    final total = distribution.values.reduce((a, b) => a + b);
    final entries = distribution.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      children: [
        AspectRatio(
          aspectRatio: 1.6,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 36,
              sections: entries.map((entry) {
                final percentage = total > 0 ? entry.value / total : 0;
                final color = _statusColors[entry.key] ?? theme.colorScheme.primary;
                return PieChartSectionData(
                  color: color,
                  value: entry.value.toDouble(),
                  title: '${(percentage * 100).toStringAsFixed(0)}%',
                  radius: 50,
                  titleStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isLight ? Colors.white : Colors.black,
                  ),
                  badgeWidget: percentage > 0.05
                      ? null
                      : const SizedBox(),
                );
              }).toList(),
              pieTouchData: PieTouchData(
                enabled: true,
                touchCallback: (event, pieTouchResponse) {},
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: entries.map((entry) {
            final color = _statusColors[entry.key] ?? theme.colorScheme.primary;
            final label = _statusLabels[entry.key] ?? entry.key;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '$label: ${entry.value}',
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}
