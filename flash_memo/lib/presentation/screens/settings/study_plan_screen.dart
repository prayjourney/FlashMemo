import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/deck_model.dart';
import '../../../data/repositories/deck_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../domain/providers/deck_provider.dart';
import '../../../core/utils/deck_display.dart';
import '../../widgets/app_ui.dart';
import '../../../../l10n/app_text.dart';

/// 学习计划设置页面
/// 配置每日学习的单词本和学习数量
class StudyPlanScreen extends ConsumerStatefulWidget {
  const StudyPlanScreen({super.key});

  @override
  ConsumerState<StudyPlanScreen> createState() => _StudyPlanScreenState();
}

class _StudyPlanScreenState extends ConsumerState<StudyPlanScreen> {
  final SettingsRepository _settingsRepository = SettingsRepository();
  final DeckRepository _deckRepository = DeckRepository();

  DeckModel? _selectedDeck;
  int _dailyCount = 10;
  int _difficultyLevel = 1;
  bool _isLoading = true;
  bool _hasPlan = false;
  bool _useExpansionDeck = false;

  @override
  void initState() {
    super.initState();
    _loadPlan();
  }

  /// 加载当前学习计划
  Future<void> _loadPlan() async {
    final deckIdStr = await _settingsRepository.getSettingWithDefault('study_plan_deck_id');
    final dailyCountStr = await _settingsRepository.getSettingWithDefault('study_plan_daily_count');

    if (deckIdStr == 'expansion') {
      setState(() {
        _useExpansionDeck = true;
        _hasPlan = true;
      });
    } else if (deckIdStr.isNotEmpty) {
      final deckId = int.tryParse(deckIdStr);
      if (deckId != null) {
        final deck = await _deckRepository.getDeckById(deckId);
        if (deck != null) {
          setState(() {
            _selectedDeck = deck;
            _hasPlan = true;
          });
        }
      }
    } else {
      // 默认选中默认单词本
      final defaultDeck = await _deckRepository.getDefaultDeck();
      if (defaultDeck != null) {
        setState(() {
          _selectedDeck = defaultDeck;
        });
      }
    }

    if (dailyCountStr.isNotEmpty) {
      final count = int.tryParse(dailyCountStr);
      if (count != null) {
        setState(() => _dailyCount = count);
      }
    }

    final difficultyStr = await _settingsRepository.getSettingWithDefault('study_plan_difficulty_level');
    if (difficultyStr.isNotEmpty) {
      final level = int.tryParse(difficultyStr);
      if (level != null) {
        setState(() => _difficultyLevel = level);
      }
    }

    setState(() => _isLoading = false);
  }

  /// 保存学习计划
  Future<void> _savePlan() async {
    if (!_useExpansionDeck && _selectedDeck == null) {
      _showTip(tr('请先选择一个单词本或选择扩展单词本'));
      return;
    }

    final deckId = _useExpansionDeck ? 'expansion' : '${_selectedDeck!.id}';
    await _settingsRepository.setSetting('study_plan_deck_id', deckId);
    await _settingsRepository.setSetting('study_plan_daily_count', '$_dailyCount');
    await _settingsRepository.setSetting('study_plan_difficulty_level', '$_difficultyLevel');

    if (mounted) {
      _showTip(tr('学习计划已保存'));
      Navigator.pop(context, true);
    }
  }

  /// 清除学习计划
  Future<void> _clearPlan() async {
    await _settingsRepository.setSetting('study_plan_deck_id', '');
    await _settingsRepository.setSetting('study_plan_daily_count', '');
    await _settingsRepository.setSetting('study_plan_difficulty_level', '');

    setState(() {
      _selectedDeck = null;
      _hasPlan = false;
      _useExpansionDeck = false;
      _dailyCount = 10;
      _difficultyLevel = 1;
    });

    if (mounted) _showTip(tr('学习计划已清除'));
  }

  void _showTip(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final deckState = ref.watch(deckListProvider);

    return AppSubPageScaffold(
      title: tr('学习计划'),
      body: _isLoading
          ? const Center(child: CupertinoActivityIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppSectionHeader(
                    tr('选择单词本'),
                    padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
                  ),
                  _buildDeckSelector(deckState.decks),

                  // 单词难度（仅对扩展单词本生效）
                  if (_useExpansionDeck) ...[
                    AppSectionHeader(tr('单词难度')),
                    _buildDifficultySelector(),
                  ],

                  AppSectionHeader(tr('每日学习数量')),
                  _buildDailyCountSelector(),
                  const SizedBox(height: 24),

                  AppPrimaryButton(
                    label: _hasPlan ? tr('更新计划') : tr('保存计划'),
                    onPressed: _savePlan,
                  ),
                  if (_hasPlan) ...[
                    const SizedBox(height: 12),
                    AppSecondaryButton(
                      label: tr('清除计划'),
                      onPressed: _clearPlan,
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  /// 单词本选择器
  Widget _buildDeckSelector(List<DeckModel> decks) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    if (decks.isEmpty) {
      return AppCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              CupertinoIcons.exclamationmark_circle,
              color: AppTheme.textSecondary(context),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(tr('暂无单词本，请先创建一个'))),
          ],
        ),
      );
    }

    final specs = <(String, String, Color, IconData, bool, VoidCallback)>[];
    for (final deck in decks.where((d) => d.isDefault)) {
      final isSelected = !_useExpansionDeck && _selectedDeck?.id == deck.id;
      final accentColor = AppTheme.accentColors.values.elementAt(
        deck.color % AppTheme.accentColors.length,
      );
      specs.add((
        deckDisplayName(deck),
        tr('{count} 个单词', {'count': '${deck.wordCount}'}),
        accentColor,
        CupertinoIcons.folder_fill,
        isSelected,
        () => setState(() {
          _selectedDeck = deck;
          _useExpansionDeck = false;
        }),
      ));
    }

    // 扩展单词本选项
    specs.add((
      tr('扩展单词本'),
      tr('每日从内置词库按单词难度导入新词'),
      primary,
      CupertinoIcons.globe,
      _useExpansionDeck,
      () => setState(() {
        _useExpansionDeck = true;
        _selectedDeck = null;
      }),
    ));

    // 其他单词本（含用户自建等）
    for (final deck in decks.where((d) => !d.isDefault && !isExtensionDeck(d))) {
      final isSelected = !_useExpansionDeck && _selectedDeck?.id == deck.id;
      final accentColor = AppTheme.accentColors.values.elementAt(
        deck.color % AppTheme.accentColors.length,
      );
      specs.add((
        deckDisplayName(deck),
        tr('{count} 个单词', {'count': '${deck.wordCount}'}),
        accentColor,
        CupertinoIcons.folder_fill,
        isSelected,
        () => setState(() {
          _selectedDeck = deck;
          _useExpansionDeck = false;
        }),
      ));
    }

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < specs.length; i++)
            AppListRow(
              showDivider: i != specs.length - 1,
              showChevron: false,
              leading: AppIconBadge(
                icon: specs[i].$4,
                color: specs[i].$3,
                size: 34,
                iconSize: 16,
              ),
              title: specs[i].$1,
              subtitle: specs[i].$2,
              trailing: specs[i].$5
                  ? Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      color: specs[i].$3,
                      size: 22,
                    )
                  : null,
              onTap: specs[i].$6,
            ),
        ],
      ),
    );
  }

  /// 每日数量选择器
  Widget _buildDailyCountSelector() {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 9, 12, 9),
      child: Row(
        children: [
          Expanded(
            child: Text(tr('学习数量'), style: theme.textTheme.titleMedium),
          ),
          AppCircleButton(
            icon: CupertinoIcons.minus,
            size: 32,
            iconSize: 14,
            color: _dailyCount > 1 ? primary : AppTheme.textTertiary(context),
            backgroundColor: primary.withValues(alpha: 0.10),
            onTap: _dailyCount > 1
                ? () => setState(() => _dailyCount--)
                : null,
          ),
          SizedBox(
            width: 46,
            child: Text(
              '$_dailyCount',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
          ),
          AppCircleButton(
            icon: CupertinoIcons.plus,
            size: 32,
            iconSize: 14,
            color: primary,
            backgroundColor: primary.withValues(alpha: 0.10),
            onTap: () => setState(() => _dailyCount++),
          ),
        ],
      ),
    );
  }

  /// 单词难度选择器
  Widget _buildDifficultySelector() {
    final options = [
      (label: tr('初级 (A1-A2)'), level: 1, color: AppTheme.green),
      (label: tr('中级 (B1-B2)'), level: 2, color: AppTheme.orange),
      (label: tr('高级 (C1-C2)'), level: 3, color: AppTheme.red),
    ];

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < options.length; i++)
            AppListRow(
              showDivider: i != options.length - 1,
              showChevron: false,
              leading: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: options[i].color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: options[i].color,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              title: options[i].label,
              trailing: _difficultyLevel == options[i].level
                  ? Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      color: options[i].color,
                      size: 22,
                    )
                  : null,
              onTap: () =>
                  setState(() => _difficultyLevel = options[i].level),
            ),
        ],
      ),
    );
  }
}
