import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/animation_config_provider.dart';
import '../../core/theme/app_theme.dart';
import 'app_ui.dart';
import '../../../l10n/app_text.dart';

/// 答案评级按钮组
/// 4 档评级：完全不会 / 模糊 / 记得 / 完美掌握
/// 对应 SM-2 quality: 1 / 2 / 4 / 5
class RatingButtons extends ConsumerWidget {
  final bool isVisible;
  final bool isEnabled;
  final ValueChanged<String>? onRating;

  const RatingButtons({
    super.key,
    this.isVisible = false,
    this.isEnabled = true,
    this.onRating,
  });

  List<Map<String, dynamic>> get _ratings => [
    {
      'key': 'again',
      'label': tr('完全不会'),
      'quality': 1,
      'color': AppTheme.red,
    },
    {
      'key': 'hard',
      'label': tr('模糊'),
      'quality': 2,
      'color': AppTheme.orange,
    },
    {
      'key': 'good',
      'label': tr('记得'),
      'quality': 4,
      'color': AppTheme.green,
    },
    {
      'key': 'easy',
      'label': tr('完美'),
      'quality': 5,
      'color': AppTheme.blue,
    },
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(animationConfigProvider).config;

    return AnimatedOpacity(
      opacity: isVisible ? 1.0 : 0.0,
      duration: config.ratingFadeDuration,
      child: IgnorePointer(
        ignoring: !isVisible || !isEnabled,
        child: AppCard(
          padding: const EdgeInsets.all(8),
          radius: AppRadius.lg,
          shadow: false,
          child: SafeArea(
            child: Row(
              children: _ratings.asMap().entries.expand<Widget>((entry) {
                final rating = entry.value;
                final isLast = entry.key == _ratings.length - 1;
                final button = _RatingButton(
                  label: rating['label'] as String,
                  color: rating['color'] as Color,
                  isEnabled: isEnabled,
                  onTap: () => onRating?.call(rating['key'] as String),
                );
                // Expanded 必须是 Row 的直接子元素，AnimatedOpacity 包裹在内部
                final buttonWidget = Expanded(
                  child: (config.isFancy && isVisible)
                    ? AnimatedOpacity(
                        opacity: isVisible ? 1.0 : 0.0,
                        duration: config.ratingFadeDuration,
                        curve: config.ratingPressCurve,
                        child: button,
                      )
                    : button,
                );
                final children = <Widget>[buttonWidget];
                if (!isLast) {
                  children.add(const SizedBox(width: 8));
                }
                return children;
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}

/// 单个评级按钮
class _RatingButton extends ConsumerStatefulWidget {
  final String label;
  final Color color;
  final bool isEnabled;
  final VoidCallback? onTap;

  const _RatingButton({
    required this.label,
    required this.color,
    this.isEnabled = true,
    this.onTap,
  });

  @override
  ConsumerState<_RatingButton> createState() => _RatingButtonState();
}

class _RatingButtonState extends ConsumerState<_RatingButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    final config = ref.read(animationConfigProvider).config;
    _controller = AnimationController(
      duration: config.ratingPressDuration,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: config.ratingPressScale,
    ).animate(
      CurvedAnimation(parent: _controller, curve: config.ratingPressCurve),
    );
  }

  @override
  void didUpdateWidget(covariant _RatingButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 同步动画配置变化
    final config = ref.read(animationConfigProvider).config;
    if (_controller.duration != config.ratingPressDuration) {
      _controller.duration = config.ratingPressDuration;
      _scaleAnimation = Tween<double>(
        begin: 1.0,
        end: config.ratingPressScale,
      ).animate(
        CurvedAnimation(parent: _controller, curve: config.ratingPressCurve),
      );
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
    final isLight = AppTheme.isLight(context);
    final disabledFg = isLight
        ? AppTheme.textTertiary(context)
        : Colors.white.withValues(alpha: 0.3);

    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap?.call();
      },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: widget.isEnabled
                ? widget.color.withValues(alpha: isLight ? 0.1 : 0.18)
                : AppTheme.fill(context),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: widget.isEnabled
                  ? widget.color.withValues(alpha: 0.28)
                  : AppTheme.hairline(context),
              width: 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: widget.isEnabled ? widget.color : disabledFg,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
