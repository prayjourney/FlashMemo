import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/logger.dart';
import '../../../data/repositories/study_log_repository.dart';
import '../../../domain/services/achievement_service.dart';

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
        return const Color(0xFF007AFF);
      case 'streak_7':
        return const Color(0xFFFF9500);
      case 'streak_30':
        return const Color(0xFFFF2D55);
      case 'words_100':
        return const Color(0xFF34C759);
      case 'words_1000':
        return const Color(0xFFAF52DE);
      default:
        return const Color(0xFF007AFF);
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
    if (isUnlocked) return '已解锁';
    final current = _getCurrentProgress(key);
    final target = _getTargetValue(key);
    final remaining = target - current;
    if (key == 'first_study') {
      return '开始学习即可解锁';
    }
    if (key.startsWith('streak_')) {
      return '还差 $remaining 天';
    }
    return '还差 $remaining 词';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final isMinimal = ref.watch(themeProvider).themeMode == AppThemeMode.minimal;
    final achievements = _achievementService.achievements;
    final unlockedCount = _unlockedKeys.length;
    final totalCount = achievements.length;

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
                          // 成就概览
                          _buildSectionTitle(theme, isMinimal, '成就概览'),
                          const SizedBox(height: 12),
                          // 顶部进度概览
                          _buildProgressOverview(
                            theme,
                            isLight,
                            unlockedCount: unlockedCount,
                            totalCount: totalCount,
                          ),
                          const SizedBox(height: 24),
                          // 成就网格
                          _buildAchievementGrid(theme, isLight, achievements),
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
                        '我的成就',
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

  /// 构建顶部进度概览卡片
  Widget _buildProgressOverview(
    ThemeData theme,
    bool isLight, {
    required int unlockedCount,
    required int totalCount,
  }) {
    final progress = totalCount > 0 ? unlockedCount / totalCount : 0.0;
    final primaryColor = theme.colorScheme.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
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
          // 解锁数量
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
                  color: isLight
                      ? AppTheme.lightTextSecondary
                      : AppTheme.darkTextSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '已解锁成就',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isLight
                  ? AppTheme.lightTextSecondary
                  : AppTheme.darkTextSecondary,
            ),
          ),
          const SizedBox(height: 16),
          // 进度条
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: isLight
                  ? AppTheme.lightTextSecondary.withOpacity(0.12)
                  : Colors.white.withOpacity(0.08),
              valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
            ),
          ),
          const SizedBox(height: 12),
          // 当前数据快照
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildSnapshotItem(
                context,
                icon: CupertinoIcons.book,
                label: '累计学习',
                value: '$_totalWords',
                unit: '词',
              ),
              _buildSnapshotItem(
                context,
                icon: CupertinoIcons.flame,
                label: '连续打卡',
                value: '$_streakDays',
                unit: '天',
              ),
              _buildSnapshotItem(
                context,
                icon: CupertinoIcons.calendar,
                label: '学习天数',
                value: '$_totalStudyDays',
                unit: '天',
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
    required String label,
    required String value,
    required String unit,
  }) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;

    return Column(
      children: [
        Icon(
          icon,
          size: 18,
          color: isLight
              ? AppTheme.lightTextSecondary
              : AppTheme.darkTextSecondary,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                color: isLight
                    ? AppTheme.lightTextPrimary
                    : AppTheme.darkTextPrimary,
              ),
            ),
            const SizedBox(width: 2),
            Text(
              unit,
              style: theme.textTheme.labelSmall?.copyWith(
                color: isLight
                    ? AppTheme.lightTextSecondary
                    : AppTheme.darkTextSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: isLight
                ? AppTheme.lightTextSecondary
                : AppTheme.darkTextSecondary,
          ),
        ),
      ],
    );
  }

  /// 构建成就网格
  Widget _buildAchievementGrid(
    ThemeData theme,
    bool isLight,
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
        childAspectRatio: 0.9,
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
          isLight,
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
    ThemeData theme,
    bool isLight, {
    required String key,
    required String title,
    required String description,
    required IconData iconData,
    required Color iconColor,
    required bool isUnlocked,
    required String progressText,
    required double progress,
  }) {
    final primaryColor = theme.colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
        border: isUnlocked
            ? Border.all(
                color: iconColor.withOpacity(0.4),
                width: 1.5,
              )
            : (isLight
                ? Border.all(
                    color: AppTheme.lightTextSecondary.withOpacity(0.08),
                    width: 0.5,
                  )
                : Border.all(
                    color: Colors.white.withOpacity(0.06),
                    width: 0.5,
                  )),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 图标
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: isUnlocked
                      ? iconColor.withOpacity(0.12)
                      : (isLight
                          ? AppTheme.lightTextSecondary.withOpacity(0.08)
                          : Colors.white.withOpacity(0.06)),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  iconData,
                  size: 26,
                  color: isUnlocked
                      ? iconColor
                      : (isLight
                          ? AppTheme.lightTextTertiary
                          : AppTheme.darkTextTertiary),
                ),
              ),
              if (isUnlocked)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: primaryColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isLight
                            ? AppTheme.lightSurface
                            : AppTheme.darkSurface,
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      CupertinoIcons.checkmark,
                      size: 10,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          // 标题
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              color: isUnlocked
                  ? (isLight
                      ? AppTheme.lightTextPrimary
                      : AppTheme.darkTextPrimary)
                  : (isLight
                      ? AppTheme.lightTextSecondary
                      : AppTheme.darkTextSecondary),
            ),
          ),
          const SizedBox(height: 8),
          // 描述
          Text(
            description,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: isLight
                  ? AppTheme.lightTextSecondary
                  : AppTheme.darkTextSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          // 进度条（未解锁时显示）
          if (!isUnlocked) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: isLight
                    ? AppTheme.lightTextSecondary.withOpacity(0.1)
                    : Colors.white.withOpacity(0.06),
                valueColor: AlwaysStoppedAnimation<Color>(
                  iconColor.withOpacity(0.6),
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
          // 进度文本
          Text(
            progressText,
            style: theme.textTheme.labelMedium?.copyWith(
              color: isUnlocked ? primaryColor : iconColor.withOpacity(0.7),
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
}
