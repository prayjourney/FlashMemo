import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/study_log_model.dart';
import '../../../data/repositories/study_log_repository.dart';

/// 统计页面
/// 展示学习数据统计：今日概况、打卡热力图、学习趋势
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final StudyLogRepository _studyLogRepository = StudyLogRepository();

  List<StudyLogModel> _recentLogs = [];
  int _totalWords = 0;
  int _streakDays = 0;
  int _totalStudyDays = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final logs = await _studyLogRepository.getRecentLogs(days: 30);
      final totalWords = await _studyLogRepository.getTotalWordsStudied();
      final streak = await _studyLogRepository.getStreakDays();
      final totalDays = await _studyLogRepository.getTotalStudyDays();

      if (mounted) {
        setState(() {
          _recentLogs = logs;
          _totalWords = totalWords;
          _streakDays = streak;
          _totalStudyDays = totalDays;
          _isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      AppLogger.e('加载统计数据失败', error: e, stackTrace: stackTrace);
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// 获取今日数据
  StudyLogModel? _getTodayLog() {
    final today = _formatDate(DateTime.now());
    try {
      return _recentLogs.firstWhere((l) => l.studyDate == today);
    } catch (_) {
      return null;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _formatDuration(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final todayLog = _getTodayLog();

    return Scaffold(
      appBar: AppBar(
        title: const Text('统计'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadStats,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 今日概况
                    _buildSectionTitle(theme, '今日学习'),
                    const SizedBox(height: 12),
                    _buildTodayCard(theme, isLight, todayLog),
                    const SizedBox(height: 32),

                    // 累计数据
                    _buildSectionTitle(theme, '累计数据'),
                    const SizedBox(height: 12),
                    _buildSummaryGrid(theme, isLight),
                    const SizedBox(height: 32),

                    // 近 7 天趋势
                    _buildSectionTitle(theme, '近 7 天趋势'),
                    const SizedBox(height: 12),
                    _buildTrendChart(theme, isLight),
                    const SizedBox(height: 32),

                    // 打卡热力图
                    _buildSectionTitle(theme, '打卡热力图'),
                    const SizedBox(height: 12),
                    _buildHeatmap(theme, isLight),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSectionTitle(ThemeData theme, String title) {
    return Text(
      title,
      style: theme.textTheme.headlineLarge,
    );
  }

  /// 今日学习卡片
  Widget _buildTodayCard(ThemeData theme, bool isLight, StudyLogModel? log) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _buildTodayStat(
            theme,
            icon: CupertinoIcons.book,
            label: '新学',
            value: '${log?.wordsNew ?? 0}',
            color: const Color(0xFF34C759),
          ),
          _buildTodayStat(
            theme,
            icon: CupertinoIcons.arrow_2_circlepath,
            label: '复习',
            value: '${log?.wordsReviewed ?? 0}',
            color: const Color(0xFF007AFF),
          ),
          _buildTodayStat(
            theme,
            icon: CupertinoIcons.time,
            label: '时长',
            value: _formatDuration(log?.durationSeconds ?? 0),
            color: const Color(0xFFFF9500),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayStat(
    ThemeData theme, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.bold,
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

  /// 累计数据网格
  Widget _buildSummaryGrid(ThemeData theme, bool isLight) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _buildSummaryItem(
            theme,
            label: '累计学习',
            value: '$_totalWords',
            unit: '词',
          ),
          _buildSummaryItem(
            theme,
            label: '学习天数',
            value: '$_totalStudyDays',
            unit: '天',
          ),
          _buildSummaryItem(
            theme,
            label: '连续打卡',
            value: '$_streakDays',
            unit: '天',
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(
    ThemeData theme, {
    required String label,
    required String value,
    required String unit,
  }) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.displayMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            unit,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  /// 近 7 天趋势柱状图
  Widget _buildTrendChart(ThemeData theme, bool isLight) {
    final now = DateTime.now();
    final days = List.generate(7, (i) {
      final date = now.subtract(Duration(days: 6 - i));
      final dateStr = _formatDate(date);
      final log = _recentLogs.firstWhere(
        (l) => l.studyDate == dateStr,
        orElse: () => StudyLogModel(id: 0, studyDate: dateStr),
      );
      return _DayData(
        label: '${date.month}/${date.day}',
        value: log.wordsNew + log.wordsReviewed,
      );
    });

    final maxValue = days.map((d) => d.value).reduce((a, b) => a > b ? a : b);
    final scale = maxValue > 0 ? maxValue : 1;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: days.map((day) {
          final heightRatio = day.value / scale;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${day.value}',
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: 80 * heightRatio,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.8),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    day.label,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// 打卡热力图（近 30 天）
  Widget _buildHeatmap(ThemeData theme, bool isLight) {
    final now = DateTime.now();
    final days = List.generate(30, (i) {
      final date = now.subtract(Duration(days: 29 - i));
      final dateStr = _formatDate(date);
      final log = _recentLogs.firstWhere(
        (l) => l.studyDate == dateStr,
        orElse: () => StudyLogModel(id: 0, studyDate: dateStr),
      );
      return _DayData(
        label: dateStr,
        value: log.wordsNew + log.wordsReviewed,
      );
    });

    final maxValue = days.map((d) => d.value).reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: days.map((day) {
          final intensity = maxValue > 0 ? day.value / maxValue : 0.0;
          Color color;
          if (day.value == 0) {
            color = isLight
                ? AppTheme.lightBackground
                : AppTheme.darkBackground;
          } else {
            color = theme.colorScheme.primary.withOpacity(
              0.2 + intensity * 0.8,
            );
          }

          return Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _DayData {
  final String label;
  final int value;

  _DayData({required this.label, required this.value});
}
