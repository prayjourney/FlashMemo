import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/deck_model.dart';
import '../../../data/models/word_model.dart';
import '../../../data/repositories/dictionary_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../data/repositories/review_repository.dart';

/// 单词编辑页面
/// 支持添加新单词和编辑已有单词
/// 输入单词后自动从词典补全音标和释义
class WordEditScreen extends StatefulWidget {
  final DeckModel deck;
  final WordModel? word; // 为 null 时表示添加模式

  const WordEditScreen({
    super.key,
    required this.deck,
    this.word,
  });

  @override
  State<WordEditScreen> createState() => _WordEditScreenState();
}

class _WordEditScreenState extends State<WordEditScreen> {
  final WordRepository _wordRepository = WordRepository();
  final DictionaryRepository _dictionaryRepository = DictionaryRepository();
  final ReviewRepository _reviewRepository = ReviewRepository();

  final _termController = TextEditingController();
  final _phoneticController = TextEditingController();
  final _definitionController = TextEditingController();
  final _exampleController = TextEditingController();

  bool _isSaving = false;
  bool _isLookupLoading = false;

  bool get _isEditMode => widget.word != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      _termController.text = widget.word!.term;
      _phoneticController.text = widget.word!.phonetic ?? '';
      _definitionController.text = widget.word!.definition;
      _exampleController.text = widget.word!.exampleSentence ?? '';
    }
  }

  @override
  void dispose() {
    _termController.dispose();
    _phoneticController.dispose();
    _definitionController.dispose();
    _exampleController.dispose();
    super.dispose();
  }

  /// 从词典自动补全
  Future<void> _autoFillFromDictionary() async {
    final term = _termController.text.trim();
    if (term.isEmpty) return;

    setState(() => _isLookupLoading = true);
    try {
      final info = await _dictionaryRepository.getQuickInfo(term);
      if (mounted) {
        if (info['phonetic'] != null && _phoneticController.text.isEmpty) {
          _phoneticController.text = info['phonetic']!;
        }
        if (info['definition'] != null && _definitionController.text.isEmpty) {
          _definitionController.text = info['definition']!;
        }
        if (info['example'] != null && _exampleController.text.isEmpty) {
          _exampleController.text = info['example']!;
        }
      }
    } catch (e, stackTrace) {
      AppLogger.e('词典补全失败: term=$term', error: e, stackTrace: stackTrace);
    } finally {
      if (mounted) setState(() => _isLookupLoading = false);
    }
  }

  Future<void> _save() async {
    final term = _termController.text.trim();
    final definition = _definitionController.text.trim();

    if (term.isEmpty || definition.isEmpty) {
      _showTip('单词和释义不能为空');
      return;
    }

    setState(() => _isSaving = true);

    try {
      if (_isEditMode) {
        // 编辑模式
        final success = await _wordRepository.updateWord(
          widget.word!.id,
          term: term,
          phonetic: _phoneticController.text.trim(),
          definition: definition,
          exampleSentence: _exampleController.text.trim(),
        );
        if (success && mounted) {
          Navigator.pop(context, true);
        }
      } else {
        // 添加模式：检查重复
        final existing = await _wordRepository.getWordsByDeckId(widget.deck.id);
        final isDuplicate = existing.any(
          (w) => w.term.toLowerCase() == term.toLowerCase(),
        );
        if (isDuplicate && mounted) {
          _showTip('该单词本中已存在「$term」');
          setState(() => _isSaving = false);
          return;
        }

        final wordId = await _wordRepository.createWord(
          deckId: widget.deck.id,
          term: term,
          phonetic: _phoneticController.text.trim(),
          definition: definition,
          exampleSentence: _exampleController.text.trim(),
          source: 0, // 手动输入
        );

        if (wordId > 0) {
          // 创建复习记录
          await _reviewRepository.createReview(wordId);
        }

        if (mounted) {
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
            enabled: !_isEditMode, // 编辑模式下不允许修改单词
            onEditingComplete: _autoFillFromDictionary,
            style: TextStyle(
              color: isLight ? Colors.black : Colors.white,
            ),
          ),
          if (!_isEditMode)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  if (_isLookupLoading)
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    Icon(
                      CupertinoIcons.sparkles,
                      size: 12,
                      color: theme.colorScheme.primary,
                    ),
                  const SizedBox(width: 6),
                  Text(
                    '输入完成后按回车可自动补全音标释义',
                    style: TextStyle(
                      fontSize: 12,
                      color: isLight
                          ? AppTheme.lightTextSecondary
                          : AppTheme.darkTextSecondary,
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 20),

          // 音标
          _buildLabel('音标'),
          CupertinoTextField(
            controller: _phoneticController,
            placeholder: '例如：/ˈæp.əl/',
            style: TextStyle(
              color: isLight ? Colors.black : Colors.white,
            ),
          ),

          const SizedBox(height: 20),

          // 释义
          _buildLabel('释义'),
          CupertinoTextField(
            controller: _definitionController,
            placeholder: '输入中文或英文释义',
            maxLines: 3,
            style: TextStyle(
              color: isLight ? Colors.black : Colors.white,
            ),
          ),

          const SizedBox(height: 20),

          // 例句
          _buildLabel('例句'),
          CupertinoTextField(
            controller: _exampleController,
            placeholder: '可选，输入例句帮助记忆',
            maxLines: 3,
            style: TextStyle(
              color: isLight ? Colors.black : Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
