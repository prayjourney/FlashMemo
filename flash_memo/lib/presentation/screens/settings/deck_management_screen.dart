import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/deck_model.dart';
import '../../../domain/providers/deck_provider.dart';
import '../../../core/utils/deck_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/custom_action_sheet.dart';
import '../../widgets/empty_state_widget.dart';
import '../../../../l10n/app_text.dart';

/// 单词本管理页面
/// 在设置中管理所有单词本：添加、编辑、删除、排序
class DeckManagementScreen extends ConsumerStatefulWidget {
  const DeckManagementScreen({super.key});

  @override
  ConsumerState<DeckManagementScreen> createState() => _DeckManagementScreenState();
}

class _DeckManagementScreenState extends ConsumerState<DeckManagementScreen> {
  @override
  Widget build(BuildContext context) {
    final deckState = ref.watch(deckListProvider);
    final deckNotifier = ref.read(deckListProvider.notifier);

    // 分离系统单词本和自建单词本
    final systemDecks = deckState.decks.where((d) => d.isSystem || d.isDefault).toList();
    final userDecks = deckState.decks.where((d) => !d.isSystem && !d.isDefault).toList();

    return AppSubPageScaffold(
      title: tr('单词本'),
      trailing: AppCircleButton(
        icon: CupertinoIcons.add,
        onTap: () => _showCreateDeckDialog(context, deckNotifier),
      ),
      body: deckState.isLoading
          ? const Center(child: CupertinoActivityIndicator())
          : deckState.decks.isEmpty
              ? _buildEmptyState(context)
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppSectionHeader(
                        tr('系统单词本'),
                        padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
                      ),
                      // 系统单词本（固定顺序，不可拖拽）
                      ...systemDecks.map((deck) => _DeckManagementCard(
                            deck: deck,
                            onEdit: () =>
                                _showEditDeckDialog(context, deckNotifier, deck),
                            onDelete: () =>
                                _confirmDelete(context, deckNotifier, deck),
                          )),
                      // 自建单词本区域
                      if (userDecks.isNotEmpty) ...[
                        AppSectionHeader(
                          tr('自建单词本'),
                          padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
                          trailing: Text(
                            tr('拖动排序'),
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                        SlidableAutoCloseBehavior(
                          child: ReorderableListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            buildDefaultDragHandles: false,
                            itemCount: userDecks.length,
                            onReorder: (oldIndex, newIndex) =>
                                _handleReorder(userDecks, oldIndex, newIndex),
                            proxyDecorator: _proxyDecorator,
                            itemBuilder: (context, index) {
                              final deck = userDecks[index];
                              return ReorderableDelayedDragStartListener(
                                key: ValueKey(deck.id),
                                index: index,
                                child: _DeckManagementCard(
                                  deck: deck,
                                  onEdit: () => _showEditDeckDialog(
                                      context, deckNotifier, deck),
                                  onDelete: () =>
                                      _confirmDelete(context, deckNotifier, deck),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }

  void _handleReorder(List<DeckModel> userDecks, int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex--;
    if (oldIndex == newIndex) return;

    final reordered = List<DeckModel>.from(userDecks);
    final item = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, item);

    final orderedIds = reordered.map((d) => d.id).toList();
    ref.read(deckListProvider.notifier).reorderDecks(orderedIds);
  }

  Widget _proxyDecorator(Widget child, int index, Animation<double> animation) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Material(
          elevation: 6,
          borderRadius: BorderRadius.circular(12),
          color: Colors.transparent,
          child: child,
        );
      },
      child: child,
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return EmptyStateWidget(
      icon: CupertinoIcons.folder,
      title: tr('还没有单词本'),
      description: tr('点击右上角 + 创建你的第一个单词本'),
      iconColor: AppTheme.blue,
    );
  }

  Future<void> _showDeckFormBottomSheet({
    required BuildContext context,
    required String title,
    String? initialName,
    String? initialDescription,
    required String confirmText,
    required Future<bool> Function(String name, String description) onConfirm,
  }) async {
    final nameController = TextEditingController(text: initialName ?? '');
    final descController = TextEditingController(text: initialDescription ?? '');

    await showAppSheet<void>(
      context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: AppSheetSurface(
            title: title,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  shadow: false,
                  child: Column(
                    children: [
                      TextField(
                        controller: nameController,
                        autofocus: true,
                        maxLength: 20,
                        decoration: InputDecoration(
                          hintText: tr('单词本名称'),
                          counterText: '',
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                      const AppHairline(),
                      TextField(
                        controller: descController,
                        maxLength: 50,
                        decoration: InputDecoration(
                          hintText: tr('描述（可选）'),
                          counterText: '',
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: AppSecondaryButton(
                        label: tr('取消'),
                        onPressed: () => Navigator.pop(sheetContext),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppPrimaryButton(
                        label: confirmText,
                        height: 50,
                        onPressed: () async {
                          final name = nameController.text.trim();
                          if (name.isEmpty) return;
                          if (name.length > 20) {
                            _showTip(sheetContext, tr('名称不能超过20个字符'));
                            return;
                          }
                          final desc = descController.text.trim();
                          if (desc.length > 50) {
                            _showTip(sheetContext, tr('描述不能超过50个字符'));
                            return;
                          }
                          final success = await onConfirm(name, desc);
                          if (success && sheetContext.mounted) {
                            Navigator.pop(sheetContext);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showTip(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showCreateDeckDialog(BuildContext context, DeckListNotifier notifier) {
    _showDeckFormBottomSheet(
      context: context,
      title: tr('新建单词本'),
      confirmText: tr('创建'),
      onConfirm: (name, description) async {
        final success = await notifier.createDeck(
          name,
          description: description,
        );
        if (success && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(tr('单词本创建成功')),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return success;
      },
    );
  }

  void _showEditDeckDialog(BuildContext context, DeckListNotifier notifier, DeckModel deck) {
    _showDeckFormBottomSheet(
      context: context,
      title: tr('编辑单词本'),
      initialName: deck.name,
      initialDescription: deck.description,
      confirmText: tr('保存'),
      onConfirm: (name, description) async {
        return await notifier.updateDeck(
          deck.id,
          name: name,
          description: description,
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, DeckListNotifier notifier, DeckModel deck) {
    if (deck.isDefault || deck.isSystem) {
      showCustomActionSheet(
        context: context,
        title: tr('无法删除'),
        message: deck.isDefault ? tr('默认单词本不能删除。') : tr('系统单词本不能删除。'),
        actions: [],
        cancelButton: CustomActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('知道了')),
        ),
      );
      return;
    }

    final displayName = deck.isDefault
        ? (AppLocalizations.of(context)?.defaultDeck ?? deck.name)
        : deck.name;

    showCustomActionSheet(
      context: context,
      title: tr('删除单词本'),
      message: tr('确定要删除「{name}」吗？此操作不可恢复，单词本中的所有单词也将被删除。', {'name': displayName}),
      actions: [
        CustomActionSheetAction(
          onPressed: () async {
            await notifier.deleteDeck(deck.id);
            if (context.mounted) Navigator.pop(context);
          },
          isDestructive: true,
          child: Text(tr('删除')),
        ),
      ],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('取消')),
      ),
    );
  }
}

/// 单词本管理卡片
class _DeckManagementCard extends StatelessWidget {
  final DeckModel deck;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _DeckManagementCard({
    required this.deck,
    required this.onEdit,
    required this.onDelete,
  });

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

    final card = AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          AppIconBadge(
            icon: isFavorite ? CupertinoIcons.star_fill : CupertinoIcons.folder_fill,
            color: accentColor,
            size: 40,
            iconSize: 19,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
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
          Text(
            tr('{count} 词', {'count': '${deck.wordCount}'}),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );

    if (deck.isSystem) return card;

    return Slidable(
      groupTag: 'deck_management',
      endActionPane: ActionPane(
        motion: const BehindMotion(),
        extentRatio: deck.isDefault ? 0.25 : 0.5,
        children: [
          if (!deck.isDefault)
            SlidableAction(
              onPressed: (_) => onDelete(),
              backgroundColor: AppTheme.red,
              foregroundColor: Colors.white,
              icon: CupertinoIcons.delete,
              label: tr('删除'),
            ),
          SlidableAction(
            onPressed: (_) => onEdit(),
            backgroundColor: AppTheme.blue,
            foregroundColor: Colors.white,
            icon: CupertinoIcons.pencil,
            label: tr('编辑'),
          ),
        ],
      ),
      child: card,
    );
  }
}
