import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../data/models/deck_model.dart';
import '../../../data/repositories/deck_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../domain/providers/deck_provider.dart';
import '../../../l10n/generated/app_localizations.dart';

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
      _showTip('请先选择一个单词本或选择扩展单词本');
      return;
    }

    final deckId = _useExpansionDeck ? 'expansion' : '${_selectedDeck!.id}';
    await _settingsRepository.setSetting('study_plan_deck_id', deckId);
    await _settingsRepository.setSetting('study_plan_daily_count', '$_dailyCount');
    await _settingsRepository.setSetting('study_plan_difficulty_level', '$_difficultyLevel');

    if (mounted) {
      _showTip('学习计划已保存');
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

    if (mounted) _showTip('学习计划已清除');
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
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final isMinimal = ref.watch(themeProvider).themeMode == AppThemeMode.minimal;
    final deckState = ref.watch(deckListProvider);

    return Scaffold(
      body: Stack(
        children: [
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 72, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 单词本选择
                        _buildSectionTitle('选择单词本', theme, isMinimal),
                        const SizedBox(height: 8),
                        _buildDeckSelector(deckState.decks, isLight),
                        const SizedBox(height: 24),

                        // 单词难度（仅对扩展单词本生效）
                        if (_useExpansionDeck) ...[
                          _buildSectionTitle('单词难度', theme, isMinimal),
                          const SizedBox(height: 8),
                          _buildDifficultySelector(theme, isLight),
                          const SizedBox(height: 24),
                        ],

                        // 每日学习数量
                        _buildSectionTitle('每日学习数量', theme, isMinimal),
                        const SizedBox(height: 8),
                        _buildDailyCountSelector(theme, isLight),
                        const SizedBox(height: 24),

                        // 保存按钮
                        SizedBox(
                          width: double.infinity,
                          child: TextButton(
                            onPressed: _savePlan,
                            style: ButtonStyle(
                              backgroundColor: WidgetStateProperty.resolveWith((states) {
                                if (states.contains(WidgetState.pressed) ||
                                    states.contains(WidgetState.hovered)) {
                                  return Colors.transparent;
                                }
                                return theme.colorScheme.primary.withOpacity(0.12);
                              }),
                              foregroundColor: WidgetStateProperty.all(
                                isLight
                                    ? AppTheme.lightTextPrimary
                                    : AppTheme.darkTextPrimary,
                              ),
                              side: WidgetStateProperty.all(
                                BorderSide(
                                  color: theme.colorScheme.primary.withOpacity(0.3),
                                ),
                              ),
                              shape: WidgetStateProperty.all(
                                RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              padding: WidgetStateProperty.all(
                                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              ),
                              minimumSize: WidgetStateProperty.all(const Size(0, 40)),
                              overlayColor: WidgetStateProperty.all(Colors.transparent),
                              elevation: WidgetStateProperty.all(0),
                              textStyle: WidgetStateProperty.all(
                                theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            child: Text(_hasPlan ? '更新计划' : '保存计划'),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 清除按钮
                        if (_hasPlan)
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: _clearPlan,
                              child: Text(
                                '清除计划',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                      ],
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
                        '学习计划',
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

  Widget _buildSectionTitle(String title, ThemeData theme, bool isMinimal) {
    return Text(
      title,
      style: theme.textTheme.titleLarge?.copyWith(
        color: isMinimal
            ? theme.colorScheme.primary.withOpacity(0.7)
            : theme.colorScheme.primary,
      ),
    );
  }

  /// 单词本选择器
  Widget _buildDeckSelector(List<DeckModel> decks, bool isLight) {
    final theme = Theme.of(context);
    if (decks.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              CupertinoIcons.exclamationmark_circle,
              color: isLight
                  ? AppTheme.lightTextSecondary
                  : AppTheme.darkTextSecondary,
            ),
            const SizedBox(width: 12),
            const Expanded(child: Text('暂无单词本，请先创建一个')),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // 默认单词本
          ...decks.where((d) => d.isDefault).map((deck) {
            final isSelected = !_useExpansionDeck && _selectedDeck?.id == deck.id;
            final accentColor = AppTheme.accentColors.values.elementAt(
              deck.color % AppTheme.accentColors.length,
            );

            return InkWell(
              onTap: () => setState(() {
                _selectedDeck = deck;
                _useExpansionDeck = false;
              }),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isLight
                          ? Colors.black.withOpacity(0.05)
                          : Colors.white.withOpacity(0.05),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            deck.isDefault
                                ? (AppLocalizations.of(context)?.defaultDeck ?? deck.name)
                                : deck.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
                              color: isSelected
                                  ? accentColor
                                  : (isLight
                                      ? AppTheme.lightTextPrimary
                                      : AppTheme.darkTextPrimary),
                            ),
                          ),
                          Text(
                            '${deck.wordCount} 个单词',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      Icon(
                        CupertinoIcons.checkmark,
                        color: accentColor,
                        size: 20,
                      ),
                  ],
                ),
              ),
            );
          }),
          // 扩展单词本选项
          InkWell(
            onTap: () => setState(() {
              _useExpansionDeck = true;
              _selectedDeck = null;
            }),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: isLight
                        ? Colors.black.withOpacity(0.05)
                        : Colors.white.withOpacity(0.05),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '扩展单词本',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: _useExpansionDeck ? FontWeight.w500 : FontWeight.normal,
                            color: _useExpansionDeck
                                ? Theme.of(context).colorScheme.primary
                                : (isLight
                                    ? AppTheme.lightTextPrimary
                                    : AppTheme.darkTextPrimary),
                          ),
                        ),
                        Text(
                          '每日从内置词库按单词难度导入新词',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (_useExpansionDeck)
                    Icon(
                      CupertinoIcons.checkmark,
                      color: Theme.of(context).colorScheme.primary,
                      size: 20,
                    ),
                ],
              ),
            ),
          ),
          // 用户自建单词本
          ...decks.where((d) => !d.isSystem && !d.isDefault).map((deck) {
            final isSelected = !_useExpansionDeck && _selectedDeck?.id == deck.id;
            final accentColor = AppTheme.accentColors.values.elementAt(
              deck.color % AppTheme.accentColors.length,
            );

            return InkWell(
              onTap: () => setState(() {
                _selectedDeck = deck;
                _useExpansionDeck = false;
              }),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: isLight
                          ? Colors.black.withOpacity(0.05)
                          : Colors.white.withOpacity(0.05),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            deck.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
                              color: isSelected
                                  ? accentColor
                                  : (isLight
                                      ? AppTheme.lightTextPrimary
                                      : AppTheme.darkTextPrimary),
                            ),
                          ),
                          Text(
                            '${deck.wordCount} 个单词',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      Icon(
                        CupertinoIcons.checkmark,
                        color: accentColor,
                        size: 20,
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  /// 每日数量选择器
  Widget _buildDailyCountSelector(ThemeData theme, bool isLight) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '学习数量',
            style: theme.textTheme.bodyMedium,
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(CupertinoIcons.minus_circle, size: 20),
                onPressed: _dailyCount > 1
                    ? () => setState(() => _dailyCount--)
                    : null,
                color: theme.colorScheme.primary,
              ),
              Text(
                '$_dailyCount',
                style: theme.textTheme.titleMedium,
              ),
              IconButton(
                icon: const Icon(CupertinoIcons.plus_circle, size: 20),
                onPressed: () => setState(() => _dailyCount++),
                color: theme.colorScheme.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 单词难度选择器
  Widget _buildDifficultySelector(ThemeData theme, bool isLight) {
    final options = [
      (label: '初级 (A1-A2)', level: 1, color: const Color(0xFF34C759)),
      (label: '中级 (B1-B2)', level: 2, color: const Color(0xFFFF9500)),
      (label: '高级 (C1-C2)', level: 3, color: const Color(0xFFFF3B30)),
    ];

    return Container(
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: options.map((option) {
          final isSelected = _difficultyLevel == option.level;
          return InkWell(
            onTap: () => setState(() => _difficultyLevel = option.level),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: isLight
                        ? Colors.black.withOpacity(0.05)
                        : Colors.white.withOpacity(0.05),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: option.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      option.label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
                        color: isSelected
                            ? option.color
                            : (isLight
                                ? AppTheme.lightTextPrimary
                                : AppTheme.darkTextPrimary),
                      ),
                    ),
                  ),
                  if (isSelected)
                    Icon(
                      CupertinoIcons.checkmark,
                      color: option.color,
                      size: 20,
                    ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

}
