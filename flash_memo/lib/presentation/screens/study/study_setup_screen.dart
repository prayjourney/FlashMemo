import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/deck_model.dart';
import '../../../data/models/study_session_pause.dart';
import '../../../data/repositories/deck_repository.dart';
import '../../../data/repositories/dictionary_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../data/repositories/study_log_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../domain/providers/deck_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../widgets/custom_action_sheet.dart';
import '../../widgets/empty_state_widget.dart';
import '../settings/study_plan_screen.dart';
import '../deck/deck_list_screen.dart';
import 'flashcard_screen.dart';

/// 学习设置页面
/// 选择单词本和每日目标后进入闪卡学习
class StudySetupScreen extends ConsumerStatefulWidget {
  final DeckModel? deck;

  const StudySetupScreen({super.key, this.deck});

  @override
  ConsumerState<StudySetupScreen> createState() => _StudySetupScreenState();
}

class _StudySetupScreenState extends ConsumerState<StudySetupScreen> {
  final ReviewRepository _reviewRepository = ReviewRepository();
  final SettingsRepository _settingsRepository = SettingsRepository();
  final DeckRepository _deckRepository = DeckRepository();
  final DictionaryRepository _dictionaryRepository = DictionaryRepository();
  final WordRepository _wordRepository = WordRepository();
  final StudyLogRepository _studyLogRepository = StudyLogRepository();

  DeckModel? _selectedDeck;
  int _newWordCount = 10;
  int _reviewCount = 0;
  bool _isAutoStarting = false;
  int _streakDays = 0;
  bool _hasStudiedToday = false;

  // 学习统计
  int _todayWordsNew = 0;
  int _todayWordsReviewed = 0;
  int _totalStudyDays = 0;
  int _totalWordsStudied = 0;

  // 学习难度
  int _difficultyLevel = 1;
  String _difficultyLabel = '初级 (A1-A2)';

  // 学习计划相关状态
  bool _hasStudyPlan = false;
  bool _isExpansionPlan = false;
  DeckModel? _planDeck;
  int _planDailyCount = 10;
  int _planDueCount = 0;
  int _planNewCount = 0;

  @override
  void initState() {
    super.initState();
    _selectedDeck = widget.deck;
    _loadStreak();
    _loadStudyStats();
    if (_selectedDeck != null) {
      _loadDueCount();
    } else {
      _checkStudyPlan();
    }
    _checkPausedSession();
  }

  /// 加载连续打卡天数和今日学习状态
  Future<void> _loadStreak() async {
    try {
      final streak = await _studyLogRepository.getStreakDays();
      final hasStudied = await _studyLogRepository.hasStudiedToday();
      if (mounted) {
        setState(() {
          _streakDays = streak;
          _hasStudiedToday = hasStudied;
        });
      }
    } catch (e, stackTrace) {
      AppLogger.e('加载连续打卡数据失败', error: e, stackTrace: stackTrace);
    }
  }

  /// 加载学习统计数据
  Future<void> _loadStudyStats() async {
    try {
      final totalDays = await _studyLogRepository.getTotalStudyDays();
      final totalWords = await _studyLogRepository.getTotalWordsStudied();
      final today = DateTime.now();
      final todayStr = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      final todayLog = await _studyLogRepository.getStudyLogByDate(todayStr);
      if (mounted) {
        setState(() {
          _totalStudyDays = totalDays;
          _totalWordsStudied = totalWords;
          _todayWordsNew = todayLog?.wordsNew ?? 0;
          _todayWordsReviewed = todayLog?.wordsReviewed ?? 0;
        });
      }
    } catch (e, stackTrace) {
      AppLogger.e('加载学习统计失败', error: e, stackTrace: stackTrace);
    }
  }

  /// 检查是否有暂停的学习会话
  Future<void> _checkPausedSession() async {
    try {
      final pauseJson = await _settingsRepository.getSetting('study_session_pause');
      if (pauseJson == null || pauseJson.isEmpty) return;

      final pauseData = StudySessionPauseModel.fromJsonString(pauseJson);

      // 暂停已过期（超过24小时）则清除
      if (pauseData.isExpired) {
        await _settingsRepository.setSetting('study_session_pause', '');
        return;
      }

      // 暂停已完成（没有剩余单词）则清除
      if (pauseData.remainingCount <= 0) {
        await _settingsRepository.setSetting('study_session_pause', '');
        return;
      }

      if (!mounted) return;
      _showResumeDialog(pauseData);
    } catch (e, stackTrace) {
      AppLogger.e('检查暂停会话失败', error: e, stackTrace: stackTrace);
    }
  }

  /// 显示恢复学习弹窗
  void _showResumeDialog(StudySessionPauseModel pauseData) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final percent = (pauseData.progress * 100).round();

    showModalBottomSheet(
      context: context,
      backgroundColor: isLight ? const Color(0xFFF2F2F7) : const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      constraints: const BoxConstraints(maxWidth: double.infinity),
      isDismissible: false,
      builder: (sheetContext) {
        return SafeArea(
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
                  '继续上次学习？',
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
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        '上次学习完成了 $percent%，还剩 ${pauseData.remainingCount} 个单词',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: pauseData.progress,
                          backgroundColor: isLight
                              ? AppTheme.lightBackground
                              : AppTheme.darkBackground,
                          valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                          minHeight: 6,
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
                          onPressed: () async {
                            Navigator.pop(sheetContext);
                            await _settingsRepository.setSetting('study_session_pause', '');
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            '重新开始',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFFFF3B30),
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
                            Navigator.pop(sheetContext);
                            final deck = await _deckRepository.getDeckById(pauseData.deckId);
                            if (deck != null && mounted) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FlashcardScreen(
                                    deck: deck,
                                    newWordCount: pauseData.newWordCount,
                                    reviewCount: pauseData.reviewCount,
                                    resumeData: pauseData,
                                  ),
                                ),
                              ).then((_) => _loadStreak());
                            }
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            '继续学习',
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
        );
      },
    );
  }

  /// 构建连续打卡徽章
  Widget _buildStreakBadge(bool isLight) {
    final isActive = _streakDays > 0;
    final flameColor = _hasStudiedToday
        ? const Color(0xFFFF3B30)
        : (isLight ? AppTheme.lightTextSecondary : AppTheme.darkTextSecondary);
    return GestureDetector(
      onTap: () {
        // 点击跳转到统计页
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isActive
              ? const Color(0xFFFF3B30).withOpacity(0.1)
              : (isLight ? AppTheme.lightBackground : AppTheme.darkBackground),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? const Color(0xFFFF3B30).withOpacity(0.2)
                : (isLight
                    ? AppTheme.lightTextSecondary.withOpacity(0.1)
                    : Colors.white.withOpacity(0.08)),
            width: 0.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.flame_fill,
              size: 14,
              color: flameColor,
            ),
            const SizedBox(width: 4),
            Text(
              '$_streakDays',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: isActive
                    ? const Color(0xFFFF3B30)
                    : (isLight
                        ? AppTheme.lightTextSecondary
                        : AppTheme.darkTextSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建学习统计徽章
  Widget _buildStatsCard(bool isLight) {
    final theme = Theme.of(context);
    final todayTotal = _todayWordsNew + _todayWordsReviewed;
    final items = [
      ('🔥', _totalStudyDays.toString(), '累计天数'),
      ('📝', _totalWordsStudied.toString(), '累计单词'),
      ('🎯', todayTotal > 0 ? '$todayTotal' : '0', '今日已学'),
    ];
    return Row(
      children: items.map((item) {
        final icon = item.$1;
        final value = item.$2;
        final label = item.$3;
        return Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(isLight ? 0.08 : 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  icon,
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(width: 6),
                Text(
                  value,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  /// 构建连续打卡断掉的提示卡片
  Widget _buildStreakBreakBanner(bool isLight) {
    if (_streakDays > 0 || _hasStudiedToday) return const SizedBox.shrink();
    // 判断是否有学习记录（是否是新用户）
    return FutureBuilder<bool>(
      future: _studyLogRepository.getTotalStudyDays().then((d) => d > 0),
      builder: (context, snapshot) {
        if (snapshot.data != true) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(16),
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
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF9500).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  CupertinoIcons.bolt_fill,
                  color: Color(0xFFFF9500),
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '重新开始',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: isLight
                            ? AppTheme.lightTextPrimary
                            : AppTheme.darkTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '连续打卡中断了，今天开始学习就能重新点燃！',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 检查是否有学习计划，有则加载计划信息（不自动跳转）
  Future<void> _checkStudyPlan() async {
    final difficultySetting = await _settingsRepository.getSettingWithDefault('study_plan_difficulty_level');
    if (difficultySetting.isEmpty) {
      // 回退到旧的全局难度设置（兼容）
      final oldDifficulty = await _settingsRepository.getSettingWithDefault('word_difficulty_level');
      _difficultyLevel = int.tryParse(oldDifficulty) ?? 1;
    } else {
      _difficultyLevel = int.tryParse(difficultySetting) ?? 1;
    }
    _difficultyLabel = _getDifficultyLabel(_difficultyLevel);

    final deckIdStr = await _settingsRepository.getSettingWithDefault('study_plan_deck_id');
    if (deckIdStr.isEmpty) return;

    final dailyCountStr = await _settingsRepository.getSettingWithDefault('study_plan_daily_count');
    final dailyCount = int.tryParse(dailyCountStr) ?? 10;

    if (deckIdStr == 'expansion') {
      // 扩展单词本模式：获取扩展单词本信息
      final expansionDeck = await _deckRepository.getExpansionDeck();
      if (expansionDeck != null) {
        final dueCount = await _reviewRepository.getDueCount(expansionDeck.id);
        final newCount = await _getFilteredNewWordCount(expansionDeck.id);

        if (mounted) {
          setState(() {
            _hasStudyPlan = true;
            _isExpansionPlan = true;
            _planDeck = expansionDeck;
            _planDailyCount = dailyCount;
            _planDueCount = dueCount;
            _planNewCount = newCount;
          });
        }
      }
    } else {
      final deckId = int.tryParse(deckIdStr);
      if (deckId == null) return;
      final deck = await _deckRepository.getDeckById(deckId);
      if (deck == null) return;

      final dueCount = await _reviewRepository.getDueCount(deck.id);
      final newCount = await _getFilteredNewWordCount(deck.id);

      if (mounted) {
        setState(() {
          _hasStudyPlan = true;
          _isExpansionPlan = false;
          _planDeck = deck;
          _planDailyCount = dailyCount;
          _planDueCount = dueCount;
          _planNewCount = newCount;
        });
      }
    }
  }

  /// 从内置词典准备学习：按 CEFR 过滤取词导入扩展单词本
  Future<DeckModel?> _prepareExpansionStudy(int dailyCount) async {
    try {
      // 获取扩展单词本
      var expansionDeck = await _deckRepository.getExpansionDeck();
      if (expansionDeck == null) {
        AppLogger.e('扩展单词本不存在');
        return null;
      }

      // 获取扩展单词本已有单词
      final existingWords = await _wordRepository.getWordsByDeckId(expansionDeck.id);
      final existingTerms = existingWords.map((w) => w.term.toLowerCase()).toSet();

      // CEFR 范围映射
      final (minCefr, maxCefr) = switch (_difficultyLevel) {
        1 => ('a1', 'a2'),
        2 => ('b1', 'b2'),
        3 => ('c1', 'c2'),
        _ => ('a1', 'a2'),
      };

      // 从词典按 CEFR 过滤取词（多取一些，过滤后可能不足）
      final dictWords = await _dictionaryRepository.getTopWordsByCefrRange(
        minCefr,
        maxCefr,
        limit: dailyCount * 3,
      );

      // 过滤掉已存在的，取前 dailyCount 个
      final newEntries = dictWords
          .where((e) => !existingTerms.contains(e.word.toLowerCase()))
          .take(dailyCount)
          .toList();

      // 导入新单词到扩展单词本，并带上 CEFR 等级
      for (final entry in newEntries) {
        final wordDifficulty = switch (entry.cefrLevel) {
          'a1' => 1,
          'a2' => 2,
          'b1' => 3,
          'b2' => 4,
          'c1' => 5,
          'c2' => 6,
          _ => 2,
        };
        final wordId = await _wordRepository.createWord(
          deckId: expansionDeck.id,
          term: entry.word,
          phonetic: entry.phonetic,
          phoneticUs: entry.phoneticUs,
          definition: entry.translation ?? entry.definition ?? '',
          source: 1,
          wordDifficulty: wordDifficulty,
        );
        if (wordId > 0) {
          await _reviewRepository.createReview(wordId);
        }
      }

      // 更新扩展单词本数量
      final deckNotifier = ref.read(deckListProvider.notifier);
      await _deckRepository.updateWordCount(expansionDeck.id);
      deckNotifier.loadDecks();

      AppLogger.i('扩展单词本学习准备完成: 导入 ${newEntries.length} 个新词');

      // 重新获取扩展单词本（更新后的数量）
      return await _deckRepository.getDeckById(expansionDeck.id);
    } catch (e, stackTrace) {
      AppLogger.e('扩展单词本学习准备失败', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// 加载选中单词本的待复习数量
  Future<void> _loadDueCount() async {
    if (_selectedDeck == null) return;
    final isDefaultDeck = _selectedDeck!.isDefault;
    if (!isDefaultDeck) {
      final difficultySetting = await _settingsRepository.getSettingWithDefault('study_plan_difficulty_level');
      _difficultyLevel = int.tryParse(difficultySetting.isNotEmpty ? difficultySetting : await _settingsRepository.getSettingWithDefault('word_difficulty_level')) ?? 1;
      _difficultyLabel = _getDifficultyLabel(_difficultyLevel);
    } else {
      _difficultyLabel = '';
    }
    final dueCount = await _reviewRepository.getDueCount(_selectedDeck!.id);
    final newCount = await _getFilteredNewWordCount(_selectedDeck!.id, useCefrFilter: !isDefaultDeck);
    if (mounted) {
      setState(() {
        _reviewCount = dueCount;
        // 新词上限不超过实际新词数量
        if (_newWordCount > newCount) {
          _newWordCount = newCount > 0 ? newCount : 0;
        }
      });
    }
  }

  /// 获取新词数量（默认单词本不过滤，扩展单词本按CEFR过滤）
  Future<int> _getFilteredNewWordCount(int deckId, {bool useCefrFilter = true}) async {
    if (!useCefrFilter) {
      return await _reviewRepository.getNewWordCount(deckId);
    }
    final difficultySetting = await _settingsRepository.getSettingWithDefault('study_plan_difficulty_level');
    final level = int.tryParse(difficultySetting.isNotEmpty ? difficultySetting : await _settingsRepository.getSettingWithDefault('word_difficulty_level')) ?? 1;
    final (minCefr, maxCefr) = switch (level) {
      1 => (1, 2),
      2 => (3, 4),
      3 => (5, 6),
      _ => (1, 2),
    };
    return await _reviewRepository.getNewWordCount(deckId, minCefr: minCefr, maxCefr: maxCefr);
  }

  String _getDifficultyLabel(int level) {
    return switch (level) {
      1 => '初级 (A1-A2)',
      2 => '中级 (B1-B2)',
      3 => '高级 (C1-C2)',
      _ => '初级 (A1-A2)',
    };
  }

  Color _getDifficultyColor(int level) {
    return switch (level) {
      1 => const Color(0xFF34C759),
      2 => const Color(0xFFFF9500),
      3 => const Color(0xFFFF3B30),
      _ => const Color(0xFF34C759),
    };
  }

  /// 开始学习
  Future<void> _startStudy() async {
    if (_hasStudyPlan) {
      await _startPlanStudy();
    } else {
      if (_selectedDeck == null) {
        _showSelectDeckHint();
        return;
      }
      _navigateToStudy(_selectedDeck!, _newWordCount, _reviewCount);
    }
  }

  /// 按计划开始学习
  Future<void> _startPlanStudy() async {
    DeckModel? deck = _planDeck;
    int dailyCount = _planDailyCount;
    int dueCount = _planDueCount;

    if (_isExpansionPlan) {
      setState(() => _isAutoStarting = true);
      deck = await _prepareExpansionStudy(dailyCount);
      if (deck != null && mounted) {
        dueCount = await _reviewRepository.getDueCount(deck.id);
        final newCount = await _getFilteredNewWordCount(deck.id);
        if (dailyCount > newCount) {
          dailyCount = newCount > 0 ? newCount : 0;
        }
      }
      if (mounted) setState(() => _isAutoStarting = false);
      if (deck == null || !mounted) return;
    }

    _navigateToStudy(deck!, dailyCount, dueCount);
  }

  void _navigateToStudy(DeckModel deck, int newWordCount, int reviewCount) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FlashcardScreen(
          deck: deck,
          newWordCount: newWordCount,
          reviewCount: reviewCount,
        ),
      ),
    ).then((_) {
      _loadStreak();
      _loadStudyStats();
    });
  }

  void _showSelectDeckHint() {
    showCustomActionSheet(
      context: context,
      title: '请选择单词本',
      message: '你需要先选择一个单词本才能开始学习',
      actions: [],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: const Text('确定'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final isMinimal = ref.watch(themeProvider).themeMode == AppThemeMode.minimal;

    return Scaffold(
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
            child: _hasStudyPlan
                ? _buildPlanOverview(theme, isLight, isMinimal)
                : _buildFreeSelectView(theme, isLight, isMinimal),
          ),
          if (_isAutoStarting)
            Container(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.2),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }

  /// 有计划时的概览视图
  Widget _buildPlanOverview(ThemeData theme, bool isLight, bool isMinimal) {
    final sourceName = _isExpansionPlan
        ? '扩展单词本'
        : (_planDeck?.isDefault == true
            ? (AppLocalizations.of(context)?.defaultDeck ?? _planDeck?.name ?? '')
            : (_planDeck?.name ?? ''));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              '今日学习计划',
              style: theme.textTheme.displayMedium?.copyWith(
                color: isMinimal ? theme.colorScheme.primary.withOpacity(0.7) : theme.colorScheme.primary,
              ),
            ),
            _buildStreakBadge(isLight),
          ],
        ),
        const SizedBox(height: 8),
          Text(
            '你的每日学习目标已就绪，点击开始学习',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isLight
                  ? AppTheme.lightTextSecondary
                  : AppTheme.darkTextSecondary,
            ),
          ),
        const SizedBox(height: 16),
        _buildStatsCard(isLight),
        const SizedBox(height: 24),

        // 计划概览卡片
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _isExpansionPlan
                          ? CupertinoIcons.globe
                          : CupertinoIcons.folder_fill,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '学习来源',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sourceName,
                          style: theme.textTheme.titleLarge,
                        ),
                        if (_isExpansionPlan) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _getDifficultyColor(_difficultyLevel).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _difficultyLabel,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: _getDifficultyColor(_difficultyLevel),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildPlanStatItem('每日新词', '$_planDailyCount', theme, isMinimal),
                  _buildPlanStatItem('待复习', '$_planDueCount', theme, isMinimal),
                  _buildPlanStatItem('新词余量', '$_planNewCount', theme, isMinimal),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // 开始学习按钮
        SizedBox(
          width: double.infinity,
          child: isMinimal
              ? FilledButton(
                  onPressed: _startStudy,
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary.withOpacity(0.12),
                    foregroundColor: isLight
                        ? Colors.black87
                        : Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 26),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('开始学习'),
                )
              : FilledButton(
                  onPressed: _startStudy,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 26),
                  ),
                  child: const Text('开始学习'),
                ),
        ),
        const SizedBox(height: 12),

        // 修改计划按钮
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const StudyPlanScreen()),
              );
              if (result == true && mounted) {
                setState(() {
                  _hasStudyPlan = false;
                  _planDeck = null;
                });
                await _checkStudyPlan();
              }
            },
            child: const Text('修改计划'),
          ),
        ),
      ],
    );
  }

  Widget _buildPlanStatItem(String label, String value, ThemeData theme, bool isMinimal) {
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.displayMedium?.copyWith(
            color: isMinimal
                ? theme.colorScheme.primary.withOpacity(0.7)
                : theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  /// 无计划时的自由选择视图
  Widget _buildFreeSelectView(ThemeData theme, bool isLight, bool isMinimal) {
    final deckState = ref.watch(deckListProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStreakBreakBanner(isLight),

        // 标题
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              '准备开始学习',
              style: theme.textTheme.displayMedium?.copyWith(
                color: isMinimal ? null : theme.colorScheme.primary,
              ),
            ),
            _buildStreakBadge(isLight),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '选择单词本并设置今日学习目标',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: isLight
                ? AppTheme.lightTextSecondary
                : AppTheme.darkTextSecondary,
          ),
        ),
        const SizedBox(height: 16),
        _buildStatsCard(isLight),
        const SizedBox(height: 24),

        // 学习计划提示卡片
        _buildPlanHintCard(theme, isLight),
        const SizedBox(height: 24),

        // 单词本选择
        Text(
          '选择单词本',
          style: theme.textTheme.headlineLarge,
        ),
        const SizedBox(height: 12),
        _buildDeckSelector(deckState.decks, isLight),
        const SizedBox(height: 32),

        // 学习目标设置
        if (_selectedDeck != null) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '今日目标',
                style: theme.textTheme.headlineLarge,
              ),
              if (_selectedDeck?.isDefault != true)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getDifficultyColor(_difficultyLevel).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _difficultyLabel,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: _getDifficultyColor(_difficultyLevel),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _buildTargetSettings(theme, isLight),
          const SizedBox(height: 32),
        ],

        // 开始学习按钮
        SizedBox(
          width: double.infinity,
          child: isMinimal
              ? FilledButton(
                  onPressed: _startStudy,
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary.withOpacity(0.12),
                    foregroundColor: isLight
                        ? Colors.black87
                        : Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 26),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('开始学习'),
                )
              : FilledButton(
                  onPressed: _startStudy,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 26),
                  ),
                  child: const Text('开始学习'),
                ),
        ),
      ],
    );
  }

  /// 学习计划提示卡片
  Widget _buildPlanHintCard(ThemeData theme, bool isLight) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.primary.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            CupertinoIcons.lightbulb_fill,
            color: theme.colorScheme.primary,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '设置学习计划，一键开始学习',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '在设置中可以配置每日学习的单词本和数量',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              CupertinoIcons.chevron_right,
              color: theme.colorScheme.primary,
              size: 18,
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StudyPlanScreen()),
            ),
          ),
        ],
      ),
    );
  }

  /// 单词本选择器
  Widget _buildDeckSelector(List<DeckModel> decks, bool isLight) {
    final theme = Theme.of(context);
    if (decks.isEmpty) {
      return EmptyStateWidget(
        icon: CupertinoIcons.folder_badge_plus,
        title: '暂无单词本',
        description: '请先创建一个单词本，再开始学习',
        iconColor: const Color(0xFFFF9500),
        action: CupertinoButton.filled(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          borderRadius: BorderRadius.circular(12),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DeckListScreen()),
          ),
          child: const Text('创建单词本'),
        ),
      );
    }

    return Container(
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
      child: Column(
        children: decks.map((deck) {
          final isSelected = _selectedDeck?.id == deck.id;
          final accentColor = AppTheme.accentColors.values.elementAt(
            deck.color % AppTheme.accentColors.length,
          );

          return InkWell(
            onTap: () {
              setState(() {
                _selectedDeck = deck;
              });
              _loadDueCount();
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: isLight
                        ? Colors.black.withOpacity(0.05)
                        : Colors.white.withOpacity(0.05),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: accentColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          deck.isDefault
                              ? (AppLocalizations.of(context)?.defaultDeck ?? deck.name)
                              : deck.name,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
                            color: isSelected
                                ? accentColor
                                : (isLight
                                    ? AppTheme.lightTextPrimary
                                    : AppTheme.darkTextPrimary),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (deck.description != null &&
                            deck.description!.isNotEmpty)
                          Text(
                            deck.description!,
                            style: theme.textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    Icon(
                      CupertinoIcons.checkmark,
                      color: accentColor,
                      size: 20,
                    ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// 学习目标设置
  Widget _buildTargetSettings(ThemeData theme, bool isLight) {
    return Container(
      padding: const EdgeInsets.all(16),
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
      child: Column(
        children: [
          // 复习数量（只读显示）
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '待复习',
                style: theme.textTheme.bodyLarge,
              ),
              Text(
                '$_reviewCount 个',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: _reviewCount > 0
                      ? theme.colorScheme.primary
                      : (isLight
                          ? AppTheme.lightTextSecondary
                          : AppTheme.darkTextSecondary),
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          // 新词数量（可调节）
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '新词',
                style: theme.textTheme.bodyLarge,
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(CupertinoIcons.minus_circle),
                    onPressed: _newWordCount > 0
                        ? () => setState(() => _newWordCount--)
                        : null,
                    color: theme.colorScheme.primary,
                  ),
                  Text(
                    '$_newWordCount',
                    style: theme.textTheme.titleLarge,
                  ),
                  IconButton(
                    icon: const Icon(CupertinoIcons.plus_circle),
                    onPressed: () => setState(() => _newWordCount++),
                    color: theme.colorScheme.primary,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
