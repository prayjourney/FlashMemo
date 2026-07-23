import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/deck_model.dart';
import '../../../data/models/word_model.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../domain/services/tts_service.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../widgets/flashcard_widget.dart';

/// 随机快速复习页面
/// 从指定单词本中随机抽取单词，快速过一遍，不记录复习数据
class QuickReviewScreen extends StatefulWidget {
  final DeckModel deck;
  final int wordCount;

  const QuickReviewScreen({
    super.key,
    required this.deck,
    this.wordCount = 20,
  });

  @override
  State<QuickReviewScreen> createState() => _QuickReviewScreenState();
}

class _QuickReviewScreenState extends State<QuickReviewScreen> {
  final WordRepository _wordRepository = WordRepository();
  final SettingsRepository _settingsRepository = SettingsRepository();

  List<WordModel> _words = [];
  int _currentIndex = 0;
  bool _isFlipped = false;
  bool _isLoading = true;
  String _ttsVoice = 'both';

  @override
  void initState() {
    super.initState();
    _loadWords();
  }

  /// 加载随机单词
  Future<void> _loadWords() async {
    try {
      _ttsVoice = await _settingsRepository.getSettingWithDefault('tts_voice');
      final words = await _wordRepository.getRandomWordsByDeckId(
        widget.deck.id,
        limit: widget.wordCount,
      );
      if (mounted) {
        setState(() {
          _words = words;
          _isLoading = false;
        });
      }
      AppLogger.i('随机复习加载完成: count=${words.length}');
    } catch (e, stackTrace) {
      AppLogger.e('随机复习加载失败', error: e, stackTrace: stackTrace);
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// 翻转卡片
  void _onFlip() {
    setState(() {
      _isFlipped = !_isFlipped;
    });
  }

  /// 朗读单词
  void _onSpeak() {
    if (_words.isEmpty) return;
    final word = _words[_currentIndex];
    final voice = _ttsVoice == 'both' ? 'uk' : _ttsVoice;
    TtsService.instance.speak(word.term, overrideVoice: voice);
  }

  /// 朗读例句
  void _onSpeakExample() {
    if (_words.isEmpty) return;
    final word = _words[_currentIndex];
    if (word.exampleSentence != null && word.exampleSentence!.isNotEmpty) {
      final voice = _ttsVoice == 'both' ? 'uk' : _ttsVoice;
      TtsService.instance.speak(word.exampleSentence!, overrideVoice: voice);
    }
  }

  /// 下一个单词
  void _onNext() {
    if (_currentIndex < _words.length - 1) {
      setState(() {
        _currentIndex++;
        _isFlipped = false;
      });
    } else {
      _showCompleteDialog();
    }
  }

  /// 显示完成对话框
  void _showCompleteDialog() {
    showCupertinoDialog(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('复习完成'),
        content: Text('本次快速复习了 ${_words.length} 个单词'),
        actions: [
          CupertinoDialogAction(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('随机复习'),
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _words.isEmpty
              ? _buildEmptyState(theme, isLight)
              : Column(
                  children: [
                    // 进度指示器
                    LinearProgressIndicator(
                      value: (_currentIndex + 1) / _words.length,
                      backgroundColor: isLight
                          ? AppTheme.lightBackground
                          : AppTheme.darkBackground,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                      minHeight: 3,
                    ),

                    // 进度文字
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 4),
                      child: Text(
                        '${_currentIndex + 1} / ${_words.length}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isLight
                              ? AppTheme.lightTextSecondary
                              : AppTheme.darkTextSecondary,
                        ),
                      ),
                    ),

                    // 闪卡区域
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        child: FlashcardWidget(
                          word: _words[_currentIndex],
                          isFlipped: _isFlipped,
                          onFlip: _onFlip,
                          onSpeak: _onSpeak,
                          onSpeakExample: _onSpeakExample,
                          ttsVoice: _ttsVoice,
                        ),
                      ),
                    ),

                    // 底部控制区
                    _buildControls(theme, isLight),

                    const SizedBox(height: 24),
                  ],
                ),
    );
  }

  Widget _buildControls(ThemeData theme, bool isLight) {
    if (!_isFlipped) {
      // 未翻转时：提示点击翻转
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Text(
          '点击卡片查看释义',
          style: theme.textTheme.bodySmall?.copyWith(
            color: isLight
                ? AppTheme.lightTextSecondary
                : AppTheme.darkTextSecondary,
          ),
        ),
      );
    }

    // 翻转后：显示"下一个"按钮
    final isLast = _currentIndex == _words.length - 1;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SizedBox(
        width: double.infinity,
        child: CupertinoButton.filled(
          onPressed: _onNext,
          child: Text(isLast ? '完成' : '下一个'),
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme, bool isLight) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            CupertinoIcons.doc_text,
            size: 56,
            color: theme.colorScheme.primary.withOpacity(0.4),
          ),
          const SizedBox(height: 16),
          Text('单词本为空', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            '该单词本中没有单词，无法开始复习',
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
