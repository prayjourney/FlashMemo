import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/phonetic_display_provider.dart';
import '../../../core/theme/animation_config_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../domain/services/notification_service.dart';
import '../../widgets/custom_action_sheet.dart';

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
  String _ttsVoice = 'us';
  bool _notificationEnabled = true;
  String _notificationTime = '20:00';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final animation = await _settingsRepository.getSettingWithDefault('animation_style');
    final ttsVoice = await _settingsRepository.getSettingWithDefault('tts_voice');
    final notificationEnabled = await _settingsRepository.getSettingWithDefault('notification_enabled');
    final notificationTime = await _settingsRepository.getSettingWithDefault('notification_time');

    if (mounted) {
      setState(() {
        _animationStyle = animation;
        _ttsVoice = ttsVoice;
        _notificationEnabled = notificationEnabled == '1';
        _notificationTime = notificationTime;
        _isLoading = false;
      });
    }
  }

  Future<void> _setSetting(String key, String value) async {
    await _settingsRepository.setSetting(key, value);
    await _loadSettings();
    // 刷新动画配置 Provider
    if (key == 'animation_style' && mounted) {
      ref.read(animationConfigProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final themeState = ref.watch(themeProvider);
    final isMinimal = themeState.themeMode == AppThemeMode.minimal;

    return Scaffold(
      body: Stack(
        children: [
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(0, 72, 0, 16),
                    children: [
                      // 外观
                      _buildSectionCard(
                        context,
                        title: '外观',
                        isLight: isLight,
                        isMinimal: isMinimal,
                        children: [
                          _buildSettingItem(
                            context,
                            icon: CupertinoIcons.sun_max_fill,
                            iconColor: const Color(0xFFFF9500),
                            iconBgColor: const Color(0xFFFF9500).withOpacity(0.12),
                            title: '主题模式',
                            value: _getThemeModeText(themeState.themeMode),
                            onTap: () => _showThemeModePicker(context, ref),
                          ),
                          _buildSettingItem(
                            context,
                            icon: CupertinoIcons.paintbrush_fill,
                            iconColor: const Color(0xFFAF52DE),
                            iconBgColor: const Color(0xFFAF52DE).withOpacity(0.12),
                            title: '主题色',
                            value: _getAccentColorText(themeState.accentColor),
                            onTap: () => _showAccentColorPicker(context, ref),
                          ),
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

                      // 词典
                      _buildSectionCard(
                        context,
                        title: '词典',
                        isLight: isLight,
                        isMinimal: isMinimal,
                        children: [
                          _buildPhoneticBracketItem(context, isLight),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // 语音
                      _buildSectionCard(
                        context,
                        title: '语音',
                        isLight: isLight,
                        isMinimal: isMinimal,
                        children: [
                          _buildSettingItem(
                            context,
                            icon: CupertinoIcons.speaker_2_fill,
                            iconColor: const Color(0xFF5AC8FA),
                            iconBgColor: const Color(0xFF5AC8FA).withOpacity(0.12),
                            title: '发音偏好',
                            value: _getTtsVoiceText(_ttsVoice),
                            onTap: () => _showTtsVoicePicker(context),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // 通知
                      _buildSectionCard(
                        context,
                        title: '通知',
                        isLight: isLight,
                        isMinimal: isMinimal,
                        children: [
                          _buildNotificationItem(context, isLight),
                        ],
                      ),

                      const SizedBox(height: 16),
                    ],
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
                        '设置',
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

  Widget _buildSectionCard(
    BuildContext context, {
    required String title,
    required bool isLight,
    required bool isMinimal,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              color: isMinimal
                  ? Theme.of(context).colorScheme.primary.withOpacity(0.7)
                  : Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        ...children.map((child) => Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: child,
        )),
      ],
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
    bool showArrow = true,
  }) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;

    return ListTile(
      leading: Container(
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
      title: Text(title),
      subtitle: value.isNotEmpty
          ? Text(
              value,
              style: theme.textTheme.labelSmall,
            )
          : null,
      trailing: showArrow
          ? Icon(
              CupertinoIcons.chevron_right,
              size: 18,
              color: isLight
                  ? AppTheme.lightTextTertiary
                  : AppTheme.darkTextTertiary,
            )
          : null,
      onTap: onTap,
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

  Widget _buildNotificationItem(BuildContext context, bool isLight) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: const Color(0xFFFF9500).withOpacity(0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(
          CupertinoIcons.bell_fill,
          color: Color(0xFFFF9500),
          size: 18,
        ),
      ),
      title: const Text('学习提醒'),
      subtitle: Text(
        _notificationEnabled ? _notificationTime : '已关闭',
        style: theme.textTheme.labelSmall,
      ),
      trailing: CupertinoSwitch(
        value: _notificationEnabled,
        activeColor: Theme.of(context).colorScheme.primary,
        onChanged: (value) async {
          setState(() => _notificationEnabled = value);
          await _settingsRepository.setSetting(
            'notification_enabled',
            value ? '1' : '0',
          );
          if (value) {
            final granted =
                await NotificationService().requestPermission();
            if (granted) {
              await NotificationService()
                  .scheduleDailyNotification(_notificationTime);
            }
          } else {
            await NotificationService().cancelAll();
          }
        },
      ),
      onTap: _notificationEnabled
          ? () => _showNotificationTimePicker(context, isLight)
          : null,
    );
  }

  Widget _buildPhoneticBracketItem(BuildContext context, bool isLight) {
    final theme = Theme.of(context);
    final useBracket = ref.watch(phoneticDisplayProvider);
    return ListTile(
      leading: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: const Color(0xFF007AFF).withOpacity(0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(
          CupertinoIcons.textformat_123,
          color: Color(0xFF007AFF),
          size: 18,
        ),
      ),
      title: const Text('音标括号'),
      subtitle: Text(
        useBracket ? '显示为 /wɪð/' : '显示为 [wɪð]',
        style: theme.textTheme.labelSmall,
      ),
      trailing: CupertinoSwitch(
        value: useBracket,
        activeColor: Theme.of(context).colorScheme.primary,
        onChanged: (value) async {
          await ref.read(phoneticDisplayProvider.notifier).setValue(value);
        },
      ),
      onTap: () async {
        await ref.read(phoneticDisplayProvider.notifier).setValue(!useBracket);
      },
    );
  }

  void _showNotificationTimePicker(BuildContext context, bool isLight) {
    final parts = _notificationTime.split(':');
    var selectedHour = int.tryParse(parts[0]) ?? 20;
    var selectedMinute = int.tryParse(parts[1]) ?? 0;

    showCupertinoModalPopup(
      context: context,
      builder: (_) => Container(
        height: 280,
        decoration: BoxDecoration(
          color: isLight ? const Color(0xFFF2F2F7) : const Color(0xFF1C1C1E),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 顶部拖动指示条（iOS 风格：36×5pt，20% 透明度）
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 36,
                height: 5,
                decoration: BoxDecoration(
                  color: isLight
                      ? const Color(0xFF000000).withOpacity(0.20)
                      : const Color(0xFFFFFFFF).withOpacity(0.20),
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CupertinoButton(
                      child: Text(
                        '取消',
                        style: TextStyle(
                          fontSize: 17,
                          color: isLight
                              ? AppTheme.lightTextSecondary
                              : AppTheme.darkTextSecondary,
                          fontFamily: AppTheme.getFontFamily(),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    CupertinoButton(
                      child: Text(
                        '完成',
                        style: TextStyle(
                          fontSize: 17,
                          color: Theme.of(context).colorScheme.primary,
                          fontFamily: AppTheme.getFontFamily(),
                        ),
                      ),
                      onPressed: () async {
                        final timeStr =
                            '${selectedHour.toString().padLeft(2, '0')}:${selectedMinute.toString().padLeft(2, '0')}';
                        Navigator.pop(context);
                        await _settingsRepository.setSetting(
                          'notification_time',
                          timeStr,
                        );
                        setState(() => _notificationTime = timeStr);
                        if (_notificationEnabled) {
                          await NotificationService()
                              .scheduleDailyNotification(timeStr);
                        }
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.time,
                  initialDateTime: DateTime(
                    2000,
                    1,
                    1,
                    selectedHour,
                    selectedMinute,
                  ),
                  onDateTimeChanged: (dateTime) {
                    selectedHour = dateTime.hour;
                    selectedMinute = dateTime.minute;
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getThemeModeText(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light: return '明亮';
      case AppThemeMode.dark: return '暗黑';
      case AppThemeMode.system: return '跟随系统';
      case AppThemeMode.minimal: return '简约';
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
    showCustomActionSheet(
      context: context,
      title: '主题模式',
      actions: [
        CustomActionSheetAction(
          onPressed: () async {
            await ref.read(themeProvider.notifier).setThemeMode(AppThemeMode.minimal);
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('简约'),
        ),
        CustomActionSheetAction(
          onPressed: () async {
            await ref.read(themeProvider.notifier).setThemeMode(AppThemeMode.light);
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('明亮'),
        ),
        CustomActionSheetAction(
          onPressed: () async {
            await ref.read(themeProvider.notifier).setThemeMode(AppThemeMode.dark);
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('暗黑'),
        ),
        CustomActionSheetAction(
          onPressed: () async {
            await ref.read(themeProvider.notifier).setThemeMode(AppThemeMode.system);
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('跟随系统'),
        ),
      ],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
    );
  }

  void _showAccentColorPicker(BuildContext context, WidgetRef ref) {
    showCustomActionSheet(
      context: context,
      title: '主题色',
      actions: [
        _buildColorAction(context, ref, '蓝色', 'blue', Colors.blue),
        _buildColorAction(context, ref, '绿色', 'green', Colors.green),
        _buildColorAction(context, ref, '橙色', 'orange', Colors.orange),
        _buildColorAction(context, ref, '粉色', 'pink', Colors.pink),
        _buildColorAction(context, ref, '紫色', 'purple', Colors.purple),
      ],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
    );
  }

  CustomActionSheetAction _buildColorAction(
    BuildContext context,
    WidgetRef ref,
    String label,
    String colorKey,
    Color color,
  ) {
    return CustomActionSheetAction(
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
    showCustomActionSheet(
      context: context,
      title: '动画风格',
      actions: [
        CustomActionSheetAction(
          onPressed: () {
            _setSetting('animation_style', 'basic');
            Navigator.pop(context);
          },
          child: const Text('基础'),
        ),
        CustomActionSheetAction(
          onPressed: () {
            _setSetting('animation_style', 'fancy');
            Navigator.pop(context);
          },
          child: const Text('华丽'),
        ),
      ],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
    );
  }

  String _getTtsVoiceText(String ttsVoice) {
    switch (ttsVoice) {
      case 'us': return '美式';
      case 'uk': return '英式';
      case 'both': return '两者';
      default: return '美式';
    }
  }

  void _showTtsVoicePicker(BuildContext context) {
    showCustomActionSheet(
      context: context,
      title: '发音偏好',
      actions: [
        CustomActionSheetAction(
          onPressed: () {
            _setSetting('tts_voice', 'us');
            Navigator.pop(context);
          },
          child: const Text('美式'),
        ),
        CustomActionSheetAction(
          onPressed: () {
            _setSetting('tts_voice', 'uk');
            Navigator.pop(context);
          },
          child: const Text('英式'),
        ),
        CustomActionSheetAction(
          onPressed: () {
            _setSetting('tts_voice', 'both');
            Navigator.pop(context);
          },
          child: const Text('两者（同时显示）'),
        ),
      ],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
    );
  }
}
