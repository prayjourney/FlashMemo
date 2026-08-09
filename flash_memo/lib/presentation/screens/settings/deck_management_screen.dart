import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../data/models/deck_model.dart';
import '../../../domain/providers/deck_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../widgets/custom_action_sheet.dart';
import '../../widgets/empty_state_widget.dart';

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
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final isMinimal = ref.watch(themeProvider).themeMode == AppThemeMode.minimal;

    // 分离系统单词本和自建单词本
    final systemDecks = deckState.decks.where((d) => d.isSystem || d.isDefault).toList();
    final userDecks = deckState.decks.where((d) => !d.isSystem && !d.isDefault).toList();

    return Scaffold(
      body: Stack(
        children: [
          deckState.isLoading
              ? const Center(child: CircularProgressIndicator())
              : SafeArea(
                  child: deckState.decks.isEmpty
                      ? _buildEmptyState(context)
                      : SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 72, 16, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 页面标题
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  '我的单词本',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    color: isMinimal
                                        ? theme.colorScheme.primary.withOpacity(0.7)
                                        : theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                              // 系统单词本（固定顺序，不可拖拽）
                              ...systemDecks.map((deck) => _DeckManagementCard(
                                    deck: deck,
                                    isLight: isLight,
                                    onEdit: () => _showEditDeckDialog(context, deckNotifier, deck),
                                    onDelete: () => _confirmDelete(context, deckNotifier, deck),
                                  )),
                              // 自建单词本区域
                              if (userDecks.isNotEmpty) ...[
                                const SizedBox(height: 20),
                                _buildUserDecksSectionHeader(context, isLight, isMinimal),
                                const SizedBox(height: 8),
                                SlidableAutoCloseBehavior(
                                  child: ReorderableListView.builder(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    buildDefaultDragHandles: false,
                                    itemCount: userDecks.length,
                                    onReorder: (oldIndex, newIndex) => _handleReorder(userDecks, oldIndex, newIndex),
                                    proxyDecorator: _proxyDecorator,
                                    itemBuilder: (context, index) {
                                      final deck = userDecks[index];
                                      return ReorderableDelayedDragStartListener(
                                        key: ValueKey(deck.id),
                                        index: index,
                                        child: _DeckManagementCard(
                                          deck: deck,
                                          isLight: isLight,
                                          onEdit: () => _showEditDeckDialog(context, deckNotifier, deck),
                                          onDelete: () => _confirmDelete(context, deckNotifier, deck),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                              const SizedBox(height: 32),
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
                        '单词本',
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
                      Align(
                        alignment: Alignment.centerRight,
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
                              CupertinoIcons.add,
                              size: 18,
                              color: isLight
                                  ? theme.colorScheme.primary
                                  : Colors.white,
                            ),
                            onPressed: () => _showCreateDeckDialog(context, deckNotifier),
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

  Widget _buildUserDecksSectionHeader(BuildContext context, bool isLight, bool isMinimal) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '自建单词本',
          style: theme.textTheme.titleLarge?.copyWith(
            color: isMinimal
                ? theme.colorScheme.primary.withOpacity(0.7)
                : theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '上下拖动可以排序',
          style: theme.textTheme.bodySmall?.copyWith(
            color: isLight ? AppTheme.lightTextSecondary : AppTheme.darkTextSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return const EmptyStateWidget(
      icon: CupertinoIcons.folder_fill,
      title: '还没有单词本',
      description: '点击右上角 + 创建你的第一个单词本',
      iconColor: Color(0xFF007AFF),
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

    await showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).brightness == Brightness.light
          ? const Color(0xFFF2F2F7)
          : const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      constraints: const BoxConstraints(maxWidth: double.infinity),
      isScrollControlled: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final isLight = theme.brightness == Brightness.light;

        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 5,
                    decoration: BoxDecoration(
                      color: isLight
                          ? const Color(0xFF000000).withOpacity(0.20)
                          : const Color(0xFFFFFFFF).withOpacity(0.20),
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w400,
                      color: isLight ? Colors.black54 : Colors.white60,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    decoration: BoxDecoration(
                      color: isLight ? Colors.white : const Color(0xFF2C2C2E),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        CupertinoTextField(
                          controller: nameController,
                          placeholder: '单词本名称',
                          autofocus: true,
                          maxLength: 20,
                          decoration: const BoxDecoration(),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          style: theme.textTheme.bodyMedium,
                          placeholderStyle: theme.textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF8E8E93),
                          ),
                        ),
                        Divider(
                          height: 1,
                          indent: 16,
                          color: isLight
                              ? const Color(0xFFE5E5EA)
                              : Colors.white.withOpacity(0.1),
                        ),
                        CupertinoTextField(
                          controller: descController,
                          placeholder: '描述（可选）',
                          maxLength: 50,
                          decoration: const BoxDecoration(),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          style: theme.textTheme.bodyMedium,
                          placeholderStyle: theme.textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF8E8E93),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: isLight ? Colors.white : const Color(0xFF2C2C2E),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              '取消',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: const Color(0xFF8E8E93),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextButton(
                            onPressed: () async {
                              final name = nameController.text.trim();
                              if (name.isEmpty) return;
                              if (name.length > 20) {
                                _showTip(sheetContext, '名称不能超过20个字符');
                                return;
                              }
                              final desc = descController.text.trim();
                              if (desc.length > 50) {
                                _showTip(sheetContext, '描述不能超过50个字符');
                                return;
                              }
                              final success = await onConfirm(name, desc);
                              if (success && sheetContext.mounted) {
                                Navigator.pop(sheetContext);
                              }
                            },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              confirmText,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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
      title: '新建单词本',
      confirmText: '创建',
      onConfirm: (name, description) async {
        final success = await notifier.createDeck(
          name,
          description: description,
        );
        if (success && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('单词本创建成功'),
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
      title: '编辑单词本',
      initialName: deck.name,
      initialDescription: deck.description,
      confirmText: '保存',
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
        title: '无法删除',
        message: deck.isDefault ? '默认单词本不能删除。' : '系统单词本不能删除。',
        actions: [],
        cancelButton: CustomActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('知道了'),
        ),
      );
      return;
    }

    final displayName = deck.isDefault
        ? (AppLocalizations.of(context)?.defaultDeck ?? deck.name)
        : deck.name;

    showCustomActionSheet(
      context: context,
      title: '删除单词本',
      message: '确定要删除「$displayName」吗？此操作不可恢复，单词本中的所有单词也将被删除。',
      actions: [
        CustomActionSheetAction(
          onPressed: () async {
            await notifier.deleteDeck(deck.id);
            if (context.mounted) Navigator.pop(context);
          },
          isDestructive: true,
          child: const Text('删除'),
        ),
      ],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
    );
  }
}

/// 单词本管理卡片
class _DeckManagementCard extends StatelessWidget {
  final DeckModel deck;
  final bool isLight;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _DeckManagementCard({
    super.key,
    required this.deck,
    required this.isLight,
    required this.onEdit,
    required this.onDelete,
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
                          padding: const EdgeInsets.only(top: 4),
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
                const SizedBox(width: 8),
                Text(
                  '${deck.wordCount} 词',
                  style: theme.textTheme.bodySmall,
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
