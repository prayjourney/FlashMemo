import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../data/repositories/settings_repository.dart';
import 'about_screen.dart';
import 'study_plan_screen.dart';

/// 设置页面
/// 主题、动画风格、每日目标、通知等配置（持久化到数据库）
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final SettingsRepository _settingsRepository = SettingsRepository();

  String _animationStyle = 'basic';
  String _dailyNewWords = '10';
  String _dailyReviewLimit = '50';
  String _ttsVoice = 'both';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final animation = await _settingsRepository.getSettingWithDefault('animation_style');
    final newWords = await _settingsRepository.getSettingWithDefault('daily_new_words');
    final reviewLimit = await _settingsRepository.getSettingWithDefault('daily_review_limit');
    final ttsVoice = await _settingsRepository.getSettingWithDefault('tts_voice');

    if (mounted) {
      setState(() {
        _animationStyle = animation;
        _dailyNewWords = newWords;
        _dailyReviewLimit = reviewLimit;
        _ttsVoice = ttsVoice;
        _isLoading = false;
      });
    }
  }

  Future<void> _setSetting(String key, String value) async {
    await _settingsRepository.setSetting(key, value);
    await _loadSettings();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final themeState = ref.watch(themeProvider);

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('设置')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          // 外观
          _buildSectionCard(
            context,
            title: '外观',
            isLight: isLight,
            children: [
              _buildSettingItem(
                context,
                icon: CupertinoIcons.sun_max_fill,
                iconColor: const Color(0xFFFF9500),
                iconBgColor: const Color(0xFFFF9500).withOpacity(0.12),
                title: '主题模式',
                value: _getThemeModeText(themeState.themeMode),
                onTap: () => _showThemeModePicker(context, ref),
                isFirst: true,
              ),
              _buildDivider(isLight),
              _buildSettingItem(
                context,
                icon: CupertinoIcons.paintbrush_fill,
                iconColor: const Color(0xFFAF52DE),
                iconBgColor: const Color(0xFFAF52DE).withOpacity(0.12),
                title: '强调色',
                value: _getAccentColorText(themeState.accentColor),
                onTap: () => _showAccentColorPicker(context, ref),
              ),
              _buildDivider(isLight),
              _buildSettingItem(
                context,
                icon: CupertinoIcons.wand_stars,
                iconColor: const Color(0xFF5856D6),
                iconBgColor: const Color(0xFF5856D6).withOpacity(0.12),
                title: '动画风格',
                value: _animationStyle == 'fancy' ? '华丽' : '基础',
                onTap: () => _showAnimationStylePicker(context),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 学习
          _buildSectionCard(
            context,
            title: '学习',
            isLight: isLight,
            children: [
              _buildSettingItem(
                context,
                icon: CupertinoIcons.calendar_badge_plus,
                iconColor: const Color(0xFF34C759),
                iconBgColor: const Color(0xFF34C759).withOpacity(0.12),
                title: '学习计划',
                value: '设置每日学习目标和单词本',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StudyPlanScreen()),
                ),
                isFirst: true,
              ),
              _buildDivider(isLight),
              _buildSettingItem(
                context,
                icon: CupertinoIcons.number,
                iconColor: const Color(0xFF007AFF),
                iconBgColor: const Color(0xFF007AFF).withOpacity(0.12),
                title: '每日新词目标',
                value: '$_dailyNewWords 个',
                onTap: () => _showNumberInput(context, '每日新词目标', 'daily_new_words', _dailyNewWords),
              ),
              _buildDivider(isLight),
              _buildSettingItem(
                context,
                icon: CupertinoIcons.repeat,
                iconColor: const Color(0xFFFF3B30),
                iconBgColor: const Color(0xFFFF3B30).withOpacity(0.12),
                title: '每日复习上限',
                value: '$_dailyReviewLimit 个',
                onTap: () => _showNumberInput(context, '每日复习上限', 'daily_review_limit', _dailyReviewLimit),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 语音
          _buildSectionCard(
            context,
            title: '语音',
            isLight: isLight,
            children: [
              _buildSettingItem(
                context,
                icon: CupertinoIcons.speaker_2_fill,
                iconColor: const Color(0xFF5AC8FA),
                iconBgColor: const Color(0xFF5AC8FA).withOpacity(0.12),
                title: '发音偏好',
                value: _getTtsVoiceText(_ttsVoice),
                onTap: () => _showTtsVoicePicker(context),
                isFirst: true,
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 通知
          _buildSectionCard(
            context,
            title: '通知',
            isLight: isLight,
            children: [
              _buildSettingItem(
                context,
                icon: CupertinoIcons.bell_fill,
                iconColor: const Color(0xFFFF9500),
                iconBgColor: const Color(0xFFFF9500).withOpacity(0.12),
                title: '学习提醒',
                value: '开发中',
                onTap: () {},
                isFirst: true,
                showArrow: false,
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 数据
          _buildSectionCard(
            context,
            title: '数据',
            isLight: isLight,
            children: [
              _buildSettingItem(
                context,
                icon: CupertinoIcons.arrow_up_doc_fill,
                iconColor: const Color(0xFF8E8E93),
                iconBgColor: const Color(0xFF8E8E93).withOpacity(0.12),
                title: '导出数据',
                value: '在单词本详情页导出 CSV',
                onTap: () {},
                isFirst: true,
                showArrow: false,
              ),
            ],
          ),

          const SizedBox(height: 32),

          // 关于
          Center(
            child: GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutScreen()),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: isLight
                      ? AppTheme.lightTextSecondary.withOpacity(0.08)
                      : AppTheme.darkTextSecondary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'FlashMemo v1.0',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: isLight
                        ? AppTheme.lightTextSecondary
                        : AppTheme.darkTextSecondary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionCard(
    BuildContext context, {
    required String title,
    required bool isLight,
    required List<Widget> children,
  }) {
    return Container(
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.primary,
                letterSpacing: -0.01,
              ),
            ),
          ),
          ...children,
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  Widget _buildSettingItem(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String value,
    required VoidCallback onTap,
    bool isFirst = false,
    bool showArrow = true,
  }) {
    final isLight = Theme.of(context).brightness == Brightness.light;

    return InkWell(
      onTap: onTap,
      borderRadius: isFirst
          ? const BorderRadius.vertical(top: Radius.circular(12))
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: iconColor,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: isLight
                          ? AppTheme.lightTextPrimary
                          : AppTheme.darkTextPrimary,
                      height: 1.3,
                    ),
                  ),
                  if (value.isNotEmpty)
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 13,
                        color: isLight
                            ? AppTheme.lightTextSecondary
                            : AppTheme.darkTextSecondary,
                        height: 1.3,
                      ),
                    ),
                ],
              ),
            ),
            if (showArrow)
              Icon(
                CupertinoIcons.chevron_right,
                size: 16,
                color: isLight
                    ? AppTheme.lightTextTertiary
                    : AppTheme.darkTextTertiary,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider(bool isLight) {
    return Padding(
      padding: const EdgeInsets.only(left: 60),
      child: Divider(
        height: 1,
        thickness: 0.5,
        color: isLight
            ? AppTheme.lightTextSecondary.withOpacity(0.1)
            : Colors.white.withOpacity(0.08),
      ),
    );
  }

  String _getThemeModeText(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light: return '明亮';
      case AppThemeMode.dark: return '暗黑';
      case AppThemeMode.system: return '跟随系统';
    }
  }

  String _getAccentColorText(String accentColor) {
    switch (accentColor) {
      case 'blue': return '蓝色';
      case 'green': return '绿色';
      case 'orange': return '橙色';
      case 'pink': return '粉色';
      case 'purple': return '紫色';
      default: return '蓝色';
    }
  }

  void _showThemeModePicker(BuildContext context, WidgetRef ref) {
    showCupertinoModalPopup(
      context: context,
      builder: (_) => CupertinoActionSheet(
        title: const Text('选择主题模式'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () async {
              await ref.read(themeProvider.notifier).setThemeMode(AppThemeMode.light);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('明亮'),
          ),
          CupertinoActionSheetAction(
            onPressed: () async {
              await ref.read(themeProvider.notifier).setThemeMode(AppThemeMode.dark);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('暗黑'),
          ),
          CupertinoActionSheetAction(
            onPressed: () async {
              await ref.read(themeProvider.notifier).setThemeMode(AppThemeMode.system);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('跟随系统'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
      ),
    );
  }

  void _showAccentColorPicker(BuildContext context, WidgetRef ref) {
    showCupertinoModalPopup(
      context: context,
      builder: (_) => CupertinoActionSheet(
        title: const Text('选择强调色'),
        actions: [
          _buildColorAction(context, ref, '蓝色', 'blue', Colors.blue),
          _buildColorAction(context, ref, '绿色', 'green', Colors.green),
          _buildColorAction(context, ref, '橙色', 'orange', Colors.orange),
          _buildColorAction(context, ref, '粉色', 'pink', Colors.pink),
          _buildColorAction(context, ref, '紫色', 'purple', Colors.purple),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
      ),
    );
  }

  CupertinoActionSheetAction _buildColorAction(
    BuildContext context,
    WidgetRef ref,
    String label,
    String colorKey,
    Color color,
  ) {
    return CupertinoActionSheetAction(
      onPressed: () async {
        await ref.read(themeProvider.notifier).setAccentColor(colorKey);
        if (context.mounted) Navigator.pop(context);
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(label),
        ],
      ),
    );
  }

  void _showAnimationStylePicker(BuildContext context) {
    showCupertinoModalPopup(
      context: context,
      builder: (_) => CupertinoActionSheet(
        title: const Text('选择动画风格'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              _setSetting('animation_style', 'basic');
              Navigator.pop(context);
            },
            child: const Text('基础'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              _setSetting('animation_style', 'fancy');
              Navigator.pop(context);
            },
            child: const Text('华丽'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
      ),
    );
  }

  void _showNumberInput(BuildContext context, String title, String key, String currentValue) {
    final controller = TextEditingController(text: currentValue);
    showCupertinoDialog(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: 16),
          child: CupertinoTextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          CupertinoDialogAction(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty && int.tryParse(value) != null) {
                _setSetting(key, value);
              }
              Navigator.pop(context);
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  String _getTtsVoiceText(String ttsVoice) {
    switch (ttsVoice) {
      case 'uk': return '英式';
      case 'us': return '美式';
      case 'both': return '两者';
      default: return '两者';
    }
  }

  void _showTtsVoicePicker(BuildContext context) {
    showCupertinoModalPopup(
      context: context,
      builder: (_) => CupertinoActionSheet(
        title: const Text('选择发音偏好'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              _setSetting('tts_voice', 'uk');
              Navigator.pop(context);
            },
            child: const Text('英式'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              _setSetting('tts_voice', 'us');
              Navigator.pop(context);
            },
            child: const Text('美式'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              _setSetting('tts_voice', 'both');
              Navigator.pop(context);
            },
            child: const Text('两者（同时显示）'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
      ),
    );
  }
}
