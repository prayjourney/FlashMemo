import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../widgets/app_ui.dart';
import '../deck/starred_words_screen.dart';
import '../settings/about_screen.dart';
import '../settings/achievement_screen.dart';
import '../settings/data_management_screen.dart';
import '../settings/deck_management_screen.dart';
import '../settings/settings_screen.dart';
import '../settings/study_plan_screen.dart';
import '../stats/forgetting_curve_screen.dart';
import '../stats/stats_screen.dart';
import '../../../../l10n/app_text.dart';

/// 我的页面
/// 个人中心，包含统计、学习计划、成就、设置等入口
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          AppPageHeader(
            title: tr('我的'),
            subtitle: tr('学习数据与个性化设置'),
            padding: EdgeInsets.fromLTRB(4, 20, 4, 6),
          ),
          AppSectionHeader(tr('学习'), padding: EdgeInsets.fromLTRB(4, 12, 4, 8)),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                AppListRow(
                  leading: const AppIconBadge(
                    icon: CupertinoIcons.chart_bar_fill,
                    color: AppTheme.green,
                  ),
                  title: tr('统计'),
                  subtitle: tr('学习数据与打卡记录'),
                  onTap: () => _navigate(context, const StatsScreen()),
                ),
                AppListRow(
                  leading: const AppIconBadge(
                    icon: CupertinoIcons.doc_text_fill,
                    color: AppTheme.blue,
                  ),
                  title: tr('学习计划'),
                  subtitle: tr('配置每日学习目标'),
                  onTap: () => _navigate(context, const StudyPlanScreen()),
                ),
                AppListRow(
                  leading: const AppIconBadge(
                    icon: CupertinoIcons.folder_fill,
                    color: AppTheme.indigo,
                  ),
                  title: tr('单词本管理'),
                  subtitle: tr('创建、编辑与删除单词本'),
                  onTap: () => _navigate(context, const DeckManagementScreen()),
                ),
                AppListRow(
                  leading: const AppIconBadge(
                    icon: CupertinoIcons.bookmark_fill,
                    color: AppTheme.pink,
                  ),
                  title: tr('生词本'),
                  subtitle: tr('所有标星的重点单词'),
                  onTap: () => _navigate(context, const StarredWordsScreen()),
                ),
                AppListRow(
                  leading: const AppIconBadge(
                    icon: CupertinoIcons.star_fill,
                    color: AppTheme.orange,
                  ),
                  title: tr('我的成就'),
                  subtitle: tr('学习成就与里程碑'),
                  onTap: () => _navigate(context, const AchievementScreen()),
                ),
                AppListRow(
                  showDivider: false,
                  leading: const AppIconBadge(
                    icon: CupertinoIcons.graph_circle,
                    color: AppTheme.purple,
                  ),
                  title: tr('记忆科学'),
                  subtitle: tr('遗忘曲线与记忆规律'),
                  onTap: () => _navigate(context, const ForgettingCurveScreen()),
                ),
              ],
            ),
          ),
          AppSectionHeader(tr('系统'), padding: EdgeInsets.fromLTRB(4, 20, 4, 8)),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                AppListRow(
                  leading: const AppIconBadge(
                    icon: CupertinoIcons.gear_alt_fill,
                    color: AppTheme.brown,
                  ),
                  title: tr('设置'),
                  subtitle: tr('主题、通知与偏好'),
                  onTap: () => _navigate(context, const SettingsScreen()),
                ),
                AppListRow(
                  leading: const AppIconBadge(
                    icon: CupertinoIcons.arrow_up_doc_fill,
                    color: AppTheme.teal,
                  ),
                  title: tr('数据管理'),
                  subtitle: tr('CSV 导入导出与全量备份'),
                  onTap: () => _navigate(context, const DataManagementScreen()),
                ),
                AppListRow(
                  showDivider: false,
                  leading: const AppIconBadge(
                    icon: CupertinoIcons.info_circle_fill,
                    color: AppTheme.yellow,
                  ),
                  title: tr('关于'),
                  subtitle: tr('闪卡单词 · 版本 1.0.0'),
                  onTap: () => _navigate(context, const AboutScreen()),
                ),
              ],
            ),
          ),
        ],
        ),
      ),
    );
  }

  void _navigate(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }
}
