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
    this.iconSize = 48,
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
      duration: const Duration(milliseconds: 2500),
    );
    _floatAnimation = Tween<double>(
      begin: 0,
      end: -6,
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
    final isLight = theme.brightness == Brightness.light;
    final color = widget.iconColor ?? theme.colorScheme.primary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 装饰性背景圆点
            _buildDecorations(color, isLight),
            const SizedBox(height: 24),
            // 图标容器（带动画）
            AnimatedBuilder(
              animation: _floatAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _floatAnimation.value),
                  child: child,
                );
              },
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: color.withOpacity(isLight ? 0.08 : 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  widget.icon,
                  size: widget.iconSize,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 24),
            // 标题
            Text(
              widget.title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: isLight
                    ? AppTheme.lightTextPrimary
                    : AppTheme.darkTextPrimary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            // 描述
            if (widget.description != null) ...[
              const SizedBox(height: 8),
              Text(
                widget.description!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isLight
                      ? AppTheme.lightTextSecondary
                      : AppTheme.darkTextSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            // 操作按钮
            if (widget.action != null) ...[
              const SizedBox(height: 24),
              widget.action!,
            ],
          ],
        ),
      ),
    );
  }

  /// 装饰性圆点背景
  Widget _buildDecorations(Color color, bool isLight) {
    return SizedBox(
      height: 40,
      width: 140,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 10,
            top: 0,
            child: _Dot(
              size: 8,
              color: color.withOpacity(isLight ? 0.12 : 0.18),
            ),
          ),
          Positioned(
            right: 20,
            top: 8,
            child: _Dot(
              size: 6,
              color: color.withOpacity(isLight ? 0.08 : 0.12),
            ),
          ),
          Positioned(
            left: 40,
            bottom: 0,
            child: _Dot(
              size: 5,
              color: color.withOpacity(isLight ? 0.1 : 0.14),
            ),
          ),
          Positioned(
            right: 5,
            bottom: 6,
            child: _Dot(
              size: 7,
              color: color.withOpacity(isLight ? 0.09 : 0.13),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final double size;
  final Color color;

  const _Dot({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}
