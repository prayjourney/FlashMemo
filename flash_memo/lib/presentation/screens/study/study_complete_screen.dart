import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../data/repositories/study_log_repository.dart';

/// 学习完成页面
/// 展示本次学习成果：学习时长、新学单词数、复习单词数、连续打卡天数
class StudyCompleteScreen extends StatefulWidget {
  final String deckName;
  final int wordsNew;
  final int wordsReviewed;
  final int durationSeconds;

  const StudyCompleteScreen({
    super.key,
    required this.deckName,
    required this.wordsNew,
    required this.wordsReviewed,
    required this.durationSeconds,
  });

  @override
  State<StudyCompleteScreen> createState() => _StudyCompleteScreenState();
}

class _StudyCompleteScreenState extends State<StudyCompleteScreen> {
  final StudyLogRepository _studyLogRepository = StudyLogRepository();
  int _streakDays = 0;

  @override
  void initState() {
    super.initState();
    _loadStreak();
  }

  Future<void> _loadStreak() async {
    try {
      final streak = await _studyLogRepository.getStreakDays();
      if (mounted) {
        setState(() {
          _streakDays = streak;
        });
      }
    } catch (e, stackTrace) {
      AppLogger.e('加载连续打卡天数失败', error: e, stackTrace: stackTrace);
    }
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('学习完成'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          CupertinoIcons.flame_fill,
                          color: Color(0xFFFF3B30),
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '连续打卡',
                          style: theme.textTheme.bodyLarge,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$_streakDays 天',
                          style: theme.textTheme.headlineLarge?.copyWith(
                            color: const Color(0xFFFF3B30),
                          ),
                        ),
                      ],
                    ),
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
