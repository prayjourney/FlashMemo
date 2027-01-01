import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// 学习报告分享卡片
/// 固定竖版比例，适合微信朋友圈分享
/// 设计为独立 Widget，通过 Screenshot 包捕获为图片
class StudyReportCard extends StatelessWidget {
  final String periodLabel; // 例如 "本周学习报告" / "本月学习报告"
  final int totalWords;
  final int durationSeconds;
  final int streakDays;
  final int studyDays;
  final List<int> weeklyData; // 近7天每日学习单词数

  const StudyReportCard({
    super.key,
    required this.periodLabel,
    required this.totalWords,
    required this.durationSeconds,
    required this.streakDays,
    required this.studyDays,
    required this.weeklyData,
  });

  @override
  Widget build(BuildContext context) {
    // 固定卡片尺寸：按 9:16 比例，逻辑像素 360 x 640
    // 实际输出图片通过 pixelRatio 控制清晰度
    return Container(
      width: 360,
      height: 640,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1E3A5F),
            Color(0xFF2D5A87),
            Color(0xFF3D7AB5),
          ],
        ),
      ),
      child: Stack(
        children: [
          // 背景装饰圆
          Positioned(
            top: -60,
            right: -40,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.04),
              ),
            ),
          ),
          Positioned(
            bottom: 80,
            left: -50,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.03),
              ),
            ),
          ),
          // 内容
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 顶部品牌区
                _buildHeader(),
                const SizedBox(height: 48),
                // 主数据大字
                _buildMainStats(),
                const SizedBox(height: 40),
                // 学习趋势迷你柱状图
                _buildTrendChart(),
                const Spacer(),
                // 底部 Slogan
                _buildFooter(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: const Icon(
                CupertinoIcons.bolt_fill,
                color: AppTheme.orange,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'FlashMemo',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w500,
                color: Colors.white,
                letterSpacing: -0.02,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            periodLabel,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.85),
              fontFamily: AppTheme.getFontFamily(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMainStats() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatItem(
                value: '$totalWords',
                unit: '词',
                label: '学习单词',
                icon: CupertinoIcons.book_fill,
                iconColor: AppTheme.green,
              ),
            ),
            Expanded(
              child: _buildStatItem(
                value: _formatDuration(durationSeconds),
                unit: '',
                label: '学习时长',
                icon: CupertinoIcons.time,
                iconColor: AppTheme.orange,
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            Expanded(
              child: _buildStatItem(
                value: '$streakDays',
                unit: '天',
                label: '连续打卡',
                icon: CupertinoIcons.flame_fill,
                iconColor: AppTheme.red,
              ),
            ),
            Expanded(
              child: _buildStatItem(
                value: '$studyDays',
                unit: '天',
                label: '学习天数',
                icon: CupertinoIcons.calendar,
                iconColor: AppTheme.blue,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatItem({
    required String value,
    required String unit,
    required String label,
    required IconData icon,
    required Color iconColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: iconColor, size: 14),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.6),
                fontFamily: AppTheme.getFontFamily(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w500,
                color: Colors.white,
                letterSpacing: -0.02,
                height: 1.1,
              ),
            ),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(
                unit,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.7),
                  fontFamily: AppTheme.getFontFamily(),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildTrendChart() {
    if (weeklyData.isEmpty) return const SizedBox.shrink();

    final maxValue = weeklyData.reduce((a, b) => a > b ? a : b);
    final safeMax = maxValue < 1 ? 1 : maxValue;
    final count = weeklyData.length;
    final isCompact = count > 7;

    // 生成日期标签
    final now = DateTime.now();
    final labels = List.generate(count, (i) {
      final d = now.subtract(Duration(days: count - 1 - i));
      if (isCompact) {
        // 30天模式：每5天显示一个日期号
        return i % 5 == 0 ? '${d.day}' : '';
      }
      // 7天模式：显示星期
      return _weekdayLabel(d.weekday);
    });

    // 根据数据量调整柱子尺寸
    final barWidth = isCompact ? 3.0 : 6.0;
    final itemWidth = isCompact ? 8.0 : 24.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isCompact ? '近30天学习趋势' : '近7天学习趋势',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.5),
            fontFamily: AppTheme.getFontFamily(),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(count, (index) {
            final value = index < weeklyData.length ? weeklyData[index] : 0;
            final ratio = value / safeMax;
            return SizedBox(
              width: itemWidth,
              child: Column(
                children: [
                  // 柱状条
                  Container(
                    width: itemWidth,
                    height: 60,
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: barWidth,
                      height: 8 + ratio * 52,
                      decoration: BoxDecoration(
                        color: value > 0
                            ? AppTheme.green.withValues(alpha: 0.7 + ratio * 0.3)
                            : Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // 标签
                  SizedBox(
                    height: 10,
                    child: labels[index].isNotEmpty
                        ? Text(
                            labels[index],
                            style: TextStyle(
                              fontSize: isCompact ? 8 : 10,
                              color: Colors.white.withValues(alpha: 0.45),
                              fontFamily: AppTheme.getFontFamily(),
                            ),
                          )
                        : null,
                  ),
                  // 数值（仅7天模式显示）
                  if (!isCompact)
                    Text(
                      '$value',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: value > 0 ? 0.7 : 0.3),
                      ),
                    )
                  else
                    const SizedBox(height: 10),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 2,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(1),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '每天进步一点点',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w500,
            color: Colors.white,
            letterSpacing: -0.01,
            fontFamily: AppTheme.getFontFamily(),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '用 FlashMemo 坚持学习，让记忆更高效',
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withValues(alpha: 0.5),
            fontFamily: AppTheme.getFontFamily(),
          ),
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
    const labels = ['一', '二', '三', '四', '五', '六', '日'];
    return labels[weekday - 1];
  }
}
