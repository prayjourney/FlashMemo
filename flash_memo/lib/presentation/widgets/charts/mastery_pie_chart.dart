import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../../l10n/app_text.dart';

/// 单词掌握度分布饼图
/// 基于 review status 展示不同状态的单词占比
class MasteryPieChart extends StatelessWidget {
  final Map<String, int> distribution;

  const MasteryPieChart({
    super.key,
    required this.distribution,
  });

  Map<String, String> get _statusLabels => {
    'new': tr('未学习'),
    'learning': tr('学习中'),
    'review': tr('复习中'),
    'relearn': tr('需重学'),
  };

  static const Map<String, Color> _statusColors = {
    'new': AppTheme.gray,
    'learning': AppTheme.orange,
    'review': AppTheme.green,
    'relearn': AppTheme.red,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (distribution.isEmpty) {
      return Center(child: Text(tr('暂无数据')));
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
                  title: percentage >= 0.05
                      ? '${(percentage * 100).toStringAsFixed(0)}%'
                      : '',
                  radius: 50,
                  titleStyle: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  badgeWidget: null,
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
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '$label: ${entry.value}',
                  style: theme.textTheme.labelSmall,
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}
