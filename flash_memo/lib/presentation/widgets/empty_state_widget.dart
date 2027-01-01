import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// 精致空状态引导组件
/// 用于列表为空、无数据、任务完成等场景
/// 提供图标容器、标题、描述和可选操作按钮
class EmptyStateWidget extends StatefulWidget {
  final IconData icon;
  final String title;
  final String? description;
  final Widget? action;
  final Color? iconColor;
  final double iconSize;
  final bool animate;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.action,
    this.iconColor,
    this.iconSize = 38,
    this.animate = true,
  });

  @override
  State<EmptyStateWidget> createState() => _EmptyStateWidgetState();
}

class _EmptyStateWidgetState extends State<EmptyStateWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _floatAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    _floatAnimation = Tween<double>(
      begin: 0,
      end: -5,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );
    if (widget.animate) {
      _controller.repeat(reverse: true);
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
    final color = widget.iconColor ?? theme.colorScheme.primary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _floatAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _floatAnimation.value),
                  child: child,
                );
              },
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isLight ? 0.10 : 0.16),
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Icon(
                  widget.icon,
                  size: widget.iconSize,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              widget.title,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: AppTheme.textPrimary(context),
                height: 1.35,
              ),
              textAlign: TextAlign.center,
            ),
            if (widget.description != null) ...[
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Text(
                  widget.description!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary(context),
                    fontSize: 14,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            if (widget.action != null) ...[
              const SizedBox(height: 22),
              widget.action!,
            ],
          ],
        ),
      ),
    );
  }
}
