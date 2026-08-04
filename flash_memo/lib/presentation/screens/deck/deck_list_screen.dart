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
      // 添加按钮已移到标题栏右侧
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
    final totalWords = deckState.decks.fold<int>(0, (sum, d) => sum + d.wordCount);
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '单词本',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: isMinimal ? null : Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${deckState.decks.length} 个单词本 · $totalWords 个单词',
            style: TextStyle(
              fontSize: 14,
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

  @override
  Widget build(BuildContext context) {
    final accentColor = AppTheme.accentColors.values.elementAt(
      deck.color % AppTheme.accentColors.length,
    );

    final card = Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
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
        child: Padding(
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
                  CupertinoIcons.folder_fill,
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
                      deck.isDefault
                          ? (AppLocalizations.of(context)?.defaultDeck ?? deck.name)
                          : deck.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.01,
                      ),
                    ),
                    if (deck.description != null && deck.description!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          deck.description!,
                          style: TextStyle(
                            fontSize: 13,
                            color: isLight
                                ? AppTheme.lightTextSecondary
                                : AppTheme.darkTextSecondary,
                            height: 1.5,
                          ),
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
                  '${deck.wordCount} 个单词',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isLight
                        ? AppTheme.lightTextTertiary
                        : AppTheme.darkTextTertiary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return card;
  }
}
