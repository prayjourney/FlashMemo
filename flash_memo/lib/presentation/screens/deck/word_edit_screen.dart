import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/phonetic_display_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/deck_model.dart';
import '../../../data/models/dict_entry_model.dart';
import '../../../data/models/word_model.dart';
import '../../../data/repositories/dictionary_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../data/repositories/deck_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../domain/providers/deck_provider.dart';

/// 单词编辑页面
/// 支持添加新单词和编辑已有单词
/// 音标、释义和例句自动从内置词典补全，不可手动编辑
/// 用户仅需输入单词，以及可选的笔记
class WordEditScreen extends ConsumerStatefulWidget {
  final DeckModel deck;
  final WordModel? word; // 为 null 时表示添加模式

  const WordEditScreen({
    super.key,
    required this.deck,
    this.word,
  });

  @override
  ConsumerState<WordEditScreen> createState() => _WordEditScreenState();
}

class _WordEditScreenState extends ConsumerState<WordEditScreen> {
  final WordRepository _wordRepository = WordRepository();
  final DictionaryRepository _dictionaryRepository = DictionaryRepository();
  final ReviewRepository _reviewRepository = ReviewRepository();
  final SettingsRepository _settingsRepository = SettingsRepository();
  final DeckRepository _deckRepository = DeckRepository();

  final _termController = TextEditingController();
  final _noteController = TextEditingController();
  final _tagController = TextEditingController();

  DictEntryModel? _dictEntry;
  bool _isSaving = false;
  bool _isLookupLoading = false;
  bool _lookupFailed = false;
  Timer? _debounceTimer;
  int _difficulty = 0; // 0=未设置, 1=简单, 2=中等, 3=困难

  bool get _isEditMode => widget.word != null;
  String _ttsVoice = 'us';

  @override
  void initState() {
    super.initState();
    _loadTtsVoice();
    if (_isEditMode) {
      _termController.text = widget.word!.term;
      _noteController.text = widget.word!.note ?? '';
      _tagController.text = widget.word!.tag ?? '';
      _difficulty = widget.word!.difficulty;
    }
  }

  Future<void> _loadTtsVoice() async {
    final voice = await _settingsRepository.getSettingWithDefault('tts_voice');
    if (mounted) {
      setState(() => _ttsVoice = voice.isNotEmpty ? voice : 'us');
    }
  }

  @override
  void dispose() {
    _termController.dispose();
    _noteController.dispose();
    _tagController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  /// 输入变化时触发词典查询（带 debounce）
  void _onTermChanged(String value) {
    _debounceTimer?.cancel();
    if (value.trim().isEmpty) {
      setState(() {
        _dictEntry = null;
        _lookupFailed = false;
      });
      return;
    }
    _debounceTimer = Timer(const Duration(milliseconds: 600), _lookupDictionary);
  }

  /// 从词典查询单词信息
  Future<void> _lookupDictionary() async {
    final term = _termController.text.trim();
    if (term.isEmpty) return;

    setState(() {
      _isLookupLoading = true;
      _lookupFailed = false;
    });

    try {
      final entry = await _dictionaryRepository.lookup(term);
      if (mounted) {
        setState(() {
          _dictEntry = entry;
          _lookupFailed = entry == null;
          // 若词典有例句且用户未输入笔记，不自动填充笔记
          if (entry?.example != null && entry!.example!.isNotEmpty) {
            // 例句由词典自动提供，不预填充到笔记
          }
        });
      }
    } catch (e, stackTrace) {
      AppLogger.e('词典查询失败: term=$term', error: e, stackTrace: stackTrace);
      if (mounted) {
        setState(() => _lookupFailed = true);
      }
    } finally {
      if (mounted) setState(() => _isLookupLoading = false);
    }
  }

  Future<void> _save() async {
    final term = _termController.text.trim();
    final note = _noteController.text.trim();
    final tag = _tagController.text.trim();

    if (term.isEmpty) {
      _showTip('单词不能为空');
      return;
    }

    if (!_isEditMode && _dictEntry == null) {
      _showTip('词典中未找到该单词，无法添加');
      return;
    }

    setState(() => _isSaving = true);

    try {
      if (_isEditMode) {
        // 编辑模式：更新用户数据到 user_word_meta
        final term = widget.word!.term;
        bool success = true;

        // 更新笔记
        if (note != (widget.word!.note ?? '')) {
          success = await _wordRepository.updateNote(term, note.isEmpty ? null : note);
        }

        // 更新标签和难度
        if (success) {
          success = await _wordRepository.updateUserWordMeta(
            term,
            tag: tag.isEmpty ? null : tag,
            difficulty: _difficulty == 0 ? null : _difficulty,
          );
        }

        if (success && mounted) {
          Navigator.pop(context, true);
        }
      } else {
        // 添加模式
        final deckNotifier = ref.read(deckListProvider.notifier);
        final existing = await _wordRepository.getWordsByDeckId(widget.deck.id);
        final isDuplicate = existing.any(
          (w) => w.term.toLowerCase() == term.toLowerCase(),
        );
        if (isDuplicate && mounted) {
          _showTip('该单词本中已存在「$term」');
          setState(() => _isSaving = false);
          return;
        }

        final entry = _dictEntry!;
        final phonetic = entry.phoneticUs != null && entry.phoneticUs!.isNotEmpty
            ? '${entry.phonetic ?? ''} / ${entry.phoneticUs}'
            : (entry.phonetic ?? '');
        final definition = entry.definition ?? entry.translation ?? '';

        final wordId = await _wordRepository.createWord(
          deckId: widget.deck.id,
          term: term,
          phonetic: phonetic.isNotEmpty ? phonetic : null,
          definition: definition,
          source: 0, // 手动输入
        );

        if (wordId > 0) {
          await _reviewRepository.createReview(wordId);
          // 更新用户数据到 user_word_meta
          if (note.isNotEmpty || tag.isNotEmpty || _difficulty > 0) {
            await _wordRepository.updateUserWordMeta(
              term,
              note: note.isEmpty ? null : note,
              tag: tag.isEmpty ? null : tag,
              difficulty: _difficulty == 0 ? null : _difficulty,
            );
          }
          await _deckRepository.updateWordCount(widget.deck.id);
        }

        if (mounted) {
          deckNotifier.loadDecks();
          Navigator.pop(context, true);
        }
      }
    } catch (e, stackTrace) {
      AppLogger.e('保存单词失败', error: e, stackTrace: stackTrace);
      if (mounted) _showTip('保存失败，请重试');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? '编辑单词' : '添加单词'),
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_isSaving)
            const Center(
              child: Padding(
                padding: EdgeInsets.only(right: 16),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            TextButton(
              onPressed: _save,
              child: const Text('保存'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 单词输入
          _buildLabel('单词 / 词组'),
          CupertinoTextField(
            controller: _termController,
            placeholder: '例如：apple',
            autofocus: !_isEditMode,
            enabled: !_isEditMode,
            onChanged: _onTermChanged,
            onEditingComplete: _lookupDictionary,
            style: TextStyle(
              color: isLight ? Colors.black : Colors.white,
              fontFamily: AppTheme.getFontFamily(),
            ),
          ),
          if (!_isEditMode)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  if (_isLookupLoading)
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.colorScheme.primary,
                      ),
                    )
                  else if (_dictEntry != null)
                    const Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      size: 14,
                      color: Color(0xFF34C759),
                    )
                  else if (_lookupFailed)
                    const Icon(
                      CupertinoIcons.xmark_circle_fill,
                      size: 14,
                      color: Color(0xFFFF3B30),
                    )
                  else
                    Icon(
                      CupertinoIcons.search,
                      size: 14,
                      color: theme.colorScheme.primary.withOpacity(0.6),
                    ),
                  const SizedBox(width: 6),
                  Text(
                    _isLookupLoading
                        ? '正在查询词典…'
                        : _dictEntry != null
                            ? '已从词典自动获取音标和释义'
                            : _lookupFailed
                                ? '词典中未找到该单词'
                                : '输入单词后自动查询词典',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: _isLookupLoading
                          ? theme.colorScheme.primary
                          : _dictEntry != null
                              ? const Color(0xFF34C759)
                              : _lookupFailed
                                  ? const Color(0xFFFF3B30)
                                  : isLight
                                      ? AppTheme.lightTextSecondary
                                      : AppTheme.darkTextSecondary,
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 20),

          // 词典信息预览卡片（音标 + 释义 + 例句）
          _buildDictPreview(theme, isLight),

          const SizedBox(height: 20),

          // 笔记（可选）
          _buildLabel('笔记（可选）'),
          CupertinoTextField(
            controller: _noteController,
            placeholder: '记录记忆技巧、同义词辨析、个人理解...',
            maxLines: 4,
            style: TextStyle(
              color: isLight ? Colors.black : Colors.white,
              fontFamily: AppTheme.getFontFamily(),
            ),
          ),

          const SizedBox(height: 20),

          // 标签（可选）
          _buildLabel('标签（可选）'),
          CupertinoTextField(
            controller: _tagController,
            placeholder: '例如：高频、GRE、口语',
            style: TextStyle(
              color: isLight ? Colors.black : Colors.white,
              fontFamily: AppTheme.getFontFamily(),
            ),
          ),

          const SizedBox(height: 20),

          // 难度标记
          _buildLabel('难度'),
          _buildDifficultySelector(isLight),
        ],
      ),
    );
  }

  /// 难度选择器（1-3星）
  Widget _buildDifficultySelector(bool isLight) {
    final theme = Theme.of(context);
    return Row(
      children: [
        for (int i = 0; i <= 3; i++) ...[
          if (i > 0)
            InkWell(
              onTap: () => setState(() => _difficulty = i),
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  i <= _difficulty
                      ? CupertinoIcons.star_fill
                      : CupertinoIcons.star,
                  size: 22,
                  color: i <= _difficulty && _difficulty > 0
                      ? const Color(0xFFFF9500)
                      : (isLight
                          ? AppTheme.lightTextTertiary
                          : AppTheme.darkTextTertiary),
                ),
              ),
            )
          else
            InkWell(
              onTap: () => setState(() => _difficulty = 0),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _difficulty == 0
                      ? (isLight
                          ? AppTheme.lightTextSecondary.withOpacity(0.12)
                          : AppTheme.darkTextSecondary.withOpacity(0.12))
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '未设置',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: _difficulty == 0
                        ? (isLight
                            ? AppTheme.lightTextPrimary
                            : AppTheme.darkTextPrimary)
                        : (isLight
                            ? AppTheme.lightTextTertiary
                            : AppTheme.darkTextTertiary),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  /// 构建词典信息预览卡片
  Widget _buildDictPreview(ThemeData theme, bool isLight) {
    if (_isEditMode) {
      // 编辑模式：显示当前单词的音标、释义和例句（只读）
      return _buildPreviewCard(
        theme: theme,
        isLight: isLight,
        phonetic: widget.word!.phonetic,
        definition: widget.word!.definition,
        exampleSentence: widget.word!.exampleSentence,
        label: '当前单词信息',
      );
    }

    if (_dictEntry == null) {
      // 添加模式且未查询到：显示占位提示
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isLight
                ? AppTheme.lightTextSecondary.withOpacity(0.12)
                : AppTheme.darkTextSecondary.withOpacity(0.12),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '音标、释义与例句',
              style: theme.textTheme.titleLarge?.copyWith(
                color: isLight
                    ? AppTheme.lightTextSecondary
                    : AppTheme.darkTextSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _lookupFailed
                  ? '词典中未找到该单词，无法自动获取信息。请检查拼写，或使用批量添加功能添加多个单词。'
                  : '输入单词后将自动从内置词典获取音标、释义和例句',
              style: theme.textTheme.labelLarge?.copyWith(
                color: _lookupFailed
                    ? const Color(0xFFFF3B30)
                    : isLight
                        ? AppTheme.lightTextSecondary
                        : AppTheme.darkTextSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      );
    }

    // 添加模式且已查询到：显示词典数据
    final entry = _dictEntry!;
    final phonetic = entry.phoneticUs != null && entry.phoneticUs!.isNotEmpty
        ? 'UK: ${entry.phonetic ?? '-'}   US: ${entry.phoneticUs}'
        : (entry.phonetic ?? '-');
    return _buildPreviewCard(
      theme: theme,
      isLight: isLight,
      phonetic: phonetic,
      definition: entry.definition ?? entry.translation ?? '-',
      exampleSentence: entry.example,
      label: '自动获取的信息',
    );
  }

  Widget _buildPreviewCard({
    required ThemeData theme,
    required bool isLight,
    required String? phonetic,
    required String definition,
    String? exampleSentence,
    required String label,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isLight
              ? AppTheme.lightTextSecondary.withOpacity(0.12)
              : AppTheme.darkTextSecondary.withOpacity(0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: isLight
                      ? AppTheme.lightTextSecondary
                      : AppTheme.darkTextSecondary,
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                CupertinoIcons.lock_fill,
                size: 10,
                color: isLight
                    ? AppTheme.lightTextSecondary.withOpacity(0.5)
                    : AppTheme.darkTextSecondary.withOpacity(0.5),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (phonetic != null && phonetic.isNotEmpty) ...[
            Text(
              getListPhoneticText(
                ttsVoice: _ttsVoice,
                phonetic: phonetic,
                phoneticUs: _dictEntry?.phoneticUs,
                useBracket: ref.watch(phoneticDisplayProvider),
              ),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            definition.replaceAll(r'\n', '\n'),
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.5,
              color: isLight
                  ? AppTheme.lightTextPrimary
                  : AppTheme.darkTextPrimary,
            ),
          ),
          if (exampleSentence != null && exampleSentence.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                exampleSentence,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                  height: 1.5,
                  color: isLight
                      ? AppTheme.lightTextSecondary
                      : AppTheme.darkTextSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: theme.textTheme.titleMedium,
      ),
    );
  }
}
