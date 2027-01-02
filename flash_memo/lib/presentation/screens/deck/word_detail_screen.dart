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
import '../../../core/utils/deck_display.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/custom_action_sheet.dart';
import '../../../../l10n/app_text.dart';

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
      if (isFavoriteDeck(deck)) return false;
      if (isExtensionDeck(deck)) return false;
      return true;
    }).toList();

    if (addableDecks.isEmpty) {
      // 自动创建「我的单词本」并直接添加
      final newDeck = await _deckRepository.getOrCreateDefaultUserDeck();
      if (!mounted) return;
      await _addWordToDeck(newDeck);
      if (mounted) {
        _showTip(tr('已自动创建「我的单词本」并添加'));
      }
      return;
    }

    showCustomActionSheet<void>(
      context: context,
      title: tr('将「{word}」添加到', {'word': widget.entry.word}),
      message: tr('选择一个单词本'),
      actions: addableDecks.map((deck) {
        return CustomActionSheetAction(
          onPressed: () async {
            Navigator.pop(context);
            await _addWordToDeck(deck);
          },
          child: Text(
            deckDisplayName(deck),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('取消')),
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
        if (mounted) _showTip(tr('该单词本中已存在「{word}」', {'word': widget.entry.word}));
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
        if (mounted) _showTip(tr('添加失败，请重试'));
        return;
      }

      // 创建复习记录
      await _reviewRepository.createReview(wordId);

      // 更新单词本数量
      await _deckRepository.updateWordCount(deck.id);

      if (mounted) {
        final displayName = deckDisplayName(deck);
        _showTip(tr('已添加到「{deck}」', {'deck': displayName}));
        deckNotifier.loadDecks();
      }
    } catch (e, stackTrace) {
      AppLogger.e('添加单词失败', error: e, stackTrace: stackTrace);
      if (mounted) _showTip(tr('添加失败，请重试'));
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
        bottom: MediaQuery.of(context).padding.bottom + 16,
        left: 24,
        right: 24,
        child: Material(
          color: Colors.transparent,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF323232),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                message,
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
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
    final entry = widget.entry;

    final definition = (entry.translation?.isNotEmpty == true)
        ? entry.translation!
        : (entry.definition?.isNotEmpty == true)
            ? entry.definition!
            : '';
    final hasExample = entry.example?.isNotEmpty == true;

    return AppSubPageScaffold(
      title: tr('单词详情'),
      trailing: AppCircleButton(
        icon: CupertinoIcons.add,
        onTap: _showAddToDeckDialog,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 单词 + 发音
            _buildWordHeader(theme),

            // 释义
            if (definition.isNotEmpty) ...[
              AppSectionHeader(tr('释义')),
              AppCard(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    definition.replaceAll(r'\n', '\n'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      height: 1.5,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                ),
              ),
            ],

            // 例句
            if (hasExample) ...[
              AppSectionHeader(tr('例句')),
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        entry.example!.replaceAll(r'\n', '\n'),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.5,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _onSpeakExample,
                      child: Icon(
                        CupertinoIcons.speaker_2_fill,
                        size: 16,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 单词标题栏（单词 + 音标 + 发音按钮 + 难度等级）
  /// 与下方释义区统一左对齐，避免居中大词造成视觉割裂
  Widget _buildWordHeader(ThemeData theme) {
    final uk = widget.entry.phonetic;
    final us = widget.entry.phoneticUs;
    final cefrLevel = widget.entry.cefrLevel;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 单词 + 难度等级
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: GestureDetector(
                  onTap: () async {
                    await Clipboard.setData(
                      ClipboardData(text: widget.entry.word),
                    );
                    if (mounted) {
                      _showCopyTip(context, tr('已复制「{text}」', {'text': widget.entry.word}));
                    }
                  },
                  child: Text(
                    widget.entry.word,
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (cefrLevel != null && cefrLevel.isNotEmpty) ...[
                const SizedBox(width: 8),
                _buildCefrTag(cefrLevel, theme),
              ],
            ],
          ),
          // 音标 + 发音按钮（无音标时仍显示发音入口）
          if (_hasPhoneticContent(uk, us)) ...[
            const SizedBox(height: 14),
            _buildPhoneticSection(theme, uk, us),
          ],
        ],
      ),
    );
  }

  bool _hasPhoneticContent(String? uk, String? us) {
    final hasUk = uk != null && uk.isNotEmpty;
    final hasUs = us != null && us.isNotEmpty;
    return hasUk || hasUs || _ttsVoice == 'uk' || _ttsVoice == 'us' || _ttsVoice == 'both';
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
      'A' => AppTheme.green,
      'B' => AppTheme.orange,
      'C' => AppTheme.red,
      _ => AppTheme.green,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Text(
        displayLevel,
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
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
    final hasPhonetic = phonetic != null && phonetic.isNotEmpty;
    if (!hasPhonetic && voice == null) {
      return const SizedBox.shrink();
    }

    final isPlayingThis = voice != null && _playingVoice == voice;
    final isPrimary = switch (_ttsVoice) {
      'us' => label == 'US',
      'uk' => label == 'UK',
      'both' => label == 'US',
      _ => label == 'US',
    };
    final accent = isPrimary
        ? theme.colorScheme.primary
        : theme.colorScheme.primary.withValues(alpha: 0.5);

    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          height: 26,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: isPrimary
                ? theme.colorScheme.primary.withValues(alpha: 0.12)
                : theme.colorScheme.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(AppRadius.xs),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: accent,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            hasPhonetic
                ? formatPhonetic(phonetic, ref.watch(phoneticDisplayProvider))
                : tr('点击朗读'),
            style: TextStyle(
              fontSize: 15,
              color: hasPhonetic ? accent : AppTheme.textTertiary(context),
            ),
          ),
        ),
        if (voice != null) ...[
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _onSpeak(voice),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isPlayingThis
                    ? theme.colorScheme.primary.withValues(alpha: 0.2)
                    : theme.colorScheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isPlayingThis
                    ? CupertinoIcons.volume_up
                    : CupertinoIcons.speaker_2_fill,
                size: 15,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
