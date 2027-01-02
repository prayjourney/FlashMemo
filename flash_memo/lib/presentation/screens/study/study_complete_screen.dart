import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/animation_config_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../widgets/app_ui.dart';
import '../../../../l10n/app_text.dart';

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
    if (streak == 7) return tr('坚持一周了，太棒了！');
    if (streak == 14) return tr('两周不间断，毅力惊人！');
    if (streak == 30) return tr('连续一个月，你做到了！');
    if (streak == 60) return tr('两个月坚持，习惯已成！');
    if (streak == 100) return tr('百天大关，令人敬佩！');
    if (streak == 365) return tr('整整一年，你是传奇！');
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
    final primary = theme.colorScheme.primary;
    final milestone = _getMilestoneText();

    return Scaffold(
      body: Column(
        children: [
          AppTopBar(title: tr('学习完成'), showBack: false),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 24,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        children: [
                          const SizedBox(height: 44),

                          // 完成图标
                          Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.10),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              CupertinoIcons.checkmark_seal_fill,
                              size: 50,
                              color: primary,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // 标题
                          Text(
                            tr('太棒了！'),
                            style: theme.textTheme.displayMedium?.copyWith(
                              color: primary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            tr('今日学习已完成'),
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: AppTheme.textSecondary(context),
                            ),
                          ),
                          const SizedBox(height: 32),

                          // 统计卡片
                          AppCard(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                Text(
                                  widget.deckName,
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 22),
                                Row(
                                  children: [
                                    _buildStatItem(
                                      context: context,
                                      icon: CupertinoIcons.book,
                                      label: tr('新学单词'),
                                      value: '${widget.wordsNew}',
                                      color: AppTheme.green,
                                    ),
                                    _buildStatItem(
                                      context: context,
                                      icon: CupertinoIcons.arrow_2_circlepath,
                                      label: tr('复习单词'),
                                      value: '${widget.wordsReviewed}',
                                      color: AppTheme.blue,
                                    ),
                                    _buildStatItem(
                                      context: context,
                                      icon: CupertinoIcons.time,
                                      label: tr('学习时长'),
                                      value: _formatDuration(
                                          widget.durationSeconds),
                                      color: AppTheme.orange,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                const AppHairline(),
                                const SizedBox(height: 20),

                                // 连续打卡区域
                                if (widget.isFirstStudyToday)
                                  ScaleTransition(
                                    scale: _streakScaleAnim,
                                    child: _buildStreakContent(
                                        context, milestone),
                                  )
                                else
                                  _buildStreakContent(context, milestone),
                              ],
                            ),
                          ),

                          const Spacer(),
                          const SizedBox(height: 32),

                          // 返回按钮
                          AppPrimaryButton(
                            label: tr('返回首页'),
                            height: 54,
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakContent(BuildContext context, String? milestone) {
    final theme = Theme.of(context);
    final secondary = AppTheme.textSecondary(context);

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const AppIconBadge(
              icon: CupertinoIcons.flame_fill,
              color: AppTheme.orange,
              size: 40,
              iconSize: 22,
            ),
            const SizedBox(width: 12),
            Text(
              tr('连续打卡'),
              style: theme.textTheme.bodyLarge?.copyWith(color: secondary),
            ),
            const SizedBox(width: 4),
            Text(
              '${widget.streakDays}',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppTheme.orange,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              tr('天'),
              style: theme.textTheme.bodyLarge?.copyWith(color: secondary),
            ),
          ],
        ),
        if (widget.isFirstStudyToday) ...[
          const SizedBox(height: 12),
          AppChip(
            label: tr('今日打卡成功 +1'),
            icon: CupertinoIcons.checkmark_alt,
            color: AppTheme.orange,
          ),
        ],
        if (milestone != null) ...[
          const SizedBox(height: 12),
          Text(
            milestone,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ],
    );
  }

  /// 统计项
  Widget _buildStatItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          AppIconBadge(icon: icon, color: color, size: 38, iconSize: 19),
          const SizedBox(height: 10),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
