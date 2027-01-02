import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../../l10n/app_text.dart';

/// 学习报告分享卡片
/// 固定竖版 360x640，通过 screenshot 包导出为图片分享
/// 配色固定为「浅色纸感 + 薄荷绿强调」，不跟随系统深浅色模式：
/// 导出图片会发送到微信/相册，与接收方手机主题无关，固定浅色在任意背景下都干净得体
class StudyReportCard extends StatelessWidget {
  final String periodLabel;
  final int totalWords;
  final int durationSeconds;
  final int streakDays;
  final int studyDays;
  final List<int> weeklyData;

  const StudyReportCard({
    super.key,
    required this.periodLabel,
    required this.totalWords,
    required this.durationSeconds,
    required this.streakDays,
    required this.studyDays,
    required this.weeklyData,
  });

  // 固定品牌色板（与 App 图标及主题一致）
  static const Color _bg = Color(0xFFF4FAF8);
  static const Color _ink = Color(0xFF173B36);
  static const Color _inkSub = Color(0xFF6E938D);
  static const Color _inkFaint = Color(0xFFA6C2BC);
  static const Color _mint = Color(0xFF2AAE9A);
  static const Color _mintDeep = Color(0xFF178E7D);
  static const Color _mintPale = Color(0xFFE3F4F0);
  static const Color _line = Color(0xFFE0EDE9);
  static const Color _track = Color(0xFFEDF6F3);
  static const Color _barZero = Color(0xFFD6EAE5);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 360,
      height: 640,
      color: _bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 顶部品牌色细条
          const SizedBox(
            height: 6,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF55D0BC), Color(0xFF178E7D)],
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 12),
                  _buildPeriodBadge(),
                  const SizedBox(height: 14),
                  _buildHero(),
                  const SizedBox(height: 12),
                  _buildSecondaryStats(),
                  const SizedBox(height: 12),
                  _buildTrendChart(),
                  const Spacer(),
                  _buildFooter(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  TextStyle _text(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = _ink,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      fontFamily: AppTheme.getFontFamily(),
      letterSpacing: letterSpacing,
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _line, width: 1),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.asset(
              'assets/images/app_icon.png',
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(width: 11),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('闪卡单词'), style: _text(19, weight: FontWeight.w700)),
            const SizedBox(height: 1),
            Text(
              'FLASH MEMO',
              style: _text(
                9.5,
                weight: FontWeight.w600,
                color: _mintDeep.withValues(alpha: 0.75),
                letterSpacing: 1.1,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPeriodBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _mintPale,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        periodLabel,
        style: _text(12, weight: FontWeight.w600, color: _mintDeep),
      ),
    );
  }

  /// 主数据区：唯一的大面积薄荷绿，承载最重要的「学习单词」与「学习时长」
  Widget _buildHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF55D0BC), Color(0xFF2AAE9A), Color(0xFF1E9A87)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.menu_book_rounded, size: 15, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                tr('学习单词'),
                style: _text(12, color: Colors.white.withValues(alpha: 0.9)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$totalWords',
                style: _text(
                  42,
                  weight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                tr('词'),
                style: _text(15, color: Colors.white.withValues(alpha: 0.85)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.22)),
          const SizedBox(height: 11),
          Row(
            children: [
              Icon(
                Icons.schedule_rounded,
                size: 14,
                color: Colors.white.withValues(alpha: 0.8),
              ),
              const SizedBox(width: 6),
              Text(
                tr('学习时长'),
                style: _text(12, color: Colors.white.withValues(alpha: 0.85)),
              ),
              const Spacer(),
              Text(
                _formatDuration(durationSeconds),
                style: _text(16, weight: FontWeight.w600, color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 次要指标：两张浅白小卡，弱化视觉权重
  Widget _buildSecondaryStats() {
    return Row(
      children: [
        Expanded(
          child: _buildMiniStat(
            icon: Icons.local_fire_department_rounded,
            label: tr('连续打卡'),
            value: '$streakDays',
            unit: tr('天'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMiniStat(
            icon: Icons.calendar_month_rounded,
            label: tr('学习天数'),
            value: '$studyDays',
            unit: tr('天'),
          ),
        ),
      ],
    );
  }

  Widget _buildMiniStat({
    required IconData icon,
    required String label,
    required String value,
    required String unit,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: _mint),
              const SizedBox(width: 6),
              Text(label, style: _text(11, color: _inkSub)),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value, style: _text(24, weight: FontWeight.w700)),
              const SizedBox(width: 3),
              Text(unit, style: _text(12, color: _inkSub)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrendChart() {
    if (weeklyData.isEmpty) return const SizedBox.shrink();

    final maxValue = weeklyData.reduce((a, b) => a > b ? a : b);
    final count = weeklyData.length;
    final isCompact = count > 7;
    final now = DateTime.now();
    DateTime dateAt(int i) => now.subtract(Duration(days: count - 1 - i));
    final labels = List.generate(
      count,
      (i) => isCompact ? '' : _weekdayLabel(dateAt(i).weekday),
    );
    // 30 天模式只在首/中/尾标完整日期，避免跨月时出现零散的日号
    final compactDates = isCompact
        ? [
            '${dateAt(0).month}/${dateAt(0).day}',
            '${dateAt(count ~/ 2).month}/${dateAt(count ~/ 2).day}',
            '${dateAt(count - 1).month}/${dateAt(count - 1).day}',
          ]
        : const <String>[];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                isCompact ? tr('近30天学习趋势') : tr('近7天学习趋势'),
                style: _text(12.5, weight: FontWeight.w600),
              ),
              const Spacer(),
              Text(
                tr('最高 {value} 词', {'value': '$maxValue'}),
                style: _text(10.5, color: _inkSub),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(count, (index) {
              final value = weeklyData[index];
              final ratio = maxValue > 0 ? value / maxValue : 0.0;
              final barWidth = isCompact ? 3.0 : 10.0;
              return Expanded(
                child: Column(
                  children: [
                    SizedBox(
                      height: 62,
                      child: Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          Container(
                            width: barWidth,
                            height: 62,
                            decoration: BoxDecoration(
                              color: _track,
                              borderRadius: BorderRadius.circular(barWidth / 2),
                            ),
                          ),
                          Container(
                            width: barWidth,
                            height: 6 + ratio * 50,
                            decoration: BoxDecoration(
                              color: value > 0
                                  ? _mint
                                      .withValues(alpha: 0.55 + ratio * 0.45)
                                  : _barZero,
                              borderRadius: BorderRadius.circular(barWidth / 2),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isCompact) ...[
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 14,
                        child: labels[index].isNotEmpty
                            ? Text(labels[index], style: _text(10.5, color: _inkSub))
                            : null,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$value',
                        style: _text(
                          10,
                          weight: FontWeight.w600,
                          color: value > 0 ? _mintDeep : _inkFaint,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ),
          if (isCompact) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: compactDates
                  .map((d) => Text(d, style: _text(10, color: _inkSub)))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(height: 1, color: _line),
        const SizedBox(height: 13),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('每天进步一点点'),
                    style: _text(14, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    tr('用闪卡单词坚持学习，让记忆更高效'),
                    style: _text(11, color: _inkSub),
                  ),
                ],
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: Image.asset(
                'assets/images/app_icon.png',
                width: 34,
                height: 34,
                fit: BoxFit.cover,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) {
      return '${hours}h$minutes';
    }
    return '${minutes}min';
  }

  String _weekdayLabel(int weekday) {
    final labels = [tr('一'), tr('二'), tr('三'), tr('四'), tr('五'), tr('六'), tr('日')];
    return labels[weekday - 1];
  }
}
