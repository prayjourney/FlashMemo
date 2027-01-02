import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/deck_display.dart';
import '../../../data/models/deck_model.dart';
import '../../../domain/providers/deck_provider.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/empty_state_widget.dart';
import 'deck_detail_screen.dart';
import 'global_word_search_screen.dart';
import '../../../../l10n/app_text.dart';

/// 单词本列表页面
/// 展示所有单词本，点击进入详情
class DeckListScreen extends ConsumerWidget {
  const DeckListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deckState = ref.watch(deckListProvider);

    return Scaffold(
      body: deckState.isLoading
          ? const Center(child: CupertinoActivityIndicator())
          : deckState.decks.isEmpty
              ? _buildEmptyState(context)
              : SafeArea(
              bottom: false,
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    AppPageHeader(
                      title: tr('单词本'),
                      subtitle: tr('{decks} 个单词本 · {words} 个单词', {
                        'decks': '${deckState.decks.length}',
                        'words':
                            '${deckState.decks.fold<int>(0, (sum, d) => sum + d.wordCount)}',
                      }),
                      padding: const EdgeInsets.fromLTRB(4, 20, 4, 14),
                      trailing: AppCircleButton(
                        icon: CupertinoIcons.search,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const GlobalWordSearchScreen(),
                          ),
                        ),
                      ),
                    ),
                    ...deckState.decks.map((deck) => _DeckCard(
                          deck: deck,
                          onTap: () {
                            ref.read(selectedDeckProvider.notifier).state = deck;
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => DeckDetailScreen(deck: deck),
                              ),
                            );
                          },
                        )),
                  ],
                ),
              ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return EmptyStateWidget(
      icon: CupertinoIcons.folder,
      title: tr('还没有单词本'),
      description: tr('去「我的 → 单词本管理」创建你的第一个单词本'),
      iconColor: AppTheme.blue,
    );
  }
}

/// 单词本卡片组件
class _DeckCard extends StatelessWidget {
  final DeckModel deck;
  final VoidCallback onTap;

  const _DeckCard({required this.deck, required this.onTap});

  /// 判断是否为收藏单词本
  bool get _isFavoriteDeck => isFavoriteDeck(deck);

  /// 获取显示名称
  String _getDisplayName(BuildContext context) => deckDisplayName(deck);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isFavorite = _isFavoriteDeck;
    final accentColor = isFavorite
        ? AppTheme.orange
        : AppTheme.accentColors.values.elementAt(
            deck.color % AppTheme.accentColors.length,
          );

    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: onTap,
      child: Row(
        children: [
          AppIconBadge(
            icon: isFavorite ? CupertinoIcons.star_fill : CupertinoIcons.folder_fill,
            color: accentColor,
            size: 42,
            iconSize: 20,
            radius: AppRadius.md,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        _getDisplayName(context),
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (deck.isSystem) ...[
                      const SizedBox(width: 6),
                      Text(
                        tr('系统'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppTheme.textTertiary(context),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
                if (deck.description != null && deck.description!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      deckDisplayDescription(deck),
                      style: theme.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${deck.wordCount}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppTheme.textPrimary(context),
                ),
              ),
              Text(
                tr('词'),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppTheme.textTertiary(context),
                ),
              ),
            ],
          ),
          const SizedBox(width: 2),
          Icon(
            CupertinoIcons.chevron_right,
            size: 15,
            color: AppTheme.textTertiary(context),
          ),
        ],
      ),
    );
  }
}
