import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        children: [
          // 外观
          _buildSectionHeader(context, '外观'),
          _buildSettingTile(
            context,
            icon: CupertinoIcons.sun_max_fill,
            title: '主题模式',
            subtitle: _getThemeModeText(themeState.themeMode),
            onTap: () => _showThemeModePicker(context, ref),
          ),
          _buildSettingTile(
            context,
            icon: CupertinoIcons.paintbrush_fill,
            title: '强调色',
            subtitle: themeState.accentColor,
            onTap: () => _showAccentColorPicker(context, ref),
          ),
          _buildSettingTile(
            context,
            icon: CupertinoIcons.wand_stars,
            title: '动画风格',
            subtitle: _animationStyle == 'fancy' ? '华丽' : '基础',
            onTap: () => _showAnimationStylePicker(context),
          ),

          // 学习
          _buildSectionHeader(context, '学习'),
          _buildSettingTile(
            context,
            icon: CupertinoIcons.calendar_badge_plus,
            title: '学习计划',
            subtitle: '设置每日学习目标和单词本',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StudyPlanScreen()),
            ),
          ),
          _buildSettingTile(
            context,
            icon: CupertinoIcons.number,
            title: '每日新词目标',
            subtitle: _dailyNewWords,
            onTap: () => _showNumberInput(context, '每日新词目标', 'daily_new_words', _dailyNewWords),
          ),
          _buildSettingTile(
            context,
            icon: CupertinoIcons.repeat,
            title: '每日复习上限',
            subtitle: _dailyReviewLimit,
            onTap: () => _showNumberInput(context, '每日复习上限', 'daily_review_limit', _dailyReviewLimit),
          ),

          // 语音
          _buildSectionHeader(context, '语音'),
          _buildSettingTile(
            context,
            icon: CupertinoIcons.speaker_2_fill,
            title: '发音偏好',
            subtitle: _getTtsVoiceText(_ttsVoice),
            onTap: () => _showTtsVoicePicker(context),
          ),

          // 通知
          _buildSectionHeader(context, '通知'),
          _buildSettingTile(
            context,
            icon: CupertinoIcons.bell_fill,
            title: '学习提醒',
            subtitle: '开发中',
            onTap: () {},
          ),

          // 数据
          _buildSectionHeader(context, '数据'),
          _buildSettingTile(
            context,
            icon: CupertinoIcons.arrow_up_doc_fill,
            title: '导出数据',
            subtitle: '在单词本详情页导出 CSV',
            onTap: () {},
          ),

          const SizedBox(height: 32),
          // 关于
          Center(
            child: InkWell(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutScreen()),
              ),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'FlashMemo v1.0',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.5),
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

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }

  Widget _buildSettingTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, size: 22),
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: const Icon(CupertinoIcons.chevron_right, size: 18),
      onTap: onTap,
    );
  }

  String _getThemeModeText(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light: return '明亮';
      case AppThemeMode.dark: return '暗黑';
      case AppThemeMode.system: return '跟随系统';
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
