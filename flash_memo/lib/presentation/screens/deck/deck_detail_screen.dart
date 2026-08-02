import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/csv_utils.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/deck_model.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../data/models/word_model.dart';
import '../../../data/repositories/dictionary_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../domain/providers/deck_provider.dart';
import '../../../domain/services/tts_service.dart';
import '../study/quick_review_screen.dart';
import '../study/study_setup_screen.dart';
import 'batch_add_words_screen.dart';
import 'word_edit_screen.dart';
import 'word_note_screen.dart';
import 'package:share_plus/share_plus.dart';

/// 单词本详情页面
/// 展示单词本信息和单词列表
class DeckDetailScreen extends ConsumerStatefulWidget {
  final DeckModel deck;

  const DeckDetailScreen({super.key, required this.deck});

  @override
  ConsumerState<DeckDetailScreen> createState() => _DeckDetailScreenState();
}

class _DeckDetailScreenState extends ConsumerState<DeckDetailScreen> {
  final WordRepository _wordRepository = WordRepository();
  List<WordModel> _words = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  bool _showOnlyStarred = false;

  @override
  void initState() {
    super.initState();
    _loadWords();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadWords() async {
    setState(() => _isLoading = true);
    try {
      List<WordModel> words;
      if (_showOnlyStarred) {
        words = await _wordRepository.getStarredWordsByDeckId(widget.deck.id);
      } else {
        words = await _wordRepository.getWordsByDeckId(widget.deck.id);
      }
      setState(() {
        _words = words;
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      AppLogger.e('加载单词列表失败', error: e, stackTrace: stackTrace);
      setState(() => _isLoading = false);
    }
  }

  Future<void> _performSearch(String keyword) async {
    if (keyword.trim().isEmpty) {
      await _loadWords();
      return;
    }
    setState(() => _isSearching = true);
    try {
      final results = await _wordRepository.searchWordsInDeck(
        widget.deck.id,
        keyword.trim(),
      );
      // 如果开启了只看星标，再过滤一次
      final filtered = _showOnlyStarred
          ? results.where((w) => w.isStarred).toList()
          : results;
      setState(() {
        _words = filtered;
        _isSearching = false;
      });
    } catch (e, stackTrace) {
      AppLogger.e('搜索单词失败', error: e, stackTrace: stackTrace);
      setState(() => _isSearching = false);
    }
  }

  Future<void> _toggleStar(WordModel word) async {
    final newState = !word.isStarred;
    final success = await _wordRepository.toggleStar(word.id, newState);
    if (success && mounted) {
      setState(() {
        final index = _words.indexWhere((w) => w.id == word.id);
        if (index != -1) {
          _words[index] = word.copyWith(isStarred: newState);
        }
        // 如果开启只看星标且取消星标，从列表移除
        if (_showOnlyStarred && !newState) {
          _words.removeWhere((w) => w.id == word.id);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final accentColor = AppTheme.accentColors.values.elementAt(
      widget.deck.color % AppTheme.accentColors.length,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.deck.isDefault
              ? (AppLocalizations.of(context)?.defaultDeck ?? widget.deck.name)
              : widget.deck.name,
        ),
        actions: [
          if (!widget.deck.isDefault && !widget.deck.isSystem) ...[
            IconButton(
              icon: const Icon(CupertinoIcons.add),
              tooltip: '添加单词',
              onPressed: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WordEditScreen(deck: widget.deck),
                  ),
                );
                if (result == true) {
                  await _loadWords();
                  ref.read(deckListProvider.notifier).refreshWordCount(widget.deck.id);
                }
              },
            ),
            IconButton(
              icon: const Icon(CupertinoIcons.add_circled),
              tooltip: '批量添加',
              onPressed: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BatchAddWordsScreen(deck: widget.deck),
                  ),
                );
                if (result == true || result == null) {
                  await _loadWords();
                  ref.read(deckListProvider.notifier).refreshWordCount(widget.deck.id);
                }
              },
            ),
          ],
          PopupMenuButton<String>(
            icon: const Icon(CupertinoIcons.ellipsis_vertical),
            onSelected: (value) {
              if (value == 'import') _importFromCsv();
              if (value == 'export') _exportToCsv();
            },
            itemBuilder: (_) => [
              if (!widget.deck.isDefault && !widget.deck.isSystem)
                const PopupMenuItem(value: 'import', child: Text('从 CSV 导入')),
              const PopupMenuItem(value: 'export', child: Text('导出为 CSV')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // 单词本信息卡片
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    CupertinoIcons.folder_fill,
                    color: accentColor,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.deck.isDefault
                            ? (AppLocalizations.of(context)?.defaultDeck ?? widget.deck.name)
                            : widget.deck.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.01,
                        ),
                      ),
                      if (widget.deck.description != null &&
                          widget.deck.description!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            widget.deck.description!,
                            style: TextStyle(
                              fontSize: 14,
                              color: isLight
                                  ? AppTheme.lightTextSecondary
                                  : AppTheme.darkTextSecondary,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        '${_words.length} 个单词',
                        style: TextStyle(
                          fontSize: 15,
                          color: accentColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 学习按钮行
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _words.isEmpty
                        ? null
                        : () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => StudySetupScreen(deck: widget.deck),
                              ),
                            );
                          },
                    icon: const Icon(CupertinoIcons.play_fill),
                    label: const Text('开始学习'),
                    style: FilledButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _words.isEmpty
                        ? null
                        : () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => QuickReviewScreen(deck: widget.deck),
                              ),
                            );
                          },
                    icon: const Icon(CupertinoIcons.shuffle),
                    label: const Text('随机复习'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: accentColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: accentColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 搜索框
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: '搜索单词...',
                prefixIcon: const Icon(CupertinoIcons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(CupertinoIcons.clear_circled_solid),
                        onPressed: () {
                          _searchController.clear();
                          _performSearch('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onChanged: _performSearch,
            ),
          ),

          const SizedBox(height: 12),

          // 筛选栏
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_words.length} 个单词',
                    style: TextStyle(
                      fontSize: 13,
                      color: isLight
                          ? AppTheme.lightTextSecondary
                          : AppTheme.darkTextSecondary,
                    ),
                  ),
                ),
                FilterChip(
                  label: const Text('只看星标'),
                  selected: _showOnlyStarred,
                  onSelected: (selected) {
                    setState(() => _showOnlyStarred = selected);
                    _performSearch(_searchController.text);
                  },
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // 单词列表
          Expanded(
            child: _isLoading || _isSearching
                ? const Center(child: CircularProgressIndicator())
                : _words.isEmpty
                    ? _buildEmptyState(isLight, _searchController.text.isNotEmpty || _showOnlyStarred)
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _words.length,
                        itemBuilder: (context, index) {
                          final word = _words[index];
                          return _WordListTile(
                            word: word,
                            isLight: isLight,
                            onToggleStar: () => _toggleStar(word),
                            onEdit: () async {
                              final result = await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => WordEditScreen(
                                    deck: widget.deck,
                                    word: word,
                                  ),
                                ),
                              );
                              if (result == true) {
                                await _loadWords();
                                ref.read(deckListProvider.notifier).refreshWordCount(widget.deck.id);
                              }
                            },
                            onDelete: () => _deleteWord(word.id),
                            onPreview: () => _showPreviewSheet(word, isLight),
                            onShare: () => _shareWord(word),
                            onNote: () async {
                              final result = await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => WordNoteScreen(word: word),
                                ),
                              );
                              if (result == true) {
                                await _loadWords();
                              }
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isLight, bool isSearching) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isSearching ? CupertinoIcons.search : CupertinoIcons.doc_text,
            size: 48,
            color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
          ),
          const SizedBox(height: 12),
          Text(
            isSearching ? '未找到匹配单词' : '还没有单词',
            style: TextStyle(
              fontSize: 16,
              color: isLight
                  ? AppTheme.lightTextSecondary
                  : AppTheme.darkTextSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isSearching ? '尝试其他关键词' : '点击右上角添加单词',
            style: TextStyle(
              fontSize: 13,
              color: isLight
                  ? AppTheme.lightTextSecondary
                  : AppTheme.darkTextSecondary,
            ),
          ),
        ],
      ),
    );
  }

  /// 导出当前单词本为 CSV 文件
  Future<void> _exportToCsv() async {
    try {
      final words = await _wordRepository.getWordsByDeckId(widget.deck.id);
      if (words.isEmpty) {
        if (mounted) _showTip('单词本为空，无需导出');
        return;
      }

      final data = words.map((w) => <String, String?>{
        'term': w.term,
        'phonetic': w.phonetic,
        'definition': w.definition,
        'example': w.exampleSentence,
      }).toList();

      final csvContent = CsvUtils.encodeWordExport(data);

      final dir = await getApplicationDocumentsDirectory();
      final fileName = 'flashmemo_${widget.deck.name}_${DateTime.now().millisecondsSinceEpoch}.csv';
      final filePath = p.join(dir.path, fileName);
      final file = File(filePath);
      await file.writeAsString(csvContent);

      if (mounted) {
        _showTip('已导出到：$filePath');
      }
      AppLogger.i('CSV 导出成功: $filePath, ${words.length} 个单词');
    } catch (e, stackTrace) {
      AppLogger.e('CSV 导出失败', error: e, stackTrace: stackTrace);
      if (mounted) _showTip('导出失败');
    }
  }

  /// 从 CSV 文件导入到当前单词本
  Future<void> _importFromCsv() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final filePath = p.join(dir.path, 'flashmemo_import.csv');
      final file = File(filePath);

      if (!await file.exists()) {
        if (mounted) {
          _showTip('未找到导入文件：$filePath\n请将 CSV 文件重命名为 flashmemo_import.csv 后放到该目录');
        }
        return;
      }

      final csvContent = await file.readAsString();
      final parsed = CsvUtils.parseWordImport(csvContent);

      if (parsed.isEmpty) {
        if (mounted) _showTip('CSV 文件内容为空或格式不正确');
        return;
      }

      // 获取当前单词本已有单词，用于去重
      final existing = await _wordRepository.getWordsByDeckId(widget.deck.id);
      final existingTerms = existing.map((w) => w.term.toLowerCase()).toSet();

      int addedCount = 0;
      int skipCount = 0;
      final dictRepo = DictionaryRepository();
      final reviewRepo = ReviewRepository();

      for (final item in parsed) {
        final term = item['term']!;
        if (existingTerms.contains(term.toLowerCase())) {
          skipCount++;
          continue;
        }

        String phonetic = item['phonetic'] ?? '';
        String definition = item['definition'] ?? '';
        String example = item['example'] ?? '';

        // 自动补全缺失字段
        if (phonetic.isEmpty || definition.isEmpty) {
          final info = await dictRepo.getQuickInfo(term);
          if (phonetic.isEmpty && info['phonetic'] != null) {
            phonetic = info['phonetic']!;
          }
          if (definition.isEmpty && info['definition'] != null) {
            definition = info['definition']!;
          }
          if (example.isEmpty && info['example'] != null) {
            example = info['example']!;
          }
        }

        final wordId = await _wordRepository.createWord(
          deckId: widget.deck.id,
          term: term,
          phonetic: phonetic.isEmpty ? null : phonetic,
          definition: definition.isEmpty ? term : definition,
          exampleSentence: example.isEmpty ? null : example,
          source: 0,
        );

        if (wordId > 0) {
          await reviewRepo.createReview(wordId);
          addedCount++;
          existingTerms.add(term.toLowerCase());
        }
      }

      await _loadWords();
      ref.read(deckListProvider.notifier).refreshWordCount(widget.deck.id);

      if (mounted) {
        _showTip('导入完成：新增 $addedCount 个，跳过 $skipCount 个重复');
      }
      AppLogger.i('CSV 导入完成: added=$addedCount, skipped=$skipCount');
    } catch (e, stackTrace) {
      AppLogger.e('CSV 导入失败', error: e, stackTrace: stackTrace);
      if (mounted) _showTip('导入失败：${e.toString()}');
    }
  }

  void _showTip(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _deleteWord(int wordId) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('删除单词'),
        content: const Text('确定要删除这个单词吗？'),
        actions: [
          CupertinoDialogAction(
            child: const Text('取消'),
            onPressed: () => Navigator.pop(context, false),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('删除'),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _wordRepository.deleteWord(wordId);
      await _loadWords();
      ref.read(deckListProvider.notifier).refreshWordCount(widget.deck.id);
    }
  }

  /// 预览单词：底部弹出面板
  void _showPreviewSheet(WordModel word, bool isLight) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.55,
          minChildSize: 0.3,
          maxChildSize: 0.85,
          expand: false,
          builder: (_, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  // 顶部指示条
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isLight
                          ? AppTheme.lightTextSecondary.withOpacity(0.3)
                          : AppTheme.darkTextSecondary.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(20),
                      children: [
                        // 单词标题行
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                word.term,
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.02,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(CupertinoIcons.speaker_2_fill),
                              onPressed: () => TtsService.instance.speak(word.term),
                              tooltip: '发音',
                            ),
                          ],
                        ),
                        // 音标
                        if (word.phonetic != null && word.phonetic!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              word.phonetic!,
                              style: TextStyle(
                                fontSize: 16,
                                color: isLight
                                    ? AppTheme.lightTextSecondary
                                    : AppTheme.darkTextSecondary,
                              ),
                            ),
                          ),
                        const SizedBox(height: 20),
                        // CEFR 标签 + 标签和难度
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Row(
                            children: [
                              _buildCefrTag(word.wordDifficulty),
                              if (word.tag != null && word.tag!.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF007AFF).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    word.tag!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF007AFF),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                              if (word.difficulty > 0) ...[
                                const SizedBox(width: 8),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(
                                    word.difficulty,
                                    (_) => const Icon(
                                      CupertinoIcons.star_fill,
                                      size: 14,
                                      color: Color(0xFFFF9500),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        // 三套分级释义
                        if (word.definitionEasy != null && word.definitionEasy!.isNotEmpty)
                          _buildPreviewSection('释义（简单）', word.definitionEasy!, isLight, accentColor: const Color(0xFF34C759)),
                        _buildPreviewSection('释义', word.definition, isLight),
                        if (word.definitionHard != null && word.definitionHard!.isNotEmpty)
                          _buildPreviewSection('释义（困难）', word.definitionHard!, isLight, accentColor: const Color(0xFFFF3B30)),
                        // 三套分级例句
                        if (word.exampleEasy != null && word.exampleEasy!.isNotEmpty)
                          _buildPreviewSection('例句（简单）', word.exampleEasy!, isLight, accentColor: const Color(0xFF34C759)),
                        if (word.exampleSentence != null && word.exampleSentence!.isNotEmpty)
                          _buildPreviewSection('例句', word.exampleSentence!, isLight),
                        if (word.exampleHard != null && word.exampleHard!.isNotEmpty)
                          _buildPreviewSection('例句（困难）', word.exampleHard!, isLight, accentColor: const Color(0xFFFF3B30)),
                        // 笔记
                        if (word.note != null && word.note!.isNotEmpty)
                          _buildPreviewSection('笔记', word.note!, isLight,
                              accentColor: const Color(0xFFFF9500)),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPreviewSection(String title, String content, bool isLight, {Color? accentColor}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: accentColor ?? (isLight ? AppTheme.lightTextSecondary : AppTheme.darkTextSecondary),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            content,
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              color: isLight ? AppTheme.lightTextPrimary : AppTheme.darkTextPrimary,
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  /// 分享单词
  void _shareWord(WordModel word) {
    final buffer = StringBuffer();
    buffer.writeln('📖 ${word.term}');
    if (word.phonetic != null && word.phonetic!.isNotEmpty) {
      buffer.writeln('🔊 ${word.phonetic}');
    }
    buffer.writeln('📝 ${word.definition}');
    if (word.exampleSentence != null && word.exampleSentence!.isNotEmpty) {
      buffer.writeln('💬 ${word.exampleSentence}');
    }
    if (word.note != null && word.note!.isNotEmpty) {
      buffer.writeln('✏️ 笔记：${word.note}');
    }
    buffer.writeln('\n— 来自 FlashMemo');

    Share.share(buffer.toString(), subject: 'FlashMemo: ${word.term}');
  }
}

/// CEFR 等级标签（顶级函数，供 DeckDetailScreen 和 _WordListTile 共用）
Widget _buildCefrTag(int level) {
  final (label, color) = switch (level) {
    1 => ('A1', const Color(0xFF34C759)),
    2 => ('A2', const Color(0xFF34C759)),
    3 => ('B1', const Color(0xFFFF9500)),
    4 => ('B2', const Color(0xFFFF9500)),
    5 => ('C1', const Color(0xFFFF3B30)),
    6 => ('C2', const Color(0xFFFF3B30)),
    _ => ('A1', const Color(0xFF34C759)),
  };
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: color,
      ),
    ),
  );
}

/// 单词列表项组件
class _WordListTile extends StatelessWidget {
  final WordModel word;
  final bool isLight;
  final VoidCallback onToggleStar;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onPreview;
  final VoidCallback onShare;
  final VoidCallback onNote;

  const _WordListTile({
    required this.word,
    required this.isLight,
    required this.onToggleStar,
    required this.onEdit,
    required this.onDelete,
    required this.onPreview,
    required this.onShare,
    required this.onNote,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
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
        onTap: onPreview,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 12, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 星标按钮
              IconButton(
                icon: Icon(
                  word.isStarred ? CupertinoIcons.star_fill : CupertinoIcons.star,
                  color: word.isStarred
                      ? const Color(0xFFFF9500)
                      : (isLight
                          ? AppTheme.lightTextTertiary
                          : AppTheme.darkTextTertiary),
                  size: 20,
                ),
                onPressed: onToggleStar,
                tooltip: word.isStarred ? '取消星标' : '标星',
                visualDensity: VisualDensity.compact,
              ),
              const SizedBox(width: 4),
              // 单词信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      word.term,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.01,
                      ),
                    ),
                    if (word.phonetic != null && word.phonetic!.isNotEmpty)
                      Text(
                        word.phonetic!,
                        style: TextStyle(
                          fontSize: 12,
                          color: isLight
                              ? AppTheme.lightTextSecondary
                              : AppTheme.darkTextSecondary,
                          height: 1.4,
                        ),
                      ),
                    Text(
                      word.definition,
                      style: TextStyle(
                        fontSize: 13,
                        color: isLight
                            ? AppTheme.lightTextSecondary
                            : AppTheme.darkTextSecondary,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    // CEFR 标签 + 标签和难度
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          _buildCefrTag(word.wordDifficulty),
                          if (word.tag != null && word.tag!.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF007AFF).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                word.tag!,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF007AFF),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                          if (word.difficulty > 0) ...[
                            const SizedBox(width: 6),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(
                                word.difficulty,
                                (_) => const Icon(
                                  CupertinoIcons.star_fill,
                                  size: 12,
                                  color: Color(0xFFFF9500),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              // 更多菜单
              PopupMenuButton<String>(
                icon: Icon(
                  CupertinoIcons.ellipsis_vertical,
                  size: 18,
                  color: isLight
                      ? AppTheme.lightTextTertiary
                      : AppTheme.darkTextTertiary,
                ),
                onSelected: (value) {
                  if (value == 'preview') onPreview();
                  if (value == 'share') onShare();
                  if (value == 'note') onNote();
                  if (value == 'edit') onEdit();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'preview',
                    child: Row(
                      children: [
                        Icon(CupertinoIcons.eye, size: 18),
                        SizedBox(width: 12),
                        Text('预览'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'share',
                    child: Row(
                      children: [
                        Icon(CupertinoIcons.share, size: 18),
                        SizedBox(width: 12),
                        Text('分享'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'note',
                    child: Row(
                      children: [
                        Icon(CupertinoIcons.doc_text, size: 18),
                        SizedBox(width: 12),
                        Text('笔记'),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(CupertinoIcons.pencil, size: 18),
                        SizedBox(width: 12),
                        Text('编辑'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(CupertinoIcons.delete, size: 18, color: Colors.red),
                        SizedBox(width: 12),
                        Text('删除', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
