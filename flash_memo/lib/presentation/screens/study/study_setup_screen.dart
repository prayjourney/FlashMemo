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
import '../../../core/utils/deck_display.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/custom_action_sheet.dart';
import '../../widgets/empty_state_widget.dart';
import '../settings/study_plan_screen.dart';
import '../deck/deck_list_screen.dart';
import 'flashcard_screen.dart';
import '../../../../l10n/app_text.dart';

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
  String _difficultyLabel = tr('初级 (A1-A2)');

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
  /// [autoStartOnRestart] 为 true 时（从「开始学习」触发），点「重新开始」清除旧进度后直接开始学习
  void _showResumeDialog(
    StudySessionPauseModel pauseData, {
    bool autoStartOnRestart = false,
  }) {
    final percent = (pauseData.progress * 100).round();

    showAppSheet<void>(
      context,
      isDismissible: false,
      enableDrag: false,
      builder: (sheetContext) {
        return AppSheetSurface(
          title: tr('继续上次学习？'),
          subtitle: tr('上次学习完成了 {percent}%，还剩 {remaining} 个单词', {'percent': '$percent', 'remaining': '${pauseData.remainingCount}'}),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 6),
              AppProgressBar(value: pauseData.progress, height: 8),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: AppSecondaryButton(
                      label: tr('重新开始'),
                      onPressed: () async {
                        Navigator.pop(sheetContext);
                        await _settingsRepository.setSetting('study_session_pause', '');
                        if (autoStartOnRestart && mounted) _startStudy();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppPrimaryButton(
                      label: tr('继续学习'),
                      height: 50,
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
                          ).then((_) => _refreshAfterStudy());
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  /// 学习返回后刷新打卡、统计与当前计划的待复习/新词数量
  void _refreshAfterStudy() {
    _loadStreak();
    _loadStudyStats();
    if (_hasStudyPlan) {
      _checkStudyPlan();
    } else if (_selectedDeck != null) {
      _loadDueCount();
    }
  }

  /// 构建连续打卡徽章
  Widget _buildStreakBadge(bool isLight) {
    final isActive = _hasStudiedToday && _streakDays > 0;
    return AppChip(
      label: '$_streakDays',
      icon: CupertinoIcons.flame_fill,
      color: isActive ? AppTheme.orange : AppTheme.gray,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
    );
  }

  /// 构建学习统计徽章
  Widget _buildStatsCard(bool isLight) {
    final theme = Theme.of(context);
    final todayTotal = _todayWordsNew + _todayWordsReviewed;
    final items = <(IconData, Color, String, String)>[
      (CupertinoIcons.flame_fill, AppTheme.orange, '$_totalStudyDays', tr('累计天数')),
      (CupertinoIcons.doc_text_fill, AppTheme.green, '$_totalWordsStudied', tr('累计单词')),
      (CupertinoIcons.scope, AppTheme.blue, '$todayTotal', tr('今日已学')),
    ];
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
      child: Row(
        children: items.map((item) {
          return Expanded(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item.$1, size: 13, color: item.$2),
                    const SizedBox(width: 4),
                    Text(
                      item.$3,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: 18,
                        letterSpacing: -0.01,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  item.$4,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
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
        return AppCard(
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const AppIconBadge(
                icon: CupertinoIcons.bolt_fill,
                color: AppTheme.orange,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('重新开始'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr('连续打卡中断了，今天开始学习就能重新点燃！'),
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
      1 => tr('初级 (A1-A2)'),
      2 => tr('中级 (B1-B2)'),
      3 => tr('高级 (C1-C2)'),
      _ => tr('初级 (A1-A2)'),
    };
  }

  Color _getDifficultyColor(int level) {
    return switch (level) {
      1 => AppTheme.green,
      2 => AppTheme.orange,
      3 => AppTheme.red,
      _ => AppTheme.green,
    };
  }

  /// 开始学习
  Future<void> _startStudy() async {
    // 与单词本直进保持一致：有未完成的会话先询问是否继续
    try {
      final pauseJson = await _settingsRepository.getSetting('study_session_pause');
      if (pauseJson != null && pauseJson.isNotEmpty) {
        final pause = StudySessionPauseModel.fromJsonString(pauseJson);
        if (!pause.isExpired && pause.remainingCount > 0 && mounted) {
          _showResumeDialog(pause, autoStartOnRestart: true);
          return;
        }
      }
    } catch (e, stackTrace) {
      AppLogger.e('检查暂停会话失败', error: e, stackTrace: stackTrace);
    }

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
    ).then((_) => _refreshAfterStudy());
  }

  void _showSelectDeckHint() {
    showCustomActionSheet(
      context: context,
      title: tr('请选择单词本'),
      message: tr('你需要先选择一个单词本才能开始学习'),
      actions: [],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('确定')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final isMinimal = ref.watch(themeProvider).themeMode == AppThemeMode.minimal;

    // 从单词本等页面 push 进入时提供返回入口；作为首页 Tab 时不显示
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      body: Stack(
        children: [
          Column(
            children: [
              if (canPop) AppTopBar(title: tr('开始学习')),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    canPop ? 8 : MediaQuery.paddingOf(context).top,
                    16,
                    24,
                  ),
                  child: _hasStudyPlan
                      ? _buildPlanOverview(theme, isLight, isMinimal)
                      : _buildFreeSelectView(theme, isLight, isMinimal),
                ),
              ),
            ],
          ),
          if (_isAutoStarting)
            Container(
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.2),
              child: const Center(
                child: CupertinoActivityIndicator(radius: 14),
              ),
            ),
        ],
      ),
    );
  }

  /// 有计划时的概览视图
  Widget _buildPlanOverview(ThemeData theme, bool isLight, bool isMinimal) {
    final sourceName = _isExpansionPlan
        ? tr('扩展单词本')
        : (_planDeck != null ? deckDisplayName(_planDeck!) : '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppPageHeader(
          title: tr('今日学习计划'),
          subtitle: tr('你的每日学习目标已就绪，点击开始学习'),
          trailing: _buildStreakBadge(isLight),
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 16),
        ),
        _buildStatsCard(isLight),
        const SizedBox(height: 16),

        // 计划概览卡片
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppIconBadge(
                    icon: _isExpansionPlan
                        ? CupertinoIcons.globe
                        : CupertinoIcons.folder_fill,
                    color: theme.colorScheme.primary,
                    size: 42,
                    iconSize: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sourceName,
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr('学习来源'),
                          style: theme.textTheme.bodySmall,
                        ),
                        if (_isExpansionPlan) ...[
                          const SizedBox(height: 8),
                          AppChip(
                            label: _difficultyLabel,
                            color: _getDifficultyColor(_difficultyLevel),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: AppHairline(),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildPlanStatItem(tr('每日新词'), '$_planDailyCount', theme, isMinimal),
                  _buildPlanStatItem(tr('待复习'), '$_planDueCount', theme, isMinimal),
                  _buildPlanStatItem(tr('新词余量'), '$_planNewCount', theme, isMinimal),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 开始学习按钮
        if (isMinimal)
          AppTonalButton(
            label: tr('开始学习'),
            height: 54,
            onPressed: _startStudy,
          )
        else
          AppPrimaryButton(
            label: tr('开始学习'),
            height: 54,
            onPressed: _startStudy,
          ),
        const SizedBox(height: 12),

        // 修改计划按钮
        AppSecondaryButton(
          label: tr('修改计划'),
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
        ),
      ],
    );
  }

  Widget _buildPlanStatItem(String label, String value, ThemeData theme, bool isMinimal) {
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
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
        AppPageHeader(
          title: tr('准备开始学习'),
          subtitle: tr('选择单词本并设置今日学习目标'),
          trailing: _buildStreakBadge(isLight),
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 16),
        ),
        _buildStatsCard(isLight),
        const SizedBox(height: 16),

        // 学习计划提示卡片
        _buildPlanHintCard(theme, isLight),

        // 单词本选择
        AppSectionHeader(tr('选择单词本')),
        _buildDeckSelector(deckState.decks, isLight),

        // 学习目标设置
        if (_selectedDeck != null) ...[
          AppSectionHeader(
            tr('今日目标'),
            trailing: _selectedDeck?.isDefault == true
                ? null
                : AppChip(
                    label: _difficultyLabel,
                    color: _getDifficultyColor(_difficultyLevel),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  ),
          ),
          _buildTargetSettings(theme, isLight),
        ],
        const SizedBox(height: 24),

        // 开始学习按钮
        if (isMinimal)
          AppTonalButton(
            label: tr('开始学习'),
            height: 54,
            onPressed: _startStudy,
          )
        else
          AppPrimaryButton(
            label: tr('开始学习'),
            height: 54,
            onPressed: _startStudy,
          ),
      ],
    );
  }

  /// 学习计划提示卡片
  Widget _buildPlanHintCard(ThemeData theme, bool isLight) {
    final primary = theme.colorScheme.primary;
    return AppCard(
      color: primary.withValues(alpha: isLight ? 0.08 : 0.14),
      bordered: false,
      shadow: false,
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const StudyPlanScreen()),
        );
        // 保存计划后不再回到选词页，直接按计划一键开始学习
        if (result == true && mounted) {
          setState(() {
            _hasStudyPlan = false;
            _planDeck = null;
          });
          await _checkStudyPlan();
          if (mounted) _startStudy();
        }
      },
      child: Row(
        children: [
          Icon(
            CupertinoIcons.lightbulb_fill,
            color: primary,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('设置学习计划，一键开始学习'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tr('在设置中可以配置每日学习的单词本和数量'),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Icon(
            CupertinoIcons.chevron_right,
            color: primary,
            size: 16,
          ),
        ],
      ),
    );
  }

  /// 单词本选择器
  Widget _buildDeckSelector(List<DeckModel> decks, bool isLight) {
    if (decks.isEmpty) {
      return EmptyStateWidget(
        icon: CupertinoIcons.folder_badge_plus,
        title: tr('暂无单词本'),
        description: tr('请先创建一个单词本，再开始学习'),
        iconColor: AppTheme.orange,
        action: SizedBox(
          width: 180,
          child: AppTonalButton(
            label: tr('创建单词本'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DeckListScreen()),
            ),
          ),
        ),
      );
    }

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < decks.length; i++)
            Builder(builder: (context) {
              final deck = decks[i];
              final isSelected = _selectedDeck?.id == deck.id;
              final accentColor = AppTheme.accentColors.values.elementAt(
                deck.color % AppTheme.accentColors.length,
              );
              return AppListRow(
                showDivider: i != decks.length - 1,
                showChevron: false,
                leading: AppIconBadge(
                  icon: isFavoriteDeck(deck)
                      ? CupertinoIcons.star_fill
                      : CupertinoIcons.folder_fill,
                  color: accentColor,
                  size: 34,
                  iconSize: 16,
                ),
                title: deckDisplayName(deck),
                subtitle: deckDisplayDescription(deck),
                trailing: isSelected
                    ? Icon(
                        CupertinoIcons.checkmark_circle_fill,
                        color: accentColor,
                        size: 22,
                      )
                    : null,
                onTap: () {
                  setState(() {
                    _selectedDeck = deck;
                  });
                  _loadDueCount();
                },
              );
            }),
        ],
      ),
    );
  }

  /// 学习目标设置
  Widget _buildTargetSettings(ThemeData theme, bool isLight) {
    final primary = theme.colorScheme.primary;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          // 复习数量（只读显示）
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(tr('待复习'), style: theme.textTheme.titleMedium),
                ),
                Text(
                  tr('{count} 个', {'count': '$_reviewCount'}),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: _reviewCount > 0
                        ? primary
                        : AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          const AppHairline(indent: 16),
          // 新词数量（可调节）
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 9, 12, 9),
            child: Row(
              children: [
                Expanded(
                  child: Text(tr('新词'), style: theme.textTheme.titleMedium),
                ),
                AppCircleButton(
                  icon: CupertinoIcons.minus,
                  size: 32,
                  iconSize: 14,
                  color: _newWordCount > 0
                      ? primary
                      : AppTheme.textTertiary(context),
                  backgroundColor: primary.withValues(alpha: 0.10),
                  onTap: _newWordCount > 0
                      ? () => setState(() => _newWordCount--)
                      : null,
                ),
                SizedBox(
                  width: 46,
                  child: Text(
                    '$_newWordCount',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                AppCircleButton(
                  icon: CupertinoIcons.plus,
                  size: 32,
                  iconSize: 14,
                  color: primary,
                  backgroundColor: primary.withValues(alpha: 0.10),
                  onTap: () => setState(() => _newWordCount++),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
