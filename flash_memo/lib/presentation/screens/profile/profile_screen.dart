import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../settings/about_screen.dart';
import '../settings/achievement_screen.dart';
import '../settings/settings_screen.dart';
import '../settings/study_plan_screen.dart';
import '../stats/forgetting_curve_screen.dart';
import '../stats/stats_screen.dart';

/// 我的页面
/// 个人中心，包含统计、学习计划、成就、设置等入口
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '我的',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '学习数据与个性化设置',
                  style: TextStyle(
                    fontSize: 14,
                    color: theme.brightness == Brightness.light
                        ? AppTheme.lightTextSecondary
                        : AppTheme.darkTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          _buildSectionHeader(theme, '学习'),
          _buildMenuItem(
            context,
            icon: CupertinoIcons.chart_bar_fill,
            title: '统计',
            subtitle: '学习数据与打卡记录',
            onTap: () => _navigate(context, const StatsScreen()),
          ),
          _buildMenuItem(
            context,
            icon: CupertinoIcons.doc_text_fill,
            title: '学习计划',
            subtitle: '配置每日学习目标',
            onTap: () => _navigate(context, const StudyPlanScreen()),
          ),
          _buildMenuItem(
            context,
            icon: CupertinoIcons.star_fill,
            title: '成就',
            subtitle: '学习成就与里程碑',
            onTap: () => _navigate(context, const AchievementScreen()),
          ),
          _buildMenuItem(
            context,
            icon: CupertinoIcons.graph_circle,
            title: '记忆科学',
            subtitle: '遗忘曲线与记忆规律',
            onTap: () => _navigate(context, const ForgettingCurveScreen()),
          ),
          const SizedBox(height: 16),
          _buildSectionHeader(theme, '系统'),
          _buildMenuItem(
            context,
            icon: CupertinoIcons.gear_alt_fill,
            title: '设置',
            subtitle: '主题、通知与偏好',
            onTap: () => _navigate(context, const SettingsScreen()),
          ),
          _buildMenuItem(
            context,
            icon: CupertinoIcons.arrow_up_doc_fill,
            title: '数据管理',
            subtitle: '导出与备份（即将上线）',
            onTap: () {},
          ),
          _buildMenuItem(
            context,
            icon: CupertinoIcons.info_circle_fill,
            title: '关于',
            subtitle: 'FlashMemo v1.0',
            onTap: () => _navigate(context, const AboutScreen()),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: theme.colorScheme.primary,
          size: 22,
        ),
        title: Text(title),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 12,
            color: isLight
                ? AppTheme.lightTextSecondary
                : AppTheme.darkTextSecondary,
          ),
        ),
        trailing: const Icon(CupertinoIcons.chevron_right, size: 18),
        onTap: onTap,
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
