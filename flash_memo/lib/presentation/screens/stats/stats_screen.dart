import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/study_log_model.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/study_log_repository.dart';
import '../../widgets/charts/duration_bar_chart.dart';
import '../../widgets/charts/mastery_pie_chart.dart';
import '../../widgets/charts/trend_line_chart.dart';
import '../../widgets/charts/weekly_bar_chart.dart';
import '../../widgets/study_report_card.dart';
import '../../../domain/services/share_report_service.dart';

/// 统计页面
/// 展示学习数据统计：今日概况、打卡热力图、学习趋势
class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  final StudyLogRepository _studyLogRepository = StudyLogRepository();
  final ReviewRepository _reviewRepository = ReviewRepository();
  final ShareReportService _shareService = ShareReportService();

  List<StudyLogModel> _recentLogs = [];
  List<DailyStudyStat> _weeklyStats = [];
  List<DailyStudyStat> _monthlyStats = [];
  Map<String, int> _statusDistribution = {};
  int _totalWords = 0;
  int _totalDurationSeconds = 0;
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
      final totalDuration = await _studyLogRepository.getTotalStudyDuration();
      final streak = await _studyLogRepository.getStreakDays();
      final totalDays = await _studyLogRepository.getTotalStudyDays();
      final weeklyStats = await _studyLogRepository.getDailyStats(days: 7);
      final monthlyStats = await _studyLogRepository.getDailyStats(days: 30);
      final statusDistribution = await _reviewRepository.getStatusDistribution();

      if (mounted) {
        setState(() {
          _recentLogs = logs;
          _weeklyStats = weeklyStats;
          _monthlyStats = monthlyStats;
          _statusDistribution = statusDistribution;
          _totalWords = totalWords;
          _totalDurationSeconds = totalDuration;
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

  /// 将总秒数格式化为"X小时Y分"或"Y分钟"
  String _formatTotalDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) {
      return '${hours}小时${minutes}分';
    }
    return '${minutes}分钟';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final isMinimal = ref.watch(themeProvider).themeMode == AppThemeMode.minimal;
    final todayLog = _getTodayLog();

    return Scaffold(
      body: Stack(
        children: [
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SafeArea(
                  child: RefreshIndicator(
                    onRefresh: _loadStats,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 72, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 打卡日历
                          _buildSectionTitle(theme, isMinimal, '打卡日历'),
                          const SizedBox(height: 12),
                          _buildHeatmap(theme, isLight),
                          const SizedBox(height: 32),

                          // 今日概况
                          _buildSectionTitle(theme, isMinimal, '今日学习'),
                          const SizedBox(height: 12),
                          _buildTodayCard(theme, isLight, todayLog),
                          const SizedBox(height: 32),

                          // 累计数据
                          _buildSectionTitle(theme, isMinimal, '累计数据'),
                          const SizedBox(height: 12),
                          _buildSummaryGrid(theme, isLight),
                          const SizedBox(height: 32),

                          // 近 7 天趋势
                          _buildSectionTitle(theme, isMinimal, '近 7 天趋势'),
                          const SizedBox(height: 12),
                          _buildWeeklyBarChart(theme, isLight),
                          const SizedBox(height: 32),

                          // 近 7 天学习时长
                          _buildSectionTitle(theme, isMinimal, '近 7 天学习时长'),
                          const SizedBox(height: 12),
                          _buildDurationChart(theme, isLight),
                          const SizedBox(height: 32),

                          // 近 30 天趋势
                          _buildSectionTitle(theme, isMinimal, '近 30 天趋势'),
                          const SizedBox(height: 12),
                          _buildMonthlyLineChart(theme, isLight),
                          const SizedBox(height: 32),

                          // 掌握度分布
                          _buildSectionTitle(theme, isMinimal, '掌握度分布'),
                          const SizedBox(height: 12),
                          _buildMasteryPieChart(theme, isLight),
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
                        '统计',
                        style: theme.textTheme.titleLarge?.copyWith(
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
                      Align(
                        alignment: Alignment.centerRight,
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
                              CupertinoIcons.share,
                              size: 18,
                              color: isLight
                                  ? theme.colorScheme.primary
                                  : Colors.white,
                            ),
                            onPressed: _isLoading ? null : _showShareOptions,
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
            style: theme.textTheme.headlineSmall,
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

  /// 累计数据网格
  Widget _buildSummaryGrid(ThemeData theme, bool isLight) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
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
            label: '总时长',
            value: _formatTotalDuration(_totalDurationSeconds),
            unit: '',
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
                style: theme.textTheme.headlineSmall?.copyWith(
                  height: 1.4,
                ),
              ),
              const SizedBox(width: 2),
              Text(
                unit,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 近 7 天趋势柱状图（新学 vs 复习）
  Widget _buildWeeklyBarChart(ThemeData theme, bool isLight) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          WeeklyBarChart(data: _weeklyStats, isLight: isLight),
          const SizedBox(height: 8),
          // 图例
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendItem(const Color(0xFF34C759), '新学'),
              const SizedBox(width: 20),
              _buildLegendItem(const Color(0xFF007AFF), '复习'),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  /// 近 7 天学习时长柱状图
  Widget _buildDurationChart(ThemeData theme, bool isLight) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: DurationBarChart(data: _weeklyStats, isLight: isLight),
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

  /// 近 30 天趋势折线图
  Widget _buildMonthlyLineChart(ThemeData theme, bool isLight) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: TrendLineChart(data: _monthlyStats, isLight: isLight),
    );
  }

  /// 掌握度分布饼图
  Widget _buildMasteryPieChart(ThemeData theme, bool isLight) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: MasteryPieChart(
        distribution: _statusDistribution,
        isLight: isLight,
      ),
    );
  }

  /// 月视图打卡热力图（日历风格，每行两周并排）
  Widget _buildHeatmap(ThemeData theme, bool isLight) {
    final now = DateTime.now();
    final year = now.year;
    final month = now.month;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final firstWeekday = DateTime(year, month, 1).weekday; // 1=周一

    // 构建当月所有日期的数据
    final List<_CalendarDay> days = [];
    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime(year, month, d);
      final dateStr = _formatDate(date);
      final log = _recentLogs.firstWhere(
        (l) => l.studyDate == dateStr,
        orElse: () => StudyLogModel(id: 0, studyDate: dateStr),
      );
      days.add(_CalendarDay(
        date: date,
        dateStr: dateStr,
        count: log.wordsNew + log.wordsReviewed,
        isToday: date.year == now.year && date.month == now.month && date.day == now.day,
      ));
    }

    // 计算最大学习量（用于颜色深浅）
    final maxValue = days.isEmpty
        ? 1
        : days.map((d) => d.count).reduce((a, b) => a > b ? a : b);
    final primaryColor = theme.colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 月份标题
          Text(
            '$year年$month月 ${daysInMonth}天',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 12),
          // 星期头行：1 2 3 4 5 6 7  1 2 3 4 5 6 7（两周）
          Row(
            children: List.generate(14, (index) {
              return Expanded(
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${(index % 7) + 1}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.textTheme.bodySmall?.color?.withOpacity(0.5),
                    ),
                  ),
                ),
              );
            }),
          ),
          // 日历网格（每行14天 = 两周）
          Column(
            children: _buildCalendarRows(days, firstWeekday, maxValue, primaryColor, isLight, theme),
          ),
        ],
      ),
    );
  }

  /// 构建日历的行（每行14天 = 两周并排）
  List<Widget> _buildCalendarRows(
    List<_CalendarDay> days,
    int firstWeekday,
    int maxValue,
    Color primaryColor,
    bool isLight,
    ThemeData theme,
  ) {
    final List<Widget> rows = [];
    final List<Widget?> currentRow = List.filled(14, null);

    // 月初前的空白
    int col = firstWeekday - 1; // 0-based column index

    for (final day in days) {
      currentRow[col] = _buildCalendarCell(day, maxValue, primaryColor, isLight);
      col++;
      if (col >= 14) {
        rows.add(
          Row(
            children: currentRow.map((cell) => Expanded(
              child: cell ?? _buildEmptyCell(),
            )).toList(),
          ),
        );
        for (int i = 0; i < 14; i++) currentRow[i] = null;
        col = 0;
      }
    }

    // 月末后的空白
    if (col > 0) {
      rows.add(
        Row(
          children: currentRow.map((cell) => Expanded(
            child: cell ?? _buildEmptyCell(),
          )).toList(),
        ),
      );
    }

    return rows;
  }

  /// 空白占位（透明，不显示方块，仅保持布局对齐）
  Widget _buildEmptyCell() {
    return const Padding(
      padding: EdgeInsets.all(1.5),
      child: AspectRatio(
        aspectRatio: 1,
        child: SizedBox.shrink(),
      ),
    );
  }

  /// 计算热力等级（0-4）
  int _getHeatLevel(int count, int maxValue) {
    if (count == 0) return 0;
    if (maxValue <= 1) return 4;
    final ratio = count / maxValue;
    if (ratio <= 0.25) return 1;
    if (ratio <= 0.5) return 2;
    if (ratio <= 0.75) return 3;
    return 4;
  }

  /// 构建单个日历格子（带数字 + 颜色深浅热力图）
  Widget _buildCalendarCell(
    _CalendarDay day,
    int maxValue,
    Color primaryColor,
    bool isLight,
  ) {
    final theme = Theme.of(context);
    final level = _getHeatLevel(day.count, maxValue);

    // 5级颜色：从背景灰到主色深
    final Color bgColor;
    switch (level) {
      case 0:
        bgColor = isLight ? const Color(0xFFF0F0F0) : const Color(0xFF2D2D2D);
        break;
      case 1:
        bgColor = primaryColor.withOpacity(0.25);
        break;
      case 2:
        bgColor = primaryColor.withOpacity(0.45);
        break;
      case 3:
        bgColor = primaryColor.withOpacity(0.7);
        break;
      case 4:
        bgColor = primaryColor.withOpacity(0.9);
        break;
      default:
        bgColor = isLight ? const Color(0xFFF0F0F0) : const Color(0xFF2D2D2D);
    }

    // 有学习：白色文字；无学习：灰色文字
    final Color textColor = day.count > 0
        ? Colors.white
        : (isLight ? Colors.grey.shade600 : Colors.grey.shade400);

    // 当天加白色边框高亮
    final BoxBorder? border = day.isToday
        ? Border.all(
            color: isLight ? Colors.white : Colors.white70,
            width: 2,
          )
        : null;

    return Tooltip(
      message: '${day.date.month}月${day.date.day}日 · ${day.count}个单词',
      preferBelow: true,
      child: Padding(
        padding: const EdgeInsets.all(1.5),
        child: AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
              border: border,
            ),
            alignment: Alignment.center,
            child: Text(
              '${day.date.day}',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: day.count > 0 ? FontWeight.w500 : FontWeight.normal,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 显示分享选项底部弹窗
  void _showShareOptions() {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;

    showModalBottomSheet(
      context: context,
      backgroundColor: isLight ? const Color(0xFFF2F2F7) : const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      constraints: const BoxConstraints(maxWidth: double.infinity),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 顶部拖动指示条（iOS 风格：36×5pt，20% 透明度）
              Container(
                width: 36,
                height: 5,
                decoration: BoxDecoration(
                  color: theme.brightness == Brightness.light
                      ? const Color(0xFF000000).withOpacity(0.20)
                      : const Color(0xFFFFFFFF).withOpacity(0.20),
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '分享学习报告',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w400,
                  color: isLight ? Colors.black54 : Colors.white60,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '生成精美的学习数据卡片，分享给好友',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w400,
                  color: isLight ? Colors.black38 : Colors.white38,
                ),
              ),
              const SizedBox(height: 24),
              _buildShareOption(
                icon: CupertinoIcons.calendar,
                title: '本周学习报告',
                subtitle: '近7天学习数据',
                onTap: () {
                  Navigator.pop(context);
                  _previewWeeklyReport();
                },
              ),
              const SizedBox(height: 12),
              _buildShareOption(
                icon: CupertinoIcons.calendar_today,
                title: '本月学习报告',
                subtitle: '近30天学习数据',
                onTap: () {
                  Navigator.pop(context);
                  _previewMonthlyReport();
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShareOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isLight
              ? AppTheme.lightBackground
              : AppTheme.darkBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isLight
                ? AppTheme.lightTextSecondary.withOpacity(0.1)
                : AppTheme.darkTextSecondary.withOpacity(0.1),
            width: 0.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: theme.colorScheme.primary, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              CupertinoIcons.chevron_right,
              size: 16,
              color: theme.textTheme.bodySmall?.color?.withOpacity(0.3),
            ),
          ],
        ),
      ),
    );
  }

  /// 预览本周报告
  Future<void> _previewWeeklyReport() async {
    final weeklyWords = _weeklyStats.fold<int>(
      0,
      (sum, s) => sum + s.totalWords,
    );
    final weeklyDuration = _weeklyStats.fold<int>(
      0,
      (sum, s) => sum + s.durationSeconds,
    );
    final weeklyStudyDays = _weeklyStats.where((s) => s.totalWords > 0).length;
    final weeklyData = _weeklyStats.map((s) => s.totalWords).toList();

    final now = DateTime.now();
    final start = now.subtract(const Duration(days: 6));
    final rangeLabel = '${start.month}月${start.day}日-${now.month}月${now.day}日';

    await _showReportPreview(
      periodLabel: '$rangeLabel 学习报告',
      totalWords: weeklyWords,
      durationSeconds: weeklyDuration,
      streakDays: _streakDays,
      studyDays: weeklyStudyDays,
      weeklyData: weeklyData,
    );
  }

  /// 预览本月报告
  Future<void> _previewMonthlyReport() async {
    final monthlyWords = _monthlyStats.fold<int>(
      0,
      (sum, s) => sum + s.totalWords,
    );
    final monthlyDuration = _monthlyStats.fold<int>(
      0,
      (sum, s) => sum + s.durationSeconds,
    );
    final monthlyStudyDays = _monthlyStats.where((s) => s.totalWords > 0).length;
    final monthlyData = _monthlyStats.map((s) => s.totalWords).toList();

    final now = DateTime.now();
    final start = now.subtract(const Duration(days: 29));
    final rangeLabel = '${start.month}月${start.day}日-${now.month}月${now.day}日';

    await _showReportPreview(
      periodLabel: '$rangeLabel 学习报告',
      totalWords: monthlyWords,
      durationSeconds: monthlyDuration,
      streakDays: _streakDays,
      studyDays: monthlyStudyDays,
      weeklyData: monthlyData,
    );
  }

  /// 显示报告预览弹窗
  Future<void> _showReportPreview({
    required String periodLabel,
    required int totalWords,
    required int durationSeconds,
    required int streakDays,
    required int studyDays,
    required List<int> weeklyData,
  }) async {
    await showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (context) {
        final theme = Theme.of(context);
        final isLight = theme.brightness == Brightness.light;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 预览卡片（缩放适配）
              Flexible(
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: StudyReportCard(
                    periodLabel: periodLabel,
                    totalWords: totalWords,
                    durationSeconds: durationSeconds,
                    streakDays: streakDays,
                    studyDays: studyDays,
                    weeklyData: weeklyData,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // 操作按钮
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 保存按钮
                  ElevatedButton.icon(
                    onPressed: () async {
                      final path = await _shareService.saveReport(
                        context: context,
                        periodLabel: periodLabel,
                        totalWords: totalWords,
                        durationSeconds: durationSeconds,
                        streakDays: streakDays,
                        studyDays: studyDays,
                        weeklyData: weeklyData,
                      );
                      if (path != null && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('已保存到: $path'),
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 3),
                          ),
                        );
                      }
                    },
                    icon: const Icon(CupertinoIcons.arrow_down_doc, size: 18),
                    label: const Text('保存图片'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isLight ? Colors.white : AppTheme.darkSurface,
                      foregroundColor: theme.colorScheme.primary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // 分享按钮
                  ElevatedButton.icon(
                    onPressed: () async {
                      await _shareService.shareReport(
                        context: context,
                        periodLabel: periodLabel,
                        totalWords: totalWords,
                        durationSeconds: durationSeconds,
                        streakDays: streakDays,
                        studyDays: studyDays,
                        weeklyData: weeklyData,
                      );
                    },
                    icon: const Icon(CupertinoIcons.share, size: 18),
                    label: const Text('分享'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // 关闭按钮
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  '关闭',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: Colors.white.withOpacity(0.7),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 日历单日数据
class _CalendarDay {
  final DateTime date;
  final String dateStr;
  final int count;
  final bool isToday;

  _CalendarDay({
    required this.date,
    required this.dateStr,
    required this.count,
    required this.isToday,
  });
}
