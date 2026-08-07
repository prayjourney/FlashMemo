import 'dart:math' show exp;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/logger.dart';
import '../../../data/repositories/review_repository.dart';

/// 遗忘曲线可视化页面
/// 展示艾宾浩斯遗忘曲线理论、SM-2 间隔增长、以及用户实际记忆状态
class ForgettingCurveScreen extends ConsumerStatefulWidget {
  const ForgettingCurveScreen({super.key});

  @override
  ConsumerState<ForgettingCurveScreen> createState() => _ForgettingCurveScreenState();
}

class _ForgettingCurveScreenState extends ConsumerState<ForgettingCurveScreen> {
  final ReviewRepository _reviewRepository = ReviewRepository();

  bool _isLoading = true;
  Map<String, dynamic> _reviewStats = {};
  Map<String, int> _intervalDistribution = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final stats = await _reviewRepository.getReviewStats();
      final distribution = await _reviewRepository.getIntervalDistribution();

      if (mounted) {
        setState(() {
          _reviewStats = stats;
          _intervalDistribution = distribution;
          _isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      AppLogger.e('加载遗忘曲线数据失败', error: e, stackTrace: stackTrace);
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final isMinimal = ref.watch(themeProvider).themeMode == AppThemeMode.minimal;

    return Scaffold(
      body: Stack(
        children: [
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SafeArea(
                  child: RefreshIndicator(
                    onRefresh: _loadData,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 72, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 记忆概览
                          _buildSectionTitle(theme, isMinimal, '记忆概览'),
                          const SizedBox(height: 12),
                          // 记忆健康度概览
                          _buildHealthCard(theme, isLight),
                          const SizedBox(height: 32),

                          // 理论遗忘曲线
                          _buildSectionTitle(theme, isMinimal, '艾宾浩斯遗忘曲线'),
                          const SizedBox(height: 8),
                          _buildSubtitle(
                            theme,
                            '记忆保留率随时间的自然衰退规律',
                          ),
                          const SizedBox(height: 12),
                          _buildForgettingCurveChart(theme, isLight),
                          const SizedBox(height: 32),

                          // SM-2 间隔增长
                          _buildSectionTitle(theme, isMinimal, 'SM-2 间隔增长'),
                          const SizedBox(height: 8),
                          _buildSubtitle(
                            theme,
                            '每次正确复习后，下次复习间隔的增长趋势',
                          ),
                          const SizedBox(height: 12),
                          _buildIntervalGrowthChart(theme, isLight),
                          const SizedBox(height: 32),

                          // 间隔分布
                          _buildSectionTitle(theme, isMinimal, '单词间隔分布'),
                          const SizedBox(height: 8),
                          _buildSubtitle(
                            theme,
                            '你的单词按复习间隔的分组统计',
                          ),
                          const SizedBox(height: 12),
                          _buildIntervalDistributionChart(theme, isLight),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),
                ),
          // 固定导航栏
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: isLight ? AppTheme.lightBackground : AppTheme.darkBackground,
                  border: Border(
                    bottom: BorderSide(
                      color: isLight ? const Color(0xFFD1D1D6) : const Color(0xFF48484A),
                      width: 1,
                    ),
                  ),
                ),
                child: SizedBox(
                  height: 40,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        '遗忘曲线',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: isLight
                              ? AppTheme.lightTextSecondary
                              : AppTheme.darkTextSecondary,
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: isLight
                                ? theme.colorScheme.primary.withOpacity(0.08)
                                : Colors.white.withOpacity(0.08),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: Icon(
                              CupertinoIcons.back,
                              size: 18,
                              color: isLight
                                  ? theme.colorScheme.primary
                                  : Colors.white,
                            ),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(ThemeData theme, bool isMinimal, String title) {
    return Text(
      title,
      style: theme.textTheme.titleLarge?.copyWith(
        color: isMinimal
            ? theme.colorScheme.primary.withOpacity(0.7)
            : theme.colorScheme.primary,
      ),
    );
  }

  Widget _buildSubtitle(ThemeData theme, String text) {
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
        height: 1.4,
      ),
    );
  }

  /// 记忆健康度卡片
  Widget _buildHealthCard(ThemeData theme, bool isLight) {
    final totalWords = (_reviewStats['total_words'] as num?)?.toInt() ?? 0;
    final avgEaseFactor =
        (_reviewStats['avg_ease_factor'] as num?)?.toDouble() ?? 2.5;
    final avgInterval =
        (_reviewStats['avg_interval'] as num?)?.toDouble() ?? 0;
    final matureWords =
        (_reviewStats['mature_words'] as num?)?.toInt() ?? 0;

    // 健康度评分 (0-100)
    // 基于 avgEaseFactor (越高越好，理想值 2.5+) 和 matureWords 比例
    double healthScore = 0;
    if (totalWords > 0) {
      final easeScore = ((avgEaseFactor - 1.3) / 1.7).clamp(0.0, 1.0) * 50;
      final matureRatio = (matureWords / totalWords).clamp(0.0, 1.0);
      final matureScore = matureRatio * 50;
      healthScore = easeScore + matureScore;
    }

    final healthColor = healthScore >= 70
        ? const Color(0xFF34C759)
        : healthScore >= 40
            ? const Color(0xFFFF9500)
            : const Color(0xFFFF3B30);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildHealthItem(
                  theme,
                  label: '记忆健康度',
                  value: '${healthScore.toInt()}',
                  unit: '分',
                  color: healthColor,
                ),
              ),
              Expanded(
                child: _buildHealthItem(
                  theme,
                  label: '平均简易度',
                  value: avgEaseFactor.toStringAsFixed(2),
                  unit: '',
                  color: theme.colorScheme.primary,
                ),
              ),
              Expanded(
                child: _buildHealthItem(
                  theme,
                  label: '平均间隔',
                  value: avgInterval.toStringAsFixed(0),
                  unit: '天',
                  color: const Color(0xFF5856D6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(
            color: theme.dividerColor.withOpacity(0.3),
            height: 1,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildHealthItem(
                  theme,
                  label: '总单词数',
                  value: '$totalWords',
                  unit: '词',
                  color: theme.colorScheme.primary,
                ),
              ),
              Expanded(
                child: _buildHealthItem(
                  theme,
                  label: '成熟单词',
                  value: '$matureWords',
                  unit: '词',
                  color: const Color(0xFF34C759),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHealthItem(
    ThemeData theme, {
    required String label,
    required String value,
    required String unit,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: color,
                height: 1.2,
              ),
            ),
            const SizedBox(width: 2),
            Text(
              unit,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// 艾宾浩斯遗忘曲线图表
  /// 公式: R = e^(-t/S)，S 为记忆强度
  Widget _buildForgettingCurveChart(ThemeData theme, bool isLight) {
    final color = theme.colorScheme.primary;
    final secondaryColor = const Color(0xFFFF9500);
    final tertiaryColor = const Color(0xFF34C759);

    // 生成 30 天的理论遗忘曲线数据点
    // 三条曲线分别对应不同的记忆强度 S
    final weakSpots = <FlSpot>[];
    final normalSpots = <FlSpot>[];
    final strongSpots = <FlSpot>[];

    for (int day = 0; day <= 30; day++) {
      final t = day.toDouble();
      weakSpots.add(FlSpot(t, _retentionRate(t, 1.0)));
      normalSpots.add(FlSpot(t, _retentionRate(t, 3.0)));
      strongSpots.add(FlSpot(t, _retentionRate(t, 7.0)));
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1.8,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: 30,
                minY: 0,
                maxY: 1.05,
                lineTouchData: LineTouchData(
                  enabled: true,
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final label = spot.barIndex == 0
                            ? '弱记忆'
                            : spot.barIndex == 1
                                ? '普通记忆'
                                : '强记忆';
                        return LineTooltipItem(
                          '第${spot.x.toInt()}天\n$label: ${(spot.y * 100).toStringAsFixed(0)}%',
                          theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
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
                  horizontalInterval: 0.25,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: theme.dividerColor.withOpacity(0.2),
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      interval: 0.25,
                      getTitlesWidget: (value, meta) {
                        if (value >= meta.max - 0.001) {
                          return const SizedBox();
                        }
                        return Text(
                          '${(value * 100).toInt()}%',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      interval: 5,
                      getTitlesWidget: (value, meta) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${value.toInt()}天',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 10,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  // 弱记忆
                  LineChartBarData(
                    spots: weakSpots,
                    isCurved: true,
                    curveSmoothness: 0.4,
                    barWidth: 2,
                    color: secondaryColor.withOpacity(0.5),
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(show: false),
                  ),
                  // 普通记忆
                  LineChartBarData(
                    spots: normalSpots,
                    isCurved: true,
                    curveSmoothness: 0.4,
                    barWidth: 2.5,
                    color: color,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: color.withOpacity(0.08),
                    ),
                  ),
                  // 强记忆
                  LineChartBarData(
                    spots: strongSpots,
                    isCurved: true,
                    curveSmoothness: 0.4,
                    barWidth: 2,
                    color: tertiaryColor.withOpacity(0.6),
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(show: false),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // 图例
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendItem(secondaryColor.withOpacity(0.5), '弱记忆 (S=1)'),
              const SizedBox(width: 16),
              _buildLegendItem(color, '普通记忆 (S=3)'),
              const SizedBox(width: 16),
              _buildLegendItem(tertiaryColor.withOpacity(0.6), '强记忆 (S=7)'),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  /// 记忆保留率公式: R = e^(-t/S)
  double _retentionRate(double time, double strength) {
    return exp(-time / strength).clamp(0.0, 1.0);
  }

  /// SM-2 间隔增长曲线
  Widget _buildIntervalGrowthChart(ThemeData theme, bool isLight) {
    final color = theme.colorScheme.primary;

    // 模拟 SM-2 算法下，不同 easeFactor 的间隔增长
    // easeFactor 2.0, 2.5, 3.0
    final ef20Spots = <FlSpot>[];
    final ef25Spots = <FlSpot>[];
    final ef30Spots = <FlSpot>[];

    // 第1次复习间隔固定为1天
    ef20Spots.add(const FlSpot(1, 1));
    ef25Spots.add(const FlSpot(1, 1));
    ef30Spots.add(const FlSpot(1, 1));

    // 第2次复习间隔固定为6天
    ef20Spots.add(const FlSpot(2, 6));
    ef25Spots.add(const FlSpot(2, 6));
    ef30Spots.add(const FlSpot(2, 6));

    // 第3次及以后: interval *= easeFactor
    double interval20 = 6;
    double interval25 = 6;
    double interval30 = 6;
    for (int rep = 3; rep <= 10; rep++) {
      interval20 *= 2.0;
      interval25 *= 2.5;
      interval30 *= 3.0;
      // 限制最大显示值
      ef20Spots.add(FlSpot(rep.toDouble(), interval20.clamp(0, 365)));
      ef25Spots.add(FlSpot(rep.toDouble(), interval25.clamp(0, 365)));
      ef30Spots.add(FlSpot(rep.toDouble(), interval30.clamp(0, 365)));
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1.8,
            child: LineChart(
              LineChartData(
                minX: 1,
                maxX: 10,
                minY: 0,
                maxY: 370,
                lineTouchData: LineTouchData(
                  enabled: true,
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final label = spot.barIndex == 0
                            ? 'EF=2.0'
                            : spot.barIndex == 1
                                ? 'EF=2.5'
                                : 'EF=3.0';
                        return LineTooltipItem(
                          '第${spot.x.toInt()}次复习\n$label: ${spot.y.toInt()}天',
                          theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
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
                  horizontalInterval: 50,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: theme.dividerColor.withOpacity(0.2),
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      interval: 50,
                      getTitlesWidget: (value, meta) {
                        if (value >= meta.max - 0.001) {
                          return const SizedBox();
                        }
                        return Text(
                          '${value.toInt()}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${value.toInt()}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 10,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: ef20Spots,
                    isCurved: false,
                    barWidth: 2,
                    color: const Color(0xFFFF3B30).withOpacity(0.5),
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, bar, index) {
                        return FlDotCirclePainter(
                          radius: 3,
                          color: const Color(0xFFFF3B30).withOpacity(0.5),
                          strokeWidth: 0,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(show: false),
                  ),
                  LineChartBarData(
                    spots: ef25Spots,
                    isCurved: false,
                    barWidth: 2.5,
                    color: color,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, bar, index) {
                        return FlDotCirclePainter(
                          radius: 3.5,
                          color: color,
                          strokeWidth: 1.5,
                          strokeColor: theme.scaffoldBackgroundColor,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: color.withOpacity(0.1),
                    ),
                  ),
                  LineChartBarData(
                    spots: ef30Spots,
                    isCurved: false,
                    barWidth: 2,
                    color: const Color(0xFF34C759).withOpacity(0.6),
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, bar, index) {
                        return FlDotCirclePainter(
                          radius: 3,
                          color: const Color(0xFF34C759).withOpacity(0.6),
                          strokeWidth: 0,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(show: false),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendItem(
                const Color(0xFFFF3B30).withOpacity(0.5),
                'EF=2.0 (困难)',
              ),
              const SizedBox(width: 16),
              _buildLegendItem(color, 'EF=2.5 (默认)'),
              const SizedBox(width: 16),
              _buildLegendItem(
                const Color(0xFF34C759).withOpacity(0.6),
                'EF=3.0 (轻松)',
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  /// 用户单词间隔分布柱状图
  Widget _buildIntervalDistributionChart(ThemeData theme, bool isLight) {
    final color = theme.colorScheme.primary;

    if (_intervalDistribution.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(child: Text('暂无数据')),
      );
    }

    // 定义顺序和标签
    final orderedKeys = ['new', '1d', '7d', '30d', '30d+'];
    final labels = {
      'new': '新词',
      '1d': '1天内',
      '7d': '1-7天',
      '30d': '7-30天',
      '30d+': '30天+',
    };

    final maxCount = _intervalDistribution.values.reduce((a, b) => a > b ? a : b);
    final topY = ((maxCount ~/ 5) + 1) * 5;

    final barGroups = <BarChartGroupData>[];
    for (int i = 0; i < orderedKeys.length; i++) {
      final key = orderedKeys[i];
      final count = _intervalDistribution[key] ?? 0;
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: count.toDouble(),
              color: color.withOpacity(0.8),
              width: 28,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(4),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1.8,
            child: BarChart(
              BarChartData(
                maxY: topY.toDouble(),
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final key = orderedKeys[groupIndex];
                      final label = labels[key] ?? key;
                      return BarTooltipItem(
                        '$label\n${rod.toY.toInt()} 词',
                        theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isLight ? Colors.white : Colors.black,
                        ) ?? const TextStyle(),
                      );
                    },
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: topY > 10 ? (topY ~/ 4).toDouble() : 1,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: theme.dividerColor.withOpacity(0.2),
                      strokeWidth: 1,
                    );
                  },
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
                          value.toInt().toString(),
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= orderedKeys.length) {
                          return const SizedBox();
                        }
                        final key = orderedKeys[index];
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            labels[key] ?? key,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 10,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: barGroups,
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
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
          label,
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    );
  }
}
