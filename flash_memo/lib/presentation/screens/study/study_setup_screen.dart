import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/deck_model.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../domain/providers/deck_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'flashcard_screen.dart';

/// 学习设置页面
/// 选择单词本和每日目标后进入闪卡学习
class StudySetupScreen extends ConsumerStatefulWidget {
  final DeckModel? deck;

  const StudySetupScreen({super.key, this.deck});

  @override
  ConsumerState<StudySetupScreen> createState() => _StudySetupScreenState();
}

class _StudySetupScreenState extends ConsumerState<StudySetupScreen> {
  final ReviewRepository _reviewRepository = ReviewRepository();

  DeckModel? _selectedDeck;
  int _newWordCount = 10;
  int _reviewCount = 0;

  @override
  void initState() {
    super.initState();
    _selectedDeck = widget.deck;
    if (_selectedDeck != null) {
      _loadDueCount();
    }
  }

  /// 加载选中单词本的待复习数量
  Future<void> _loadDueCount() async {
    if (_selectedDeck == null) return;
    final dueCount = await _reviewRepository.getDueCount(_selectedDeck!.id);
    final newCount = await _reviewRepository.getNewWordCount(_selectedDeck!.id);
    if (mounted) {
      setState(() {
        _reviewCount = dueCount;
        // 新词上限不超过实际新词数量
        if (_newWordCount > newCount) {
          _newWordCount = newCount > 0 ? newCount : 0;
        }
      });
    }
  }

  /// 开始学习
  void _startStudy() {
    if (_selectedDeck == null) {
      _showSelectDeckHint();
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FlashcardScreen(
          deck: _selectedDeck!,
          newWordCount: _newWordCount,
          reviewCount: _reviewCount,
        ),
      ),
    );
  }

  void _showSelectDeckHint() {
    showCupertinoDialog(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('请选择单词本'),
        content: const Text('你需要先选择一个单词本才能开始学习'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final deckState = ref.watch(deckListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('学习'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题
            Text(
              '准备开始学习',
              style: theme.textTheme.displayMedium,
            ),
            const SizedBox(height: 8),
            Text(
              '选择单词本并设置今日学习目标',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isLight
                    ? AppTheme.lightTextSecondary
                    : AppTheme.darkTextSecondary,
              ),
            ),
            const SizedBox(height: 32),

            // 单词本选择
            Text(
              '选择单词本',
              style: theme.textTheme.headlineLarge,
            ),
            const SizedBox(height: 12),
            _buildDeckSelector(deckState.decks, isLight),
            const SizedBox(height: 32),

            // 学习目标设置
            if (_selectedDeck != null) ...[
              Text(
                '今日目标',
                style: theme.textTheme.headlineLarge,
              ),
              const SizedBox(height: 12),
              _buildTargetSettings(theme, isLight),
              const SizedBox(height: 32),
            ],

            // 开始学习按钮
            SizedBox(
              width: double.infinity,
              child: CupertinoButton.filled(
                onPressed: _startStudy,
                child: const Text('开始学习'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 单词本选择器
  Widget _buildDeckSelector(List<DeckModel> decks, bool isLight) {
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
        children: decks.map((deck) {
          final isSelected = _selectedDeck?.id == deck.id;
          final accentColor = AppTheme.accentColors.values.elementAt(
            deck.color % AppTheme.accentColors.length,
          );

          return InkWell(
            onTap: () {
              setState(() {
                _selectedDeck = deck;
              });
              _loadDueCount();
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                            color: isSelected
                                ? accentColor
                                : (isLight
                                    ? AppTheme.lightTextPrimary
                                    : AppTheme.darkTextPrimary),
                          ),
                        ),
                        if (deck.description != null &&
                            deck.description!.isNotEmpty)
                          Text(
                            deck.description!,
                            style: TextStyle(
                              fontSize: 13,
                              color: isLight
                                  ? AppTheme.lightTextSecondary
                                  : AppTheme.darkTextSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
        }).toList(),
      ),
    );
  }

  /// 学习目标设置
  Widget _buildTargetSettings(ThemeData theme, bool isLight) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // 复习数量（只读显示）
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '待复习',
                style: theme.textTheme.bodyLarge,
              ),
              Text(
                '$_reviewCount 个',
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: _reviewCount > 0
                      ? theme.colorScheme.primary
                      : (isLight
                          ? AppTheme.lightTextSecondary
                          : AppTheme.darkTextSecondary),
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          // 新词数量（可调节）
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '新词',
                style: theme.textTheme.bodyLarge,
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(CupertinoIcons.minus_circle),
                    onPressed: _newWordCount > 0
                        ? () => setState(() => _newWordCount--)
                        : null,
                    color: theme.colorScheme.primary,
                  ),
                  Text(
                    '$_newWordCount',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(CupertinoIcons.plus_circle),
                    onPressed: () => setState(() => _newWordCount++),
                    color: theme.colorScheme.primary,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
