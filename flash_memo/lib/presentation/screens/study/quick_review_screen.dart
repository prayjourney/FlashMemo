import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/deck_model.dart';
import '../../../data/models/word_model.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../domain/services/tts_service.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/custom_action_sheet.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/flashcard_widget.dart';
import '../../../../l10n/app_text.dart';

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
  String _ttsVoice = 'us';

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
    showCustomActionSheet(
      context: context,
      title: tr('复习完成'),
      message: tr('本次快速复习了 {count} 个单词', {'count': '${_words.length}'}),
      actions: [],
      cancelButton: CustomActionSheetAction(
        onPressed: () {
          Navigator.pop(context);
          Navigator.pop(context);
        },
        child: Text(tr('确定')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppSubPageScaffold(
      title: tr('随机复习'),
      body: _isLoading
          ? const Center(child: CupertinoActivityIndicator(radius: 14))
          : _words.isEmpty
              ? _buildEmptyState()
              : Column(
                  children: [
                    // 进度条
                    AppProgressBar(
                      value: (_currentIndex + 1) / _words.length,
                      height: 3,
                      backgroundColor: AppTheme.background(context),
                    ),

                    // 进度文字
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 4),
                      child: Text(
                        '${_currentIndex + 1} / ${_words.length}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ),

                    // 闪卡区域
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      child: _buildControls(context),
                    ),
                  ],
                ),
    );
  }

  Widget _buildControls(BuildContext context) {
    final theme = Theme.of(context);
    if (!_isFlipped) {
      // 未翻转时：提示点击翻转
      return SizedBox(
        height: 52,
        child: Center(
          child: Text(
            tr('点击卡片查看释义'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppTheme.textSecondary(context),
            ),
          ),
        ),
      );
    }

    // 翻转后：显示"下一个"按钮
    final isLast = _currentIndex == _words.length - 1;
    return AppPrimaryButton(
      label: isLast ? tr('完成') : tr('下一个'),
      onPressed: _onNext,
    );
  }

  Widget _buildEmptyState() {
    return EmptyStateWidget(
      icon: CupertinoIcons.doc_text,
      title: tr('单词本为空'),
      description: tr('该单词本中没有单词，无法开始复习'),
    );
  }
}
