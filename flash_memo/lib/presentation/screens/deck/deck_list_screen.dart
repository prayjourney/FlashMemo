import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../data/models/deck_model.dart';
import '../../../domain/providers/deck_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../widgets/empty_state_widget.dart';
import 'deck_detail_screen.dart';

/// 单词本列表页面
/// 展示所有单词本，点击进入详情
class DeckListScreen extends ConsumerWidget {
  const DeckListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deckState = ref.watch(deckListProvider);
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final isMinimal = ref.watch(themeProvider).themeMode == AppThemeMode.minimal;

    return Scaffold(
      body: deckState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : deckState.decks.isEmpty
              ? _buildEmptyState(context)
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: deckState.decks.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _buildHeader(context, deckState, isLight, isMinimal);
                    }
                    final deck = deckState.decks[index - 1];
                    return _DeckCard(
                      deck: deck,
                      isLight: isLight,
                      onTap: () {
                        ref.read(selectedDeckProvider.notifier).state = deck;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DeckDetailScreen(deck: deck),
                          ),
                        );
                      },
                    );
                  },
                ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return const EmptyStateWidget(
      icon: CupertinoIcons.folder_fill,
      title: '还没有单词本',
      description: '去设置中创建你的第一个单词本',
      iconColor: Color(0xFF007AFF),
    );
  }

  Widget _buildHeader(BuildContext context, DeckListState deckState, bool isLight, bool isMinimal) {
    final theme = Theme.of(context);
    final totalWords = deckState.decks.fold<int>(0, (sum, d) => sum + d.wordCount);
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '单词本',
            style: theme.textTheme.displayMedium?.copyWith(
              color: isMinimal ? Theme.of(context).colorScheme.primary.withOpacity(0.7) : Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${deckState.decks.length} 个单词本 · $totalWords 个单词',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isLight
                  ? AppTheme.lightTextSecondary
                  : AppTheme.darkTextSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// 单词本卡片组件
class _DeckCard extends StatelessWidget {
  final DeckModel deck;
  final bool isLight;
  final VoidCallback onTap;

  const _DeckCard({
    required this.deck,
    required this.isLight,
    required this.onTap,
  });

  /// 判断是否为收藏单词本
  bool get _isFavoriteDeck => deck.name == '收藏单词本';

  /// 获取显示名称
  String _getDisplayName(BuildContext context) {
    if (deck.isDefault) {
      return AppLocalizations.of(context)?.defaultDeck ?? deck.name;
    }
    if (_isFavoriteDeck) {
      return '收藏单词本';
    }
    return deck.name;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isFavorite = _isFavoriteDeck;
    final accentColor = isFavorite
        ? const Color(0xFFFF9500)
        : AppTheme.accentColors.values.elementAt(
            deck.color % AppTheme.accentColors.length,
          );

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(12),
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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isFavorite ? CupertinoIcons.star_fill : CupertinoIcons.folder_fill,
                      color: accentColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _getDisplayName(context),
                          style: theme.textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (deck.description != null && deck.description!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              deck.description!,
                              style: theme.textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      '${deck.wordCount} 词',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            // 系统单词本右上角标识
            if (deck.isSystem)
              Positioned(
                top: 8,
                right: 16,
                child: Icon(
                  CupertinoIcons.checkmark_seal_fill,
                  size: 12,
                  color: isLight
                      ? AppTheme.lightTextSecondary.withOpacity(0.35)
                      : AppTheme.darkTextSecondary.withOpacity(0.35),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
