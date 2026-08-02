import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../data/models/deck_model.dart';
import '../../../domain/providers/deck_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../../widgets/empty_state_widget.dart';
import 'deck_detail_screen.dart';

/// 单词本列表页面
/// 展示所有单词本，支持创建、编辑和进入详情
class DeckListScreen extends ConsumerWidget {
  const DeckListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deckState = ref.watch(deckListProvider);
    final deckNotifier = ref.read(deckListProvider.notifier);
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final isMinimal = ref.watch(themeProvider).themeMode == AppThemeMode.minimal;

    return Scaffold(
      body: deckState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : deckState.decks.isEmpty
              ? _buildEmptyState(context, deckNotifier)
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
                      onEdit: () => _showEditDeckDialog(context, deckNotifier, deck),
                      onDelete: () => _confirmDelete(context, deckNotifier, deck),
                    );
                  },
                ),
      floatingActionButton: _AnimatedFab(
        onTap: () => _showCreateDeckDialog(context, deckNotifier),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, DeckListNotifier notifier) {
    return EmptyStateWidget(
      icon: CupertinoIcons.folder_fill,
      title: '还没有单词本',
      description: '创建你的第一个单词本，开始学习之旅',
      iconColor: const Color(0xFF007AFF),
      action: CupertinoButton.filled(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        borderRadius: BorderRadius.circular(12),
        onPressed: () => _showCreateDeckDialog(context, notifier),
        child: const Text('创建单词本'),
      ),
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

  void _showCreateDeckDialog(BuildContext context, DeckListNotifier notifier) {
    final nameController = TextEditingController();
    final descController = TextEditingController();

    showCupertinoDialog(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('新建单词本'),
        content: Column(
          children: [
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: nameController,
              placeholder: '单词本名称',
              autofocus: true,
            ),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: descController,
              placeholder: '描述（可选）',
            ),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('取消'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            child: const Text('创建'),
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              final success = await notifier.createDeck(
                name,
                description: descController.text.trim(),
              );
              if (context.mounted) {
                if (success) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('单词本创建成功'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('单词本创建失败，请重试'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  void _showEditDeckDialog(BuildContext context, DeckListNotifier notifier, DeckModel deck) {
    final nameController = TextEditingController(text: deck.name);
    final descController = TextEditingController(text: deck.description ?? '');

    showCupertinoDialog(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('编辑单词本'),
        content: Column(
          children: [
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: nameController,
              placeholder: '单词本名称',
              autofocus: true,
            ),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: descController,
              placeholder: '描述（可选）',
            ),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('取消'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            child: const Text('保存'),
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              final success = await notifier.updateDeck(
                deck.id,
                name: name,
                description: descController.text.trim(),
              );
              if (success && context.mounted) {
                Navigator.pop(context);
              }
            },
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, DeckListNotifier notifier, DeckModel deck) {
    if (deck.isDefault || deck.isSystem) {
      showCupertinoDialog(
        context: context,
        builder: (_) => CupertinoAlertDialog(
          title: const Text('无法删除'),
          content: Text(deck.isDefault ? '默认单词本不能删除。' : '系统单词本不能删除。'),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(context),
              child: const Text('知道了'),
            ),
          ],
        ),
      );
      return;
    }

    final displayName = deck.isDefault
        ? (AppLocalizations.of(context)?.defaultDeck ?? deck.name)
        : deck.name;

    showCupertinoDialog(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('删除单词本'),
        content: Text('确定要删除「$displayName」吗？此操作不可恢复，单词本中的所有单词也将被删除。'),
        actions: [
          CupertinoDialogAction(
            child: const Text('取消'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('删除'),
            onPressed: () async {
              await notifier.deleteDeck(deck.id);
              if (context.mounted) Navigator.pop(context);
            },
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
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _DeckCard({
    required this.deck,
    required this.isLight,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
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

    if (deck.isSystem) return card;

    return Slidable(
      endActionPane: ActionPane(
        motion: const BehindMotion(),
        extentRatio: deck.isDefault ? 0.25 : 0.5,
        children: [
          if (!deck.isDefault)
            SlidableAction(
              onPressed: (_) => onDelete(),
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              icon: CupertinoIcons.delete,
              label: '删除',
            ),
          SlidableAction(
            onPressed: (_) => onEdit(),
            backgroundColor: const Color(0xFF007AFF),
            foregroundColor: Colors.white,
            icon: CupertinoIcons.pencil,
            label: '编辑',
          ),
        ],
      ),
      child: card,
    );
  }
}

/// 带动画的悬浮添加按钮
/// 鼠标悬停时加号持续快速顺时针旋转
class _AnimatedFab extends StatefulWidget {
  final VoidCallback onTap;

  const _AnimatedFab({required this.onTap});

  @override
  State<_AnimatedFab> createState() => _AnimatedFabState();
}

class _AnimatedFabState extends State<_AnimatedFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 80),
      child: MouseRegion(
        onEnter: (_) => _controller.repeat(),
        onExit: (_) {
          _controller.stop();
          _controller.reset();
        },
        child: Material(
          color: const Color(0xFFB3D9FF),
          shape: const CircleBorder(),
          child: InkWell(
            onTap: widget.onTap,
            customBorder: const CircleBorder(),
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              child: RotationTransition(
                turns: _controller,
                child: const Icon(
                  CupertinoIcons.add,
                  color: Color(0xFF007AFF),
                  size: 18,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
