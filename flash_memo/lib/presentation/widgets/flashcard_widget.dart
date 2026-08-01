import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/animation_config_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/word_model.dart';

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
    this.ttsVoice = 'both',
  });

  @override
  ConsumerState<FlashcardWidget> createState() => _FlashcardWidgetState();
}

class _FlashcardWidgetState extends ConsumerState<FlashcardWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;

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
                ? _buildFront(theme, isLight)
                : Transform(
                    transform: Matrix4.identity()..rotateY(3.14159),
                    alignment: Alignment.center,
                    child: _buildBack(theme, isLight),
                  ),
          );
        },
      ),
    );
  }

  /// 卡片正面：单词 + 音标
  Widget _buildFront(ThemeData theme, bool isLight) {
    return Container(
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(20),
        border: isLight
            ? Border.all(
                color: AppTheme.lightTextSecondary.withOpacity(0.1),
                width: 0.5,
              )
            : Border.all(
                color: Colors.white.withOpacity(0.06),
                width: 0.5,
              ),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              widget.word.term,
              style: theme.textTheme.displayMedium?.copyWith(
                fontSize: 36,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (widget.word.phonetic != null &&
                widget.word.phonetic!.isNotEmpty)
              _buildPhoneticRow(theme),
            const SizedBox(height: 32),
            Text(
              '点击翻转查看释义',
              style: theme.textTheme.bodySmall?.copyWith(
                color: isLight
                    ? AppTheme.lightTextSecondary
                    : AppTheme.darkTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 卡片背面：释义 + 例句
  Widget _buildBack(ThemeData theme, bool isLight) {
    return Container(
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(20),
        border: isLight
            ? Border.all(
                color: AppTheme.lightTextSecondary.withOpacity(0.1),
                width: 0.5,
              )
            : Border.all(
                color: Colors.white.withOpacity(0.06),
                width: 0.5,
              ),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  widget.word.term,
                  style: theme.textTheme.headlineLarge?.copyWith(
                    color: isLight
                        ? AppTheme.lightTextSecondary
                        : AppTheme.darkTextSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (widget.onToggleStar != null) ...[
                  const SizedBox(width: 12),
                  IconButton(
                    icon: Icon(
                      widget.word.isStarred
                          ? CupertinoIcons.star_fill
                          : CupertinoIcons.star,
                      color: widget.word.isStarred
                          ? const Color(0xFFFF9500)
                          : (isLight
                              ? AppTheme.lightTextSecondary
                              : AppTheme.darkTextSecondary),
                    ),
                    onPressed: widget.onToggleStar,
                    tooltip: widget.word.isStarred ? '取消星标' : '标星',
                  ),
                ],
              ],
            ),
            // CEFR 等级标签 + 原有标签和复习难度
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // CEFR 标签
                  _buildCefrTag(widget.word.wordDifficulty),
                  if (widget.word.tag != null && widget.word.tag!.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF007AFF).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        widget.word.tag!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF007AFF),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  if (widget.word.difficulty > 0) ...[
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        widget.word.difficulty,
                        (_) => const Icon(
                          CupertinoIcons.star_fill,
                          size: 14,
                          color: Color(0xFFFF9500),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            // 根据难度等级显示对应释义
            Text(
              _getDefinitionByLevel(),
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: 20,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
            if (_getExampleByLevel() != null) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      _getExampleByLevel()!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (widget.onSpeakExample != null) ...[
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: widget.onSpeakExample,
                        borderRadius: BorderRadius.circular(20),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.speaker_2_fill,
                                size: 14,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '朗读例句',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            // 笔记
            if (widget.word.note != null && widget.word.note!.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF9500).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFFF9500).withOpacity(0.2),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      CupertinoIcons.doc_text,
                      size: 16,
                      color: Color(0xFFFF9500),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.word.note!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 14,
                          height: 1.5,
                          color: isLight
                              ? AppTheme.lightTextPrimary
                              : AppTheme.darkTextPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              '点击翻回正面',
              style: theme.textTheme.bodySmall?.copyWith(
                color: isLight
                    ? AppTheme.lightTextSecondary
                    : AppTheme.darkTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 根据难度等级获取释义
  String _getDefinitionByLevel() {
    final easy = widget.word.definitionEasy;
    final hard = widget.word.definitionHard;
    return switch (widget.difficultyLevel) {
      1 => (easy != null && easy.isNotEmpty) ? easy : widget.word.definition,
      2 => widget.word.definition,
      3 => (hard != null && hard.isNotEmpty) ? hard : widget.word.definition,
      _ => widget.word.definition,
    };
  }

  /// 根据难度等级获取例句
  String? _getExampleByLevel() {
    final easy = widget.word.exampleEasy;
    final hard = widget.word.exampleHard;
    final sentence = widget.word.exampleSentence;
    final example = switch (widget.difficultyLevel) {
      1 => (easy != null && easy.isNotEmpty) ? easy : sentence,
      2 => sentence,
      3 => (hard != null && hard.isNotEmpty) ? hard : sentence,
      _ => sentence,
    };
    // 空字符串视为无例句
    if (example == null || example.isEmpty) return null;
    return example;
  }

  /// CEFR 等级标签
  Widget _buildCefrTag(int level) {
    final (label, color) = switch (level) {
      1 => ('A1', const Color(0xFF34C759)),
      2 => ('A2', const Color(0xFF34C759)),
      3 => ('B1', const Color(0xFFFF9500)),
      4 => ('B2', const Color(0xFFFF9500)),
      5 => ('C1', const Color(0xFFFF3B30)),
      6 => ('C2', const Color(0xFFFF3B30)),
      _ => ('A1', const Color(0xFF34C759)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _buildPhoneticRow(ThemeData theme) {
    final uk = widget.word.phonetic;
    final us = widget.word.phoneticUs;

    // 根据 TTS 语音配置决定显示内容
    switch (widget.ttsVoice) {
      case 'uk':
        return _buildPhoneticItem('UK', uk, theme, isPrimary: true);
      case 'us':
        return _buildPhoneticItem('US', us ?? uk, theme, isPrimary: true);
      case 'both':
      default:
        final usDisplay = (us != null && us.isNotEmpty) ? us : uk;
        return Column(
          children: [
            _buildPhoneticItem('UK', uk, theme, isPrimary: true),
            const SizedBox(height: 6),
            _buildPhoneticItem('US', usDisplay, theme, isPrimary: false),
          ],
        );
    }
  }

  Widget _buildPhoneticItem(
    String label,
    String? phonetic,
    ThemeData theme, {
    required bool isPrimary,
  }) {
    if (phonetic == null || phonetic.isEmpty) return const SizedBox.shrink();

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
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
              fontSize: isPrimary ? 12 : 11,
              fontWeight: FontWeight.w600,
              color: isPrimary
                  ? theme.colorScheme.primary
                  : theme.colorScheme.primary.withOpacity(0.7),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          phonetic,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: isPrimary
                ? theme.colorScheme.primary
                : theme.colorScheme.primary.withOpacity(0.7),
            fontSize: isPrimary ? 20 : 16,
          ),
        ),
        if (widget.onSpeak != null && isPrimary)
          IconButton(
            icon: const Icon(CupertinoIcons.speaker_2_fill, size: 20),
            color: theme.colorScheme.primary,
            onPressed: widget.onSpeak,
          ),
      ],
    );
  }
}
