import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/phonetic_display_provider.dart';
import '../../core/theme/animation_config_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/word_model.dart';
import '../../domain/services/tts_service.dart';
import 'app_ui.dart';
import '../../../l10n/app_text.dart';

/// 闪卡组件
/// 支持 3D 翻转动画，正面显示单词+音标，背面显示释义+例句
class FlashcardWidget extends ConsumerStatefulWidget {
  final WordModel word;
  final int difficultyLevel; // 1=初级, 2=中级, 3=高级
  final bool isFlipped;
  final VoidCallback onFlip;
  final VoidCallback? onSpeak;
  final VoidCallback? onSpeakExample;
  final VoidCallback? onToggleStar;
  final String ttsVoice; // uk / us / both

  const FlashcardWidget({
    super.key,
    required this.word,
    this.difficultyLevel = 1,
    required this.isFlipped,
    required this.onFlip,
    this.onSpeak,
    this.onSpeakExample,
    this.onToggleStar,
    this.ttsVoice = 'us',
  });

  @override
  ConsumerState<FlashcardWidget> createState() => _FlashcardWidgetState();
}

class _FlashcardWidgetState extends ConsumerState<FlashcardWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  String? _playingVoice;

  @override
  void initState() {
    super.initState();
    final config = ref.read(animationConfigProvider).config;
    _controller = AnimationController(
      duration: config.cardFlipDuration,
      vsync: this,
    );
    _animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: config.cardFlipCurve),
    );
  }

  @override
  void didUpdateWidget(covariant FlashcardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 同步动画配置变化
    final config = ref.read(animationConfigProvider).config;
    if (_controller.duration != config.cardFlipDuration) {
      _controller.duration = config.cardFlipDuration;
      _animation = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _controller, curve: config.cardFlipCurve),
      );
    }
    if (widget.isFlipped != oldWidget.isFlipped) {
      if (widget.isFlipped) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onSpeak(String voice) async {
    if (_playingVoice != null) return;
    setState(() => _playingVoice = voice);
    await TtsService.instance.speak(
      widget.word.term,
      overrideVoice: voice,
    );
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() => _playingVoice = null);
  }

  void _copyWord() {
    Clipboard.setData(ClipboardData(text: widget.word.term));
    _showCopyTip(context, tr('已复制「{text}」', {'text': widget.word.term}));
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
    return GestureDetector(
      onTap: widget.onFlip,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          final angle = _animation.value * 3.14159;
          final isFrontVisible = _animation.value < 0.5;

          return Transform(
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            alignment: Alignment.center,
            child: isFrontVisible
                ? _buildFront(context)
                : Transform(
                    transform: Matrix4.identity()..rotateY(3.14159),
                    alignment: Alignment.center,
                    child: _buildBack(context),
                  ),
          );
        },
      ),
    );
  }

  /// 卡片正面：单词 + 音标
  Widget _buildFront(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      radius: AppRadius.xl,
      padding: EdgeInsets.zero,
      shadow: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const Spacer(),
            GestureDetector(
              onTap: _copyWord,
              child: Text(
                widget.word.term,
                style: theme.textTheme.displayMedium,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            if (widget.word.phonetic != null &&
                widget.word.phonetic!.isNotEmpty)
              _buildPhoneticRow(theme),
            const Spacer(),
            Text(
              tr('点击翻转卡片查看释义'),
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 14,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 卡片背面：释义 + 例句 + 笔记
  Widget _buildBack(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = AppTheme.textSecondary(context);
    final hasTag = widget.word.tag != null && widget.word.tag!.isNotEmpty;

    return AppCard(
      radius: AppRadius.xl,
      padding: EdgeInsets.zero,
      shadow: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                scrollbars: false,
              ),
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (widget.onToggleStar != null) ...[
                            IconButton(
                              icon: Icon(
                                widget.word.isStarred
                                    ? CupertinoIcons.star_fill
                                    : CupertinoIcons.star,
                                color: widget.word.isStarred
                                    ? AppTheme.orange
                                    : secondary,
                              ),
                              onPressed: widget.onToggleStar,
                              tooltip: widget.word.isStarred ? tr('取消星标') : tr('标星'),
                            ),
                            const SizedBox(width: 12),
                          ],
                          GestureDetector(
                            onTap: _copyWord,
                            child: Text(
                              widget.word.term,
                              style: theme.textTheme.headlineLarge?.copyWith(
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary(context),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 48,
                            child: Center(
                              child: Transform.translate(
                                offset: const Offset(0, 2),
                                child:
                                    _buildCefrTag(widget.word.wordDifficulty),
                              ),
                            ),
                          ),
                        ],
                      ),
                      // 标签和复习难度
                      if (hasTag || widget.word.difficulty > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (hasTag) ...[
                                AppChip(
                                  label: widget.word.tag!,
                                  color: AppTheme.blue,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                ),
                              ],
                              if (hasTag && widget.word.difficulty > 0)
                                const SizedBox(width: 8),
                              if (widget.word.difficulty > 0) ...[
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(
                                    widget.word.difficulty,
                                    (_) => const Icon(
                                      CupertinoIcons.star_fill,
                                      size: 14,
                                      color: AppTheme.orange,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),
                      // 释义（辅助信息，字号与字重均明显低于单词）
                      Text(
                        _getDefinition(),
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w400,
                          color: AppTheme.textPrimary(context),
                          height: 1.6,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (_getExample() != null) ...[
                        const SizedBox(height: 18),
                        _buildExampleSection(context),
                      ],
                      // 笔记
                      if (widget.word.note != null &&
                          widget.word.note!.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _buildNoteSection(context),
                      ],
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// 获取释义（将转义换行符替换为真实换行）
  String _getDefinition() {
    return widget.word.definition.replaceAll(r'\n', '\n');
  }

  /// 获取例句（将转义换行符替换为真实换行）
  String? _getExample() {
    final sentence = widget.word.exampleSentence;
    if (sentence == null || sentence.isEmpty) return null;
    return sentence.replaceAll(r'\n', '\n');
  }

  /// 拆分例句为英文和中文（按换行符分割）
  (String, String?) _splitExample(String example) {
    final lines = example.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.length >= 2) {
      return (lines.first.trim(), lines.skip(1).join('\n').trim());
    }
    return (example.trim(), null);
  }

  /// 例句区域：上下细线分隔，朗读按钮为圆形 icon
  Widget _buildExampleSection(BuildContext context) {
    final theme = Theme.of(context);
    final example = _getExample()!;
    final (english, chinese) = _splitExample(example);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppHairline(),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      english,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (chinese != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        chinese,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary(context),
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (widget.onSpeakExample != null)
                GestureDetector(
                  onTap: widget.onSpeakExample,
                  child: Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      CupertinoIcons.speaker_2_fill,
                      size: 13,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const AppHairline(),
      ],
    );
  }

  /// 笔记区域：浅橙底 + 文档图标
  Widget _buildNoteSection(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = AppTheme.isLight(context);
    return AppCard(
      color: AppTheme.orange.withValues(alpha: isLight ? 0.08 : 0.16),
      bordered: false,
      shadow: false,
      radius: AppRadius.md,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            CupertinoIcons.doc_text,
            size: 16,
            color: AppTheme.orange,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.word.note!,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.5,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// CEFR 等级标签
  Widget _buildCefrTag(int level) {
    final (label, color) = switch (level) {
      1 => ('A1', AppTheme.green),
      2 => ('A2', AppTheme.green),
      3 => ('B1', AppTheme.orange),
      4 => ('B2', AppTheme.orange),
      5 => ('C1', AppTheme.red),
      6 => ('C2', AppTheme.red),
      _ => ('A1', AppTheme.green),
    };
    return AppChip(
      label: label,
      color: color,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    );
  }

  Widget _buildPhoneticRow(ThemeData theme) {
    final uk = widget.word.phonetic;
    final us = widget.word.phoneticUs;

    // 根据 TTS 语音配置决定显示内容和主次颜色
    switch (widget.ttsVoice) {
      case 'uk':
        return _buildPhoneticItem('UK', uk, theme, voice: 'uk', isPrimary: true);
      case 'us':
        return _buildPhoneticItem('US', us ?? uk, theme,
            voice: 'us', isPrimary: true);
      case 'both':
      default:
        final usDisplay = (us != null && us.isNotEmpty) ? us : uk;
        return Column(
          children: [
            _buildPhoneticItem('US', usDisplay, theme,
                voice: 'us', isPrimary: true),
            const SizedBox(height: 8),
            _buildPhoneticItem('UK', uk, theme, voice: 'uk', isPrimary: false),
          ],
        );
    }
  }

  Widget _buildPhoneticItem(
    String label,
    String? phonetic,
    ThemeData theme, {
    required String voice,
    required bool isPrimary,
  }) {
    if (phonetic == null || phonetic.isEmpty) return const SizedBox.shrink();

    final isPlayingThis = _playingVoice == voice;
    final useBracket = ref.watch(phoneticDisplayProvider);
    final displayPhonetic = formatPhonetic(phonetic, useBracket);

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
                  ? theme.colorScheme.primary.withValues(alpha: 0.12)
                  : theme.colorScheme.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(AppRadius.xs),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                color: isPrimary
                    ? theme.colorScheme.primary
                    : theme.colorScheme.primary.withValues(alpha: 0.5),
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
                displayPhonetic,
                style: TextStyle(
                  fontSize: 18,
                  color: isPrimary
                      ? theme.colorScheme.primary
                      : theme.colorScheme.primary.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        GestureDetector(
          onTap: () => _onSpeak(voice),
          child: Container(
            padding: const EdgeInsets.all(8),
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
              size: 18,
              color: isPrimary
                  ? theme.colorScheme.primary
                  : theme.colorScheme.primary.withValues(alpha: 0.5),
            ),
          ),
        ),
      ],
    );
  }
}
