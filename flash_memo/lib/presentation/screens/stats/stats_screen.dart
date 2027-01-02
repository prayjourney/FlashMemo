import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/study_log_model.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/study_log_repository.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/charts/duration_bar_chart.dart';
import '../../widgets/charts/mastery_pie_chart.dart';
import '../../widgets/charts/trend_line_chart.dart';
import '../../widgets/charts/weekly_bar_chart.dart';
import '../../widgets/study_report_card.dart';
import '../../../domain/services/share_report_service.dart';
import '../../../../l10n/app_text.dart';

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
      return tr('{hours}小时{minutes}分', {'hours': '$hours', 'minutes': '$minutes'});
    }
    return tr('{minutes}分钟', {'minutes': '$minutes'});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = AppTheme.isLight(context);
    final todayLog = _getTodayLog();

    return AppSubPageScaffold(
      title: tr('统计'),
      trailing: AppCircleButton(
        icon: CupertinoIcons.share,
        onTap: _isLoading ? null : _showShareOptions,
      ),
      body: _isLoading
          ? const Center(child: CupertinoActivityIndicator())
          : RefreshIndicator(
              onRefresh: _loadStats,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSectionHeader(
                      tr('打卡日历'),
                      padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
                    ),
                    _buildHeatmap(theme, isLight),
                    AppSectionHeader(tr('今日学习')),
                    _buildTodayCard(theme, isLight, todayLog),
                    AppSectionHeader(tr('累计数据')),
                    _buildSummaryGrid(theme, isLight),
                    AppSectionHeader(tr('近 7 天趋势')),
                    _buildWeeklyBarChart(),
                    AppSectionHeader(tr('近 7 天学习时长')),
                    _buildDurationChart(),
                    AppSectionHeader(tr('近 30 天趋势')),
                    _buildMonthlyLineChart(),
                    AppSectionHeader(tr('掌握度分布')),
                    _buildMasteryPieChart(),
                  ],
                ),
              ),
            ),
    );
  }

  /// 今日学习卡片
  Widget _buildTodayCard(ThemeData theme, bool isLight, StudyLogModel? log) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      child: Row(
        children: [
          _buildTodayStat(
            theme,
            icon: CupertinoIcons.book_fill,
            label: tr('新学'),
            value: '${log?.wordsNew ?? 0}',
            color: AppTheme.green,
          ),
          _buildTodayStat(
            theme,
            icon: CupertinoIcons.arrow_2_circlepath,
            label: tr('复习'),
            value: '${log?.wordsReviewed ?? 0}',
            color: AppTheme.blue,
          ),
          _buildTodayStat(
            theme,
            icon: CupertinoIcons.time,
            label: tr('时长'),
            value: _formatDuration(log?.durationSeconds ?? 0),
            color: AppTheme.orange,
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
          AppIconBadge(icon: icon, color: color, size: 38, iconSize: 18),
          const SizedBox(height: 10),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppTheme.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }

  /// 累计数据网格
  Widget _buildSummaryGrid(ThemeData theme, bool isLight) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 6),
      child: Row(
        children: [
          _buildSummaryItem(theme, label: tr('累计学习'), value: '$_totalWords', unit: tr('词')),
          _buildSummaryItem(theme, label: tr('总时长'), value: _formatTotalDuration(_totalDurationSeconds), unit: ''),
          _buildSummaryItem(theme, label: tr('学习天数'), value: '$_totalStudyDays', unit: tr('天')),
          _buildSummaryItem(theme, label: tr('连续打卡'), value: '$_streakDays', unit: tr('天')),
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
              color: AppTheme.textSecondary(context),
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (unit.isNotEmpty) ...[
                  const SizedBox(width: 2),
                  Text(
                    unit,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 近 7 天趋势柱状图（新学 vs 复习）
  Widget _buildWeeklyBarChart() {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 10),
      child: Column(
        children: [
          WeeklyBarChart(data: _weeklyStats),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendItem(AppTheme.green, tr('新学')),
              const SizedBox(width: 20),
              _buildLegendItem(AppTheme.blue, tr('复习')),
            ],
          ),
        ],
      ),
    );
  }

  /// 近 7 天学习时长柱状图
  Widget _buildDurationChart() {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      child: DurationBarChart(data: _weeklyStats),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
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
  Widget _buildMonthlyLineChart() {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      child: TrendLineChart(data: _monthlyStats),
    );
  }

  /// 掌握度分布饼图
  Widget _buildMasteryPieChart() {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: MasteryPieChart(
        distribution: _statusDistribution,
      ),
    );
  }

  /// 月视图打卡热力图（7 列标准月历）
  Widget _buildHeatmap(ThemeData theme, bool isLight) {
    final now = DateTime.now();
    final year = now.year;
    final month = now.month;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final firstWeekday = DateTime(year, month, 1).weekday; // 1=周一
    final primaryColor = theme.colorScheme.primary;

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

    final maxValue = days.isEmpty
        ? 1
        : days.map((d) => d.count).reduce((a, b) => a > b ? a : b);

    int heatLevel(int count) {
      if (count == 0) return 0;
      if (maxValue <= 1) return 4;
      final ratio = count / maxValue;
      if (ratio <= 0.25) return 1;
      if (ratio <= 0.5) return 2;
      if (ratio <= 0.75) return 3;
      return 4;
    }

    const alphas = [0.0, 0.22, 0.42, 0.68, 0.92];
    final emptyColor = isLight ? const Color(0xFFEDEDF0) : const Color(0xFF262628);
    final studiedDays = days.where((d) => d.count > 0).length;
    final weekdays = [tr('一'), tr('二'), tr('三'), tr('四'), tr('五'), tr('六'), tr('日')];

    final cells = <Widget>[];
    for (int i = 0; i < firstWeekday - 1; i++) {
      cells.add(const _HeatCellPlaceholder());
    }
    for (final day in days) {
      final level = heatLevel(day.count);
      final bgColor = level == 0
          ? emptyColor
          : primaryColor.withValues(alpha: alphas[level]);
      final textColor = level >= 3
          ? Colors.white
          : (level == 0 ? AppTheme.textTertiary(context) : primaryColor);
      cells.add(Tooltip(
        message: tr('{month}月{day}日 · {count}个单词', {'month': '${day.date.month}', 'day': '${day.date.day}', 'count': '${day.count}'}),
        preferBelow: false,
        child: Container(
          margin: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppRadius.sm + 1),
            border: day.isToday
                ? Border.all(color: primaryColor, width: 1.5)
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            '${day.date.day}',
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 11,
              fontWeight: day.count > 0 ? FontWeight.w600 : FontWeight.w400,
              color: textColor,
            ),
          ),
        ),
      ));
    }
    final remainder = cells.length % 7;
    if (remainder != 0) {
      for (int i = 0; i < 7 - remainder; i++) {
        cells.add(const _HeatCellPlaceholder());
      }
    }

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr('{year}年{month}月', {'year': '$year', 'month': '$month'}),
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Text(
                tr('本月打卡 {days} 天', {'days': '$studiedDays'}),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppTheme.textSecondary(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: weekdays
                .map((w) => Expanded(
                      child: Center(
                        child: Text(
                          w,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            color: AppTheme.textTertiary(context),
                          ),
                        ),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 4),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.25,
            children: cells,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                tr('少'),
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  color: AppTheme.textTertiary(context),
                ),
              ),
              const SizedBox(width: 6),
              for (final level in [0, 1, 2, 3, 4])
                Container(
                  width: 11,
                  height: 11,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(
                    color: level == 0
                        ? emptyColor
                        : primaryColor.withValues(alpha: alphas[level]),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              const SizedBox(width: 3),
              Text(
                tr('多'),
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  color: AppTheme.textTertiary(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 显示分享选项底部弹窗
  void _showShareOptions() {
    showAppSheet<void>(
      context,
      builder: (sheetContext) => AppSheetSurface(
        title: tr('分享学习报告'),
        subtitle: tr('生成精美的学习数据卡片，分享给好友'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  AppListRow(
                    leading: const AppIconBadge(
                      icon: CupertinoIcons.calendar,
                      color: AppTheme.blue,
                    ),
                    title: tr('本周学习报告'),
                    subtitle: tr('近 7 天学习数据'),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _previewWeeklyReport();
                    },
                  ),
                  AppListRow(
                    showDivider: false,
                    leading: const AppIconBadge(
                      icon: CupertinoIcons.calendar_today,
                      color: AppTheme.purple,
                    ),
                    title: tr('本月学习报告'),
                    subtitle: tr('近 30 天学习数据'),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _previewMonthlyReport();
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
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
    final rangeLabel = tr('{sm}月{sd}日-{em}月{ed}日', {
      'sm': '${start.month}',
      'sd': '${start.day}',
      'em': '${now.month}',
      'ed': '${now.day}',
    });

    await _showReportPreview(
      periodLabel: tr('{range} 学习报告', {'range': rangeLabel}),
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
    final rangeLabel = tr('{sm}月{sd}日-{em}月{ed}日', {
      'sm': '${start.month}',
      'sd': '${start.day}',
      'em': '${now.month}',
      'ed': '${now.day}',
    });

    await _showReportPreview(
      periodLabel: tr('{range} 学习报告', {'range': rangeLabel}),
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
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (context) {
        final theme = Theme.of(context);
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
                  SizedBox(
                    width: 140,
                    child: AppSecondaryButton(
                      label: tr('保存图片'),
                      icon: CupertinoIcons.arrow_down_doc,
                      height: 44,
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
                            SnackBar(content: Text(tr('已保存到: {path}', {'path': path}))),
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 120,
                    child: AppPrimaryButton(
                      label: tr('分享'),
                      icon: CupertinoIcons.share,
                      height: 44,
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
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              // 关闭按钮
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  tr('关闭'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.75),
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

/// 热力图空白占位
class _HeatCellPlaceholder extends StatelessWidget {
  const _HeatCellPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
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
