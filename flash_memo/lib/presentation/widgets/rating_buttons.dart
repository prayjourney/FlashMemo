import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// 答案评级按钮组
/// 4 档评级：完全不会 / 模糊 / 记得 / 完美掌握
/// 对应 SM-2 quality: 1 / 2 / 4 / 5
class RatingButtons extends StatelessWidget {
  final bool isVisible;
  final ValueChanged<String>? onRating;

  const RatingButtons({
    super.key,
    this.isVisible = false,
    this.onRating,
  });

  static const List<Map<String, dynamic>> _ratings = [
    {
      'key': 'again',
      'label': '完全不会',
      'quality': 1,
      'color': Color(0xFFFF3B30), // 红色
    },
    {
      'key': 'hard',
      'label': '模糊',
      'quality': 2,
      'color': Color(0xFFFF9500), // 橙色
    },
    {
      'key': 'good',
      'label': '记得',
      'quality': 4,
      'color': Color(0xFF34C759), // 绿色
    },
    {
      'key': 'easy',
      'label': '完美',
      'quality': 5,
      'color': Color(0xFF007AFF), // 蓝色
    },
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;

    return AnimatedOpacity(
      opacity: isVisible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 200),
      child: IgnorePointer(
        ignoring: !isVisible,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isLight
                ? AppTheme.lightSurface
                : AppTheme.darkSurface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            child: Row(
              children: _ratings.map((rating) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _RatingButton(
                      label: rating['label'] as String,
                      color: rating['color'] as Color,
                      onTap: () => onRating?.call(rating['key'] as String),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}

/// 单个评级按钮
class _RatingButton extends StatefulWidget {
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _RatingButton({
    required this.label,
    required this.color,
    this.onTap,
  });

  @override
  State<_RatingButton> createState() => _RatingButtonState();
}

class _RatingButtonState extends State<_RatingButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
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
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: widget.color.withOpacity(isLight ? 0.1 : 0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: widget.color.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: widget.color,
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
