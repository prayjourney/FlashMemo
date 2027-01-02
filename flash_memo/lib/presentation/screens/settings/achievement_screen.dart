import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../data/repositories/study_log_repository.dart';
import '../../../domain/services/achievement_service.dart';
import '../../widgets/app_ui.dart';
import '../../../../l10n/app_text.dart';

/// 成就展示页面
/// 展示所有成就的定义、解锁状态和当前进度
class AchievementScreen extends ConsumerStatefulWidget {
  const AchievementScreen({super.key});

  @override
  ConsumerState<AchievementScreen> createState() => _AchievementScreenState();
}

class _AchievementScreenState extends ConsumerState<AchievementScreen> {
  final AchievementService _achievementService = AchievementService();
  final StudyLogRepository _studyLogRepository = StudyLogRepository();

  List<String> _unlockedKeys = [];
  int _totalWords = 0;
  int _streakDays = 0;
  int _totalStudyDays = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final unlocked = await _achievementService.checkUnlockedAchievements();
      final totalWords = await _studyLogRepository.getTotalWordsStudied();
      final streak = await _studyLogRepository.getStreakDays();
      final totalDays = await _studyLogRepository.getTotalStudyDays();

      if (mounted) {
        setState(() {
          _unlockedKeys = unlocked;
          _totalWords = totalWords;
          _streakDays = streak;
          _totalStudyDays = totalDays;
          _isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      AppLogger.e('加载成就数据失败', error: e, stackTrace: stackTrace);
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// 将成就 key 映射到图标数据
  IconData _getIconData(String key) {
    switch (key) {
      case 'first_study':
        return CupertinoIcons.book_fill;
      case 'streak_7':
        return CupertinoIcons.flame_fill;
      case 'streak_30':
        return CupertinoIcons.star_fill;
      case 'words_100':
        return CupertinoIcons.textformat_123;
      case 'words_1000':
        return CupertinoIcons.rocket_fill;
      default:
        return CupertinoIcons.star_fill;
    }
  }

  /// 将成就 key 映射到图标颜色
  Color _getIconColor(String key) {
    switch (key) {
      case 'first_study':
        return AppTheme.blue;
      case 'streak_7':
        return AppTheme.orange;
      case 'streak_30':
        return AppTheme.pink;
      case 'words_100':
        return AppTheme.green;
      case 'words_1000':
        return AppTheme.purple;
      default:
        return AppTheme.blue;
    }
  }

  /// 获取当前进度值（用于显示还差多少）
  int _getCurrentProgress(String key) {
    switch (key) {
      case 'first_study':
      case 'streak_7':
      case 'streak_30':
        return _streakDays;
      case 'words_100':
      case 'words_1000':
        return _totalWords;
      default:
        return 0;
    }
  }

  /// 获取目标值
  int _getTargetValue(String key) {
    switch (key) {
      case 'first_study':
        return 1;
      case 'streak_7':
        return 7;
      case 'streak_30':
        return 30;
      case 'words_100':
        return 100;
      case 'words_1000':
        return 1000;
      default:
        return 1;
    }
  }

  /// 获取进度提示文本
  String _getProgressText(String key, bool isUnlocked) {
    if (isUnlocked) return tr('已解锁');
    final current = _getCurrentProgress(key);
    final target = _getTargetValue(key);
    final remaining = target - current;
    if (key == 'first_study') {
      return tr('开始学习即可解锁');
    }
    if (key.startsWith('streak_')) {
      return tr('还差 {count} 天', {'count': '$remaining'});
    }
    return tr('还差 {count} 词', {'count': '$remaining'});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final achievements = _achievementService.achievements;
    final unlockedCount = _unlockedKeys.length;
    final totalCount = achievements.length;

    return AppSubPageScaffold(
      title: tr('我的成就'),
      body: _isLoading
          ? const Center(child: CupertinoActivityIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSectionHeader(
                      tr('成就概览'),
                      padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
                    ),
                    _buildProgressOverview(
                      theme,
                      unlockedCount: unlockedCount,
                      totalCount: totalCount,
                    ),
                    AppSectionHeader(tr('全部成就')),
                    _buildAchievementGrid(theme, achievements),
                  ],
                ),
              ),
            ),
    );
  }

  /// 构建顶部进度概览卡片
  Widget _buildProgressOverview(
    ThemeData theme, {
    required int unlockedCount,
    required int totalCount,
  }) {
    final progress = totalCount > 0 ? unlockedCount / totalCount : 0.0;
    final primaryColor = theme.colorScheme.primary;

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$unlockedCount',
                style: theme.textTheme.displayLarge?.copyWith(
                  color: primaryColor,
                ),
              ),
              Text(
                ' / $totalCount',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppTheme.textSecondary(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            tr('已解锁成就'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppTheme.textSecondary(context),
            ),
          ),
          const SizedBox(height: 16),
          AppProgressBar(value: progress, height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: AppHairline(),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildSnapshotItem(
                context,
                icon: CupertinoIcons.book_fill,
                color: AppTheme.blue,
                label: tr('累计学习'),
                value: '$_totalWords',
                unit: tr('词'),
              ),
              _buildSnapshotItem(
                context,
                icon: CupertinoIcons.flame_fill,
                color: AppTheme.orange,
                label: tr('连续打卡'),
                value: '$_streakDays',
                unit: tr('天'),
              ),
              _buildSnapshotItem(
                context,
                icon: CupertinoIcons.calendar,
                color: AppTheme.green,
                label: tr('学习天数'),
                value: '$_totalStudyDays',
                unit: tr('天'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSnapshotItem(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String label,
    required String value,
    required String unit,
  }) {
    final theme = Theme.of(context);
    return Column(
      children: [
        AppIconBadge(icon: icon, color: color, size: 32, iconSize: 15),
        const SizedBox(height: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 2),
            Text(
              unit,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: AppTheme.textSecondary(context),
          ),
        ),
      ],
    );
  }

  /// 构建成就网格
  Widget _buildAchievementGrid(
    ThemeData theme,
    Map<String, Map<String, dynamic>> achievements,
  ) {
    final entries = achievements.entries.toList();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.88,
      ),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        final key = entry.key;
        final data = entry.value;
        final isUnlocked = _unlockedKeys.contains(key);
        final iconData = _getIconData(key);
        final iconColor = _getIconColor(key);
        final progressText = _getProgressText(key, isUnlocked);
        final current = _getCurrentProgress(key);
        final target = _getTargetValue(key);
        final progress = (current / target).clamp(0.0, 1.0);

        return _buildAchievementCard(
          theme,
          key: key,
          title: data['title'] as String? ?? key,
          description: data['description'] as String? ?? '',
          iconData: iconData,
          iconColor: iconColor,
          isUnlocked: isUnlocked,
          progressText: progressText,
          progress: progress,
        );
      },
    );
  }

  Widget _buildAchievementCard(
    ThemeData theme, {
    required String key,
    required String title,
    required String description,
    required IconData iconData,
    required Color iconColor,
    required bool isUnlocked,
    required String progressText,
    required double progress,
  }) {
    final lockedColor = AppTheme.textTertiary(context);

    return AppCard(
      padding: const EdgeInsets.all(14),
      borderColor: isUnlocked
          ? iconColor.withValues(alpha: 0.35)
          : null,
      borderWidth: isUnlocked ? 1.2 : 0.5,
      shadow: isUnlocked,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              AppIconBadge(
                icon: iconData,
                color: isUnlocked ? iconColor : lockedColor,
                size: 52,
                iconSize: 25,
                radius: 15,
              ),
              if (isUnlocked)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: iconColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppTheme.surface(context),
                        width: 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      CupertinoIcons.checkmark,
                      size: 9,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              color: isUnlocked
                  ? AppTheme.textPrimary(context)
                  : AppTheme.textSecondary(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppTheme.textSecondary(context),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          if (!isUnlocked) ...[
            AppProgressBar(
              value: progress,
              height: 5,
              color: iconColor.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 6),
          ],
          Text(
            progressText,
            style: theme.textTheme.labelMedium?.copyWith(
              color: isUnlocked ? iconColor : AppTheme.textSecondary(context),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
