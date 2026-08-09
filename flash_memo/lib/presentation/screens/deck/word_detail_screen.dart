import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/phonetic_display_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/deck_model.dart';
import '../../../data/models/dict_entry_model.dart';
import '../../../data/repositories/deck_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../domain/providers/deck_provider.dart';
import '../../../domain/services/tts_service.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../widgets/custom_action_sheet.dart';

/// 词典单词详情页
/// 展示单词的音标、释义、例句，支持发音和加入单词本
class WordDetailScreen extends ConsumerStatefulWidget {
  final DictEntryModel entry;

  const WordDetailScreen({
    super.key,
    required this.entry,
  });

  @override
  ConsumerState<WordDetailScreen> createState() => _WordDetailScreenState();
}

class _WordDetailScreenState extends ConsumerState<WordDetailScreen> {
  final DeckRepository _deckRepository = DeckRepository();
  final WordRepository _wordRepository = WordRepository();
  final ReviewRepository _reviewRepository = ReviewRepository();
  final SettingsRepository _settingsRepository = SettingsRepository();

  String? _playingVoice;
  String _ttsVoice = 'us';

  @override
  void initState() {
    super.initState();
    _loadTtsVoice();
  }

  Future<void> _loadTtsVoice() async {
    final voice = await _settingsRepository.getSettingWithDefault('tts_voice');
    if (mounted) {
      setState(() => _ttsVoice = voice.isNotEmpty ? voice : 'us');
    }
  }

  /// 朗读单词
  Future<void> _onSpeak(String voice) async {
    if (_playingVoice != null) return;
    setState(() => _playingVoice = voice);
    await TtsService.instance.speak(widget.entry.word, overrideVoice: voice);
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() => _playingVoice = null);
  }

  /// 朗读例句
  Future<void> _onSpeakExample() async {
    final example = widget.entry.example;
    if (example == null || example.isEmpty) return;
    if (_playingVoice != null) return;
    setState(() => _playingVoice = 'example');
    await TtsService.instance.speak(example);
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() => _playingVoice = null);
  }

  /// 显示选择单词本对话框
  Future<void> _showAddToDeckDialog() async {
    final decks = await _deckRepository.getAllDecks();
    if (!mounted) return;

    // 过滤出可手动添加的单词本：排除默认、收藏、扩展
    final addableDecks = decks.where((deck) {
      if (deck.isDefault) return false;
      if (deck.name == '收藏单词本') return false;
      if (deck.name == '扩展单词本') return false;
      return true;
    }).toList();

    if (addableDecks.isEmpty) {
      // 自动创建「我的单词本」并直接添加
      final newDeck = await _deckRepository.getOrCreateDefaultUserDeck();
      if (!mounted) return;
      await _addWordToDeck(newDeck);
      if (mounted) {
        _showTip('已自动创建「我的单词本」并添加');
      }
      return;
    }

    showCustomActionSheet<void>(
      context: context,
      title: '将「${widget.entry.word}」添加到',
      message: '选择一个单词本',
      actions: addableDecks.map((deck) {
        return CustomActionSheetAction(
          onPressed: () async {
            Navigator.pop(context);
            await _addWordToDeck(deck);
          },
          child: Text(
            deck.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
    );
  }

  /// 添加单词到单词本
  Future<void> _addWordToDeck(DeckModel deck) async {
    try {
      final deckNotifier = ref.read(deckListProvider.notifier);

      // 先检查是否已存在
      final existing = await _wordRepository.getWordsByDeckId(deck.id);
      final isDuplicate = existing.any(
        (w) => w.term.toLowerCase() == widget.entry.word.toLowerCase(),
      );
      if (isDuplicate) {
        if (mounted) _showTip('该单词本中已存在「${widget.entry.word}」');
        return;
      }

      // 创建单词
      final wordId = await _wordRepository.createWord(
        deckId: deck.id,
        term: widget.entry.word,
        phonetic: widget.entry.phonetic,
        phoneticUs: widget.entry.phoneticUs,
        definition: (widget.entry.translation?.isNotEmpty == true)
            ? widget.entry.translation!
            : (widget.entry.definition?.isNotEmpty == true)
                ? widget.entry.definition!
                : '',
        source: 1, // 从词典导入
      );

      if (wordId <= 0) {
        if (mounted) _showTip('添加失败，请重试');
        return;
      }

      // 创建复习记录
      await _reviewRepository.createReview(wordId);

      // 更新单词本数量
      await _deckRepository.updateWordCount(deck.id);

      if (mounted) {
        final displayName = deck.isDefault
            ? (AppLocalizations.of(context)?.defaultDeck ?? deck.name)
            : deck.name;
        _showTip('已添加到「$displayName」');
        deckNotifier.loadDecks();
      }
    } catch (e, stackTrace) {
      AppLogger.e('添加单词失败', error: e, stackTrace: stackTrace);
      if (mounted) _showTip('添加失败，请重试');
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

  void _showCopyTip(BuildContext context, String message) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => Positioned(
        bottom: MediaQuery.of(context).padding.bottom + 10,
        left: 10,
        right: 10,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF323232),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    Future.delayed(const Duration(seconds: 1), () => entry.remove());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final entry = widget.entry;

    final definition = (entry.translation?.isNotEmpty == true)
        ? entry.translation!
        : (entry.definition?.isNotEmpty == true)
            ? entry.definition!
            : '';
    final hasExample = entry.example?.isNotEmpty == true;

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 72, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              // 单词 + 发音按钮
              _buildWordHeader(theme, isLight),

            const SizedBox(height: 24),

            // 释义
            if (definition.isNotEmpty) ...[
              _buildSectionTitle('释义', theme, isLight),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  definition.replaceAll(r'\n', '\n'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                    color: isLight
                        ? AppTheme.lightTextPrimary
                        : AppTheme.darkTextPrimary,
                  ),
                ),
              ),
            ],

            // 例句
            if (hasExample) ...[
              const SizedBox(height: 16),
              _buildSectionTitle('例句', theme, isLight),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            entry.example!.replaceAll(r'\n', '\n'),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.5,
                              color: isLight
                                  ? AppTheme.lightTextPrimary
                                  : AppTheme.darkTextPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: _onSpeakExample,
                          child: Icon(
                            CupertinoIcons.speaker_2_fill,
                            size: 16,
                            color: isLight
                                ? AppTheme.lightTextSecondary
                                : AppTheme.darkTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],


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
                      // 标题绝对居中
                      Text(
                        '单词详情',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: isLight
                              ? AppTheme.lightTextSecondary
                              : AppTheme.darkTextSecondary,
                        ),
                      ),
                      // 返回按钮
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
                      // 加入单词本按钮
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
                            onPressed: _showAddToDeckDialog,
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

  /// 单词标题栏（单词 + 音标 + 发音按钮 + 难度等级）
  Widget _buildWordHeader(ThemeData theme, bool isLight) {
    final uk = widget.entry.phonetic;
    final us = widget.entry.phoneticUs;
    final cefrLevel = widget.entry.cefrLevel;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 单词 + 难度等级
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () async {
                  await Clipboard.setData(
                    ClipboardData(text: widget.entry.word),
                  );
                  if (mounted) {
                    _showCopyTip(context, '已复制「${widget.entry.word}」');
                  }
                },
                child: Text(
                  widget.entry.word,
                  style: theme.textTheme.displayMedium,
                ),
              ),
              if (cefrLevel != null && cefrLevel.isNotEmpty) ...[
                const SizedBox(width: 10),
                _buildCefrTag(cefrLevel, theme),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // 音标 + 发音按钮
          _buildPhoneticSection(theme, uk, us),
        ],
      ),
    );
  }

  Widget _buildPhoneticSection(ThemeData theme, String? uk, String? us) {
    switch (_ttsVoice) {
      case 'uk':
        return _buildPhoneticRow('UK', uk, theme, voice: 'uk');
      case 'us':
        return _buildPhoneticRow('US', us ?? uk, theme, voice: 'us');
      case 'both':
      default:
        final ukDisplay = (uk != null && uk.isNotEmpty) ? uk : us;
        return Column(
          children: [
            _buildPhoneticRow('US', us ?? uk, theme, voice: 'us'),
            const SizedBox(height: 8),
            _buildPhoneticRow('UK', ukDisplay, theme, voice: 'uk'),
          ],
        );
    }
  }

  /// CEFR 难度等级标签
  Widget _buildCefrTag(String level, ThemeData theme) {
    final displayLevel = level.toUpperCase();
    final first = displayLevel.isNotEmpty ? displayLevel[0] : '';
    final color = switch (first) {
      'A' => const Color(0xFF34C759),
      'B' => const Color(0xFFFF9500),
      'C' => const Color(0xFFFF3B30),
      _ => const Color(0xFF34C759),
    };
    return Transform.translate(
      offset: const Offset(0, 3),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          displayLevel,
          style: theme.textTheme.labelSmall?.copyWith(
            color: color,
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneticRow(
    String label,
    String? phonetic,
    ThemeData theme, {
    String? voice,
  }) {
    if (phonetic == null || phonetic.isEmpty) {
      return const SizedBox.shrink();
    }

    final isPlayingThis = voice != null && _playingVoice == voice;
    final isPrimary = switch (_ttsVoice) {
      'us' => label == 'US',
      'uk' => label == 'UK',
      'both' => label == 'US',
      _ => label == 'US',
    };

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          height: 34,
          alignment: Alignment.center,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: isPrimary
                  ? theme.colorScheme.primary.withOpacity(0.12)
                  : theme.colorScheme.primary.withOpacity(0.06),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                color: isPrimary
                    ? theme.colorScheme.primary
                    : theme.colorScheme.primary.withOpacity(0.5),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          height: 34,
          child: Center(
            child: Transform.translate(
              offset: const Offset(0, -2),
              child: Text(
                formatPhonetic(phonetic, ref.watch(phoneticDisplayProvider)),
                style: TextStyle(
                  fontSize: 18,
                  color: isPrimary
                      ? theme.colorScheme.primary
                      : theme.colorScheme.primary.withOpacity(0.5),
                ),
              ),
            ),
          ),
        ),
        if (voice != null) ...[
          const SizedBox(width: 16),
          GestureDetector(
            onTap: () => _onSpeak(voice),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isPlayingThis
                    ? theme.colorScheme.primary.withOpacity(0.2)
                    : theme.colorScheme.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isPlayingThis
                    ? CupertinoIcons.volume_up
                    : CupertinoIcons.speaker_2_fill,
                size: 18,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// 小节标题
  Widget _buildSectionTitle(String title, ThemeData theme, bool isLight) {
    return Text(
      title,
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: isLight
            ? AppTheme.lightTextPrimary
            : AppTheme.darkTextPrimary,
      ),
    );
  }
}
