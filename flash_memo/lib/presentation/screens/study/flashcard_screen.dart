import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/animation_config_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/sm2_algorithm.dart';
import '../../../data/models/deck_model.dart';
import '../../../data/models/review_model.dart';
import '../../../data/models/study_session_pause.dart';
import '../../../data/models/word_model.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../data/repositories/study_log_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../domain/services/tts_service.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/flashcard_widget.dart';
import '../../widgets/rating_buttons.dart';
import 'study_complete_screen.dart';

/// 闪卡学习页面
/// 展示今日需要复习和新学的单词，支持3D翻转查看释义
class FlashcardScreen extends ConsumerStatefulWidget {
  final DeckModel deck;
  final int newWordCount;
  final int reviewCount;
  final StudySessionPauseModel? resumeData;

  const FlashcardScreen({
    super.key,
    required this.deck,
    required this.newWordCount,
    required this.reviewCount,
    this.resumeData,
  });

  @override
  ConsumerState<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends ConsumerState<FlashcardScreen> {
  final WordRepository _wordRepository = WordRepository();
  final ReviewRepository _reviewRepository = ReviewRepository();
  final StudyLogRepository _studyLogRepository = StudyLogRepository();
  final SettingsRepository _settingsRepository = SettingsRepository();
  final Stopwatch _stopwatch = Stopwatch();

  List<WordModel> _words = [];
  List<int> _dueWordIds = []; // 复习词 ID 列表
  List<int> _newWordIds = []; // 新词 ID 列表
  int _currentIndex = 0;
  bool _isFlipped = false;
  bool _isLoading = true;
  bool _isProcessing = false;
  String _ttsVoice = 'us';
  int _difficultyLevel = 1; // 1=初级, 2=中级, 3=高级
  bool _isStudyFinished = false;

  static const String _pauseKey = 'study_session_pause';

  @override
  void initState() {
    super.initState();
    _loadStudyWords();
  }

  /// 加载今日学习单词：复习词 + 新词
  /// 如果有恢复数据，直接使用保存的单词列表
  Future<void> _loadStudyWords() async {
    try {
      // 加载 TTS 语音偏好和学习难度
      _ttsVoice = await _settingsRepository.getSettingWithDefault('tts_voice');
      final difficultySetting = await _settingsRepository.getSettingWithDefault('study_plan_difficulty_level');
      _difficultyLevel = int.tryParse(difficultySetting.isNotEmpty ? difficultySetting : await _settingsRepository.getSettingWithDefault('word_difficulty_level')) ?? 1;

      // CEFR 范围映射
      final (minCefr, maxCefr) = switch (_difficultyLevel) {
        1 => (1, 2),
        2 => (3, 4),
        3 => (5, 6),
        _ => (1, 2),
      };

      if (widget.resumeData != null) {
        // 恢复模式：按保存的 wordIds 加载
        final resume = widget.resumeData!;
        final words = <WordModel>[];
        for (final id in resume.wordIds) {
          final word = await _wordRepository.getWordById(id);
          if (word != null) words.add(word);
        }

        if (mounted) {
          setState(() {
            _words = words;
            _currentIndex = resume.currentIndex;
            _dueWordIds = [];
            _newWordIds = [];
            _isLoading = false;
          });
        }
        _stopwatch.start();
        AppLogger.i('恢复学习进度: count=${words.length}, currentIndex=${resume.currentIndex}, remaining=${resume.remainingCount}');
        return;
      }

      // 正常模式：获取今日到期复习单词
      final dueWordIds = await _reviewRepository.getDueWordIds(
        deckId: widget.deck.id,
        limit: widget.reviewCount,
      );

      // 获取新词（无复习记录），按 CEFR 等级过滤
      final newWordIds = await _reviewRepository.getNewWordIds(
        widget.deck.id,
        limit: widget.newWordCount,
        minCefr: minCefr,
        maxCefr: maxCefr,
      );

      final allIds = <int>[...dueWordIds, ...newWordIds];
      final words = <WordModel>[];
      for (final id in allIds) {
        final word = await _wordRepository.getWordById(id);
        if (word != null) words.add(word);
      }

      if (mounted) {
        setState(() {
          _dueWordIds = dueWordIds;
          _newWordIds = newWordIds;
          _words = words;
          _isLoading = false;
        });
      }
      _stopwatch.start();
      AppLogger.i('加载学习单词: count=${words.length}, review=${dueWordIds.length}, new=${newWordIds.length}');
    } catch (e, stackTrace) {
      AppLogger.e('加载学习单词失败', error: e, stackTrace: stackTrace);
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// 保存当前学习进度到设置
  Future<void> _savePauseState(int index) async {
    if (_words.isEmpty) return;
    final pauseData = StudySessionPauseModel(
      deckId: widget.deck.id,
      wordIds: _words.map((w) => w.id).toList(),
      currentIndex: index,
      startTime: DateTime.now(),
      newWordCount: widget.newWordCount,
      reviewCount: widget.reviewCount,
    );
    await _settingsRepository.setSetting(_pauseKey, pauseData.toJsonString());
  }

  /// 清除暂停状态
  Future<void> _clearPauseState() async {
    await _settingsRepository.setSetting(_pauseKey, '');
  }

  /// 翻转卡片
  void _onFlip() {
    if (_isProcessing) return;
    setState(() {
      _isFlipped = !_isFlipped;
    });
  }

  /// 处理评级
  /// 根据用户评级调用 SM-2 算法更新复习记录
  Future<void> _onRating(String rating) async {
    if (_isProcessing || _words.isEmpty) return;
    setState(() => _isProcessing = true);

    try {
      final currentWord = _words[_currentIndex];
      ReviewModel? review = await _reviewRepository.getReviewByWordId(currentWord.id);

      // 如果是新词（无复习记录），先创建
      if (review == null) {
        final reviewId = await _reviewRepository.createReview(currentWord.id);
        if (reviewId > 0) {
          review = await _reviewRepository.getReviewById(reviewId);
        }
      }

      if (review != null) {
        final quality = SM2Algorithm.qualityFromRating(rating);
        final result = SM2Algorithm.calculate(
          interval: review.interval,
          repetitions: review.repetitions,
          easeFactor: review.easeFactor,
          quality: quality,
        );

        final nextReviewDate = SM2Algorithm.calculateNextReviewDate(result['interval'] as int);
        final nextReviewTime = SM2Algorithm.formatDateTime(nextReviewDate);

        await _reviewRepository.updateReview(
          id: review.id,
          interval: result['interval'] as int,
          repetitions: result['repetitions'] as int,
          easeFactor: result['easeFactor'] as double,
          nextReviewTime: nextReviewTime,
          status: result['status'] as String,
        );

        AppLogger.i('评级完成: word=${currentWord.term}, rating=$rating, quality=$quality, next=$nextReviewTime');
      }

      // 切换到下一张卡片或完成学习
      if (mounted) {
        if (_currentIndex < _words.length - 1) {
          // 先保存下一张的进度，再更新状态
          await _savePauseState(_currentIndex + 1);
          setState(() {
            _currentIndex++;
            _isFlipped = false;
            _isProcessing = false;
          });
        } else {
          // 学习完成，清除暂停状态并跳转完成页
          await _clearPauseState();
          _isStudyFinished = true;
          await _finishStudy();
        }
      }
    } catch (e, stackTrace) {
      AppLogger.e('评级处理失败', error: e, stackTrace: stackTrace);
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  /// 完成学习，记录学习日志并跳转完成页
  Future<void> _finishStudy() async {
    _stopwatch.stop();
    final durationSeconds = _stopwatch.elapsed.inSeconds;

    // 统计新学数和复习数
    int wordsNew = 0;
    int wordsReviewed = 0;
    for (final word in _words) {
      if (_newWordIds.contains(word.id)) {
        wordsNew++;
      } else if (_dueWordIds.contains(word.id)) {
        wordsReviewed++;
      }
    }
    // 恢复模式下无法区分新词/复习词，按全部计为复习
    if (widget.resumeData != null && _dueWordIds.isEmpty && _newWordIds.isEmpty) {
      wordsReviewed = _words.length;
    }

    // 记录学习前是否已学习（用于判断连续打卡是否+1）
    final hadStudiedToday = await _studyLogRepository.hasStudiedToday();

    final today = DateTime.now();
    final studyDate =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    await _studyLogRepository.incrementStudyData(
      studyDate: studyDate,
      deckId: widget.deck.id,
      wordsNew: wordsNew,
      wordsReviewed: wordsReviewed,
      durationSeconds: durationSeconds,
    );

    // 获取更新后的连续打卡天数
    final streakDays = await _studyLogRepository.getStreakDays();

    AppLogger.i('学习完成: new=$wordsNew, reviewed=$wordsReviewed, duration=${durationSeconds}s, streak=$streakDays');

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => StudyCompleteScreen(
            deckName: widget.deck.isDefault
                ? (AppLocalizations.of(context)?.defaultDeck ?? widget.deck.name)
                : widget.deck.name,
            wordsNew: wordsNew,
            wordsReviewed: wordsReviewed,
            durationSeconds: durationSeconds,
            streakDays: streakDays,
            isFirstStudyToday: !hadStudiedToday,
          ),
        ),
      );
    }
  }

  /// 发音：调用 TTS 朗读当前单词
  void _onSpeak() {
    final word = _words[_currentIndex];
    final voice = _ttsVoice == 'both' ? 'uk' : _ttsVoice;
    TtsService.instance.speak(word.term, overrideVoice: voice);
  }

  /// 朗读当前单词的例句
  void _onSpeakExample() {
    final word = _words[_currentIndex];
    if (word.exampleSentence != null && word.exampleSentence!.isNotEmpty) {
      final voice = _ttsVoice == 'both' ? 'uk' : _ttsVoice;
      TtsService.instance.speak(word.exampleSentence!, overrideVoice: voice);
    }
  }

  /// 切换当前单词的标星状态
  Future<void> _toggleStar() async {
    if (_words.isEmpty) return;
    final word = _words[_currentIndex];
    final newState = !word.isStarred;
    final success = await _wordRepository.toggleStar(word.id, newState);
    if (success && mounted) {
      setState(() {
        _words[_currentIndex] = word.copyWith(isStarred: newState);
      });
    }
  }

  @override
  void dispose() {
    // 如果学习未完成，保存当前进度
    if (!_isStudyFinished && _words.isNotEmpty && _currentIndex < _words.length) {
      _savePauseState(_currentIndex);
      AppLogger.i('学习中断，已保存进度: currentIndex=$_currentIndex, total=${_words.length}');
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _words.isEmpty
                    ? _buildEmptyState(theme, isLight)
                    : _buildStudyBody(theme, isLight),
          ),
          // 固定导航栏 + 进度条
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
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
                            widget.deck.isDefault
                                ? (AppLocalizations.of(context)?.defaultDeck ?? widget.deck.name)
                                : widget.deck.name,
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
                          if (!_isLoading && _words.isNotEmpty)
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                '${_currentIndex + 1} / ${_words.length}',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: isLight
                                      ? AppTheme.lightTextSecondary
                                      : AppTheme.darkTextSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (!_isLoading && _words.isNotEmpty)
                    LinearProgressIndicator(
                      value: (_currentIndex + 1) / _words.length,
                      backgroundColor: isLight
                          ? AppTheme.lightBackground
                          : AppTheme.darkBackground,
                      valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                      minHeight: 3,
                    ),
                ],
              ),
            ),
          ),


        ],
      ),
    );
  }

  /// 空状态：没有需要学习的单词
  Widget _buildEmptyState(ThemeData theme, bool isLight) {
    return EmptyStateWidget(
      icon: CupertinoIcons.checkmark_circle_fill,
      title: '今日学习已完成',
      description: '该单词本暂时没有需要复习或学习的单词',
      iconColor: const Color(0xFF34C759),
      action: CupertinoButton.filled(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        borderRadius: BorderRadius.circular(12),
        onPressed: () => Navigator.pop(context),
        child: const Text('返回'),
      ),
    );
  }

  /// 学习主体：闪卡 + 控制按钮
  Widget _buildStudyBody(ThemeData theme, bool isLight) {
    final config = ref.watch(animationConfigProvider).config;
    final currentWord = _words[_currentIndex];

    // 导航栏(60) + 进度条(3) = 63，Padding top 72 使间距为 12px，与单词本详情页一致
    return Column(
      children: [
        // 闪卡区域 - 上面部分，占满剩余空间，左右有边距
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 72, 16, 0),
            child: AnimatedSwitcher(
              duration: config.cardSwitchDuration,
              switchInCurve: config.cardSwitchInCurve,
              switchOutCurve: config.cardSwitchOutCurve,
              transitionBuilder: (Widget child, Animation<double> animation) {
                final isEntering =
                    (child.key as ValueKey<int>).value == _currentIndex;
                final slideOffset = config.cardSwitchSlideOffset;

                final offsetTween = isEntering
                    ? Tween<Offset>(
                        begin: Offset(slideOffset, 0),
                        end: Offset.zero,
                      )
                    : Tween<Offset>(
                        begin: Offset.zero,
                        end: Offset(-slideOffset, 0),
                      );

                final scaleTween = isEntering
                    ? Tween<double>(
                        begin: config.cardSwitchScaleBegin,
                        end: 1.0,
                      )
                    : Tween<double>(
                        begin: 1.0,
                        end: config.cardSwitchScaleBegin,
                      );

                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: offsetTween.animate(animation),
                    child: ScaleTransition(
                      scale: scaleTween.animate(animation),
                      child: child,
                    ),
                  ),
                );
              },
              layoutBuilder: (currentChild, previousChildren) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    ...previousChildren,
                    if (currentChild != null) currentChild,
                  ],
                );
              },
              child: FlashcardWidget(
                key: ValueKey<int>(_currentIndex),
                word: currentWord,
                difficultyLevel: _difficultyLevel,
                isFlipped: _isFlipped,
                onFlip: _onFlip,
                onSpeak: _onSpeak,
                onSpeakExample: _onSpeakExample,
                onToggleStar: _toggleStar,
                ttsVoice: _ttsVoice,
              ),
            ),
          ),
        ),

        // 卡片与按钮间距
        const SizedBox(height: 12),

        // 评级按钮：下面部分，贴边显示
        // 正面直接评分跳转，反面查看释义后评分
        RatingButtons(
          isVisible: true,
          isEnabled: !_isProcessing,
          onRating: _onRating,
        ),

        // 底部间距
        const SizedBox(height: 12),
      ],
    );
  }
}
