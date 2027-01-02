import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/phonetic_display_provider.dart';
import '../../../core/theme/animation_config_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../domain/services/notification_service.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/custom_action_sheet.dart';
import '../../../../l10n/app_text.dart';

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
    final themeState = ref.watch(themeProvider);
    final useBracket = ref.watch(phoneticDisplayProvider);

    return AppSubPageScaffold(
      title: tr('设置'),
      body: _isLoading
          ? const Center(child: CupertinoActivityIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                AppSectionHeader(
                  tr('外观'),
                  padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
                ),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _buildSettingItem(
                        context,
                        icon: CupertinoIcons.sun_max_fill,
                        color: AppTheme.orange,
                        title: tr('主题模式'),
                        value: _getThemeModeText(themeState.themeMode),
                        onTap: () => _showThemeModePicker(context, ref),
                      ),
                      _buildSettingItem(
                        context,
                        icon: CupertinoIcons.paintbrush_fill,
                        color: AppTheme.purple,
                        title: tr('主题色'),
                        value: _getAccentColorText(themeState.accentColor),
                        onTap: () => _showAccentColorPicker(context, ref),
                      ),
                      _buildSettingItem(
                        context,
                        icon: CupertinoIcons.wand_stars,
                        color: AppTheme.indigo,
                        title: tr('动画风格'),
                        value: _animationStyle == 'fancy' ? tr('华丽') : tr('基础'),
                        showDivider: false,
                        onTap: () => _showAnimationStylePicker(context),
                      ),
                    ],
                  ),
                ),
                AppSectionHeader(tr('词典')),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: _buildSettingItem(
                    context,
                    icon: CupertinoIcons.textformat_123,
                    color: AppTheme.blue,
                    title: tr('音标括号'),
                    value: useBracket ? tr('显示为 /wɪð/') : tr('显示为 [wɪð]'),
                    showDivider: false,
                    onTap: () async {
                      await ref
                          .read(phoneticDisplayProvider.notifier)
                          .setValue(!useBracket);
                    },
                    trailing: CupertinoSwitch(
                      value: useBracket,
                      activeTrackColor: theme.colorScheme.primary,
                      onChanged: (value) async {
                        await ref
                            .read(phoneticDisplayProvider.notifier)
                            .setValue(value);
                      },
                    ),
                  ),
                ),
                AppSectionHeader(tr('语音')),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: _buildSettingItem(
                    context,
                    icon: CupertinoIcons.speaker_2_fill,
                    color: AppTheme.teal,
                    title: tr('发音偏好'),
                    value: _getTtsVoiceText(_ttsVoice),
                    showDivider: false,
                    onTap: () => _showTtsVoicePicker(context),
                  ),
                ),
                AppSectionHeader(tr('通知')),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: _buildSettingItem(
                    context,
                    icon: CupertinoIcons.bell_fill,
                    color: AppTheme.orange,
                    title: tr('学习提醒'),
                    value: _notificationEnabled ? _notificationTime : tr('已关闭'),
                    showDivider: false,
                    onTap: _notificationEnabled
                        ? () => _showNotificationTimePicker(context)
                        : null,
                    trailing: CupertinoSwitch(
                      value: _notificationEnabled,
                      activeTrackColor: theme.colorScheme.primary,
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
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildSettingItem(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    String? value,
    VoidCallback? onTap,
    Widget? trailing,
    bool showDivider = true,
  }) {
    return AppListRow(
      leading: AppIconBadge(icon: icon, color: color),
      title: title,
      subtitle: value,
      trailing: trailing,
      onTap: onTap,
      showDivider: showDivider,
    );
  }

  void _showNotificationTimePicker(BuildContext context) {
    final parts = _notificationTime.split(':');
    var selectedHour = int.tryParse(parts[0]) ?? 20;
    var selectedMinute = int.tryParse(parts[1]) ?? 0;

    showAppSheet<void>(
      context,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return AppSheetSurface(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        child: Text(
                          tr('取消'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textSecondary(sheetContext),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(tr('学习提醒'), style: theme.textTheme.titleMedium),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () async {
                          final timeStr =
                              '${selectedHour.toString().padLeft(2, '0')}:${selectedMinute.toString().padLeft(2, '0')}';
                          Navigator.pop(sheetContext);
                          await _settingsRepository.setSetting(
                            'notification_time',
                            timeStr,
                          );
                          if (mounted) {
                            setState(() => _notificationTime = timeStr);
                          }
                          if (_notificationEnabled) {
                            await NotificationService()
                                .scheduleDailyNotification(timeStr);
                          }
                        },
                        child: Text(tr('完成')),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(
                height: 210,
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.time,
                  use24hFormat: true,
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
        );
      },
    );
  }

  String _getThemeModeText(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light: return tr('明亮');
      case AppThemeMode.dark: return tr('暗黑');
      case AppThemeMode.system: return tr('跟随系统');
      case AppThemeMode.minimal: return tr('简约');
    }
  }

  String _getAccentColorText(String accentColor) {
    switch (accentColor) {
      case 'blue': return tr('蓝色');
      case 'green': return tr('绿色');
      case 'orange': return tr('橙色');
      case 'pink': return tr('粉色');
      case 'purple': return tr('紫色');
      default: return tr('蓝色');
    }
  }

  void _showThemeModePicker(BuildContext context, WidgetRef ref) {
    showCustomActionSheet(
      context: context,
      title: tr('主题模式'),
      actions: [
        CustomActionSheetAction(
          onPressed: () async {
            await ref.read(themeProvider.notifier).setThemeMode(AppThemeMode.minimal);
            if (context.mounted) Navigator.pop(context);
          },
          child: Text(tr('简约')),
        ),
        CustomActionSheetAction(
          onPressed: () async {
            await ref.read(themeProvider.notifier).setThemeMode(AppThemeMode.light);
            if (context.mounted) Navigator.pop(context);
          },
          child: Text(tr('明亮')),
        ),
        CustomActionSheetAction(
          onPressed: () async {
            await ref.read(themeProvider.notifier).setThemeMode(AppThemeMode.dark);
            if (context.mounted) Navigator.pop(context);
          },
          child: Text(tr('暗黑')),
        ),
        CustomActionSheetAction(
          onPressed: () async {
            await ref.read(themeProvider.notifier).setThemeMode(AppThemeMode.system);
            if (context.mounted) Navigator.pop(context);
          },
          child: Text(tr('跟随系统')),
        ),
      ],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('取消')),
      ),
    );
  }

  void _showAccentColorPicker(BuildContext context, WidgetRef ref) {
    showCustomActionSheet(
      context: context,
      title: tr('主题色'),
      actions: [
        _buildColorAction(context, ref, tr('蓝色'), 'blue', AppTheme.accentColors['blue']!),
        _buildColorAction(context, ref, tr('绿色'), 'green', AppTheme.accentColors['green']!),
        _buildColorAction(context, ref, tr('橙色'), 'orange', AppTheme.accentColors['orange']!),
        _buildColorAction(context, ref, tr('粉色'), 'pink', AppTheme.accentColors['pink']!),
        _buildColorAction(context, ref, tr('紫色'), 'purple', AppTheme.accentColors['purple']!),
      ],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('取消')),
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
      title: tr('动画风格'),
      actions: [
        CustomActionSheetAction(
          onPressed: () {
            _setSetting('animation_style', 'basic');
            Navigator.pop(context);
          },
          child: Text(tr('基础')),
        ),
        CustomActionSheetAction(
          onPressed: () {
            _setSetting('animation_style', 'fancy');
            Navigator.pop(context);
          },
          child: Text(tr('华丽')),
        ),
      ],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('取消')),
      ),
    );
  }

  String _getTtsVoiceText(String ttsVoice) {
    switch (ttsVoice) {
      case 'us': return tr('美式');
      case 'uk': return tr('英式');
      case 'both': return tr('两者');
      default: return tr('美式');
    }
  }

  void _showTtsVoicePicker(BuildContext context) {
    showCustomActionSheet(
      context: context,
      title: tr('发音偏好'),
      actions: [
        CustomActionSheetAction(
          onPressed: () {
            _setSetting('tts_voice', 'us');
            Navigator.pop(context);
          },
          child: Text(tr('美式')),
        ),
        CustomActionSheetAction(
          onPressed: () {
            _setSetting('tts_voice', 'uk');
            Navigator.pop(context);
          },
          child: Text(tr('英式')),
        ),
        CustomActionSheetAction(
          onPressed: () {
            _setSetting('tts_voice', 'both');
            Navigator.pop(context);
          },
          child: Text(tr('两者（同时显示）')),
        ),
      ],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('取消')),
      ),
    );
  }
}
