import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/animation_config_provider.dart';
import '../../../core/theme/app_theme.dart';

/// 学习完成页面
/// 展示本次学习成果：学习时长、新学单词数、复习单词数、连续打卡天数
class StudyCompleteScreen extends ConsumerStatefulWidget {
  final String deckName;
  final int wordsNew;
  final int wordsReviewed;
  final int durationSeconds;
  final int streakDays;
  final bool isFirstStudyToday;

  const StudyCompleteScreen({
    super.key,
    required this.deckName,
    required this.wordsNew,
    required this.wordsReviewed,
    required this.durationSeconds,
    required this.streakDays,
    required this.isFirstStudyToday,
  });

  @override
  ConsumerState<StudyCompleteScreen> createState() => _StudyCompleteScreenState();
}

class _StudyCompleteScreenState extends ConsumerState<StudyCompleteScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _streakAnimController;
  late final Animation<double> _streakScaleAnim;

  @override
  void initState() {
    super.initState();
    final config = ref.read(animationConfigProvider).config;
    _streakAnimController = AnimationController(
      vsync: this,
      duration: config.streakScaleDuration,
    );
    _streakScaleAnim = CurvedAnimation(
      parent: _streakAnimController,
      curve: config.streakScaleCurve,
    );
    if (widget.isFirstStudyToday) {
      Future.delayed(config.completeElementDelay + const Duration(milliseconds: 300), () {
        if (mounted) _streakAnimController.forward();
      });
    }
  }

  @override
  void dispose() {
    _streakAnimController.dispose();
    super.dispose();
  }

  /// 检测是否达到里程碑天数
  String? _getMilestoneText() {
    final streak = widget.streakDays;
    if (streak == 7) return '坚持一周了，太棒了！';
    if (streak == 14) return '两周不间断，毅力惊人！';
    if (streak == 30) return '连续一个月，你做到了！';
    if (streak == 60) return '两个月坚持，习惯已成！';
    if (streak == 100) return '百天大关，令人敬佩！';
    if (streak == 365) return '整整一年，你是传奇！';
    return null;
  }

  /// 格式化时长为 mm:ss
  String _formatDuration(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final milestone = _getMilestoneText();

    return Scaffold(
      appBar: AppBar(
        title: const Text('学习完成'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: MediaQuery.of(context).size.height -
                  kToolbarHeight -
                  MediaQuery.of(context).padding.top -
                  MediaQuery.of(context).padding.bottom -
                  48,
            ),
            child: IntrinsicHeight(
              child: Column(
                children: [
                  const SizedBox(height: 32),

                  // 完成图标
                  Icon(
                    CupertinoIcons.checkmark_seal_fill,
                    size: 80,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 24),

                  // 标题
                  Text(
                    '太棒了！',
                    style: theme.textTheme.displayMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '今日学习已完成',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: isLight
                          ? AppTheme.lightTextSecondary
                          : AppTheme.darkTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // 统计卡片
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: isLight
                          ? Border.all(
                              color: AppTheme.lightTextSecondary.withOpacity(0.08),
                              width: 0.5,
                            )
                          : Border.all(
                              color: Colors.white.withOpacity(0.06),
                              width: 0.5,
                            ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          widget.deckName,
                          style: theme.textTheme.headlineLarge,
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            _buildStatItem(
                              theme: theme,
                              icon: CupertinoIcons.book,
                              label: '新学单词',
                              value: '${widget.wordsNew}',
                              color: const Color(0xFF34C759),
                            ),
                            _buildStatItem(
                              theme: theme,
                              icon: CupertinoIcons.arrow_2_circlepath,
                              label: '复习单词',
                              value: '${widget.wordsReviewed}',
                              color: const Color(0xFF007AFF),
                            ),
                            _buildStatItem(
                              theme: theme,
                              icon: CupertinoIcons.time,
                              label: '学习时长',
                              value: _formatDuration(widget.durationSeconds),
                              color: const Color(0xFFFF9500),
                            ),
                          ],
                        ),
                        const Divider(height: 32),

                        // 连续打卡区域
                        if (widget.isFirstStudyToday)
                          ScaleTransition(
                            scale: _streakScaleAnim,
                            child: _buildStreakContent(theme, isLight, milestone),
                          )
                        else
                          _buildStreakContent(theme, isLight, milestone),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // 返回按钮
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoButton.filled(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      child: const Text('返回首页'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStreakContent(
    ThemeData theme,
    bool isLight,
    String? milestone,
  ) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFFF3B30).withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                CupertinoIcons.flame_fill,
                color: Color(0xFFFF3B30),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '连续打卡',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: isLight
                        ? AppTheme.lightTextSecondary
                        : AppTheme.darkTextSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${widget.streakDays}',
                      style: theme.textTheme.displayMedium?.copyWith(
                        color: const Color(0xFFFF3B30),
                        fontSize: 28,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '天',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: isLight
                            ? AppTheme.lightTextSecondary
                            : AppTheme.darkTextSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        if (widget.isFirstStudyToday) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFF3B30).withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '今日打卡成功 +1',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFFFF3B30).withOpacity(0.9),
              ),
            ),
          ),
        ],
        if (milestone != null) ...[
          const SizedBox(height: 10),
          Text(
            milestone,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ],
    );
  }

  /// 统计项
  Widget _buildStatItem({
    required ThemeData theme,
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: theme.textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 22,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }
}
