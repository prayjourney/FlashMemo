import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// 全宽贴边的自定义底部操作弹窗（替代 CupertinoActionSheet）
class CustomActionSheet extends StatelessWidget {
  final String? title;
  final String? message;
  final List<Widget> actions;
  final Widget? cancelButton;

  const CustomActionSheet({
    super.key,
    this.title,
    this.message,
    required this.actions,
    this.cancelButton,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = AppTheme.isLight(context);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightBackground : AppTheme.darkSurface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 顶部拖动指示条
            Container(
              margin: const EdgeInsets.only(top: 10),
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                color: (isLight ? Colors.black : Colors.white)
                    .withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
            if (title != null || message != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                child: Column(
                  children: [
                    if (title != null)
                      Text(
                        title!,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 16,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    if (message != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        message!,
                        style: theme.textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              )
            else
              const SizedBox(height: 14),
            // 选项列表
            if (actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: AppTheme.surface(context),
                    borderRadius: BorderRadius.circular(AppRadius.md + 2),
                    border: Border.all(
                      color: AppTheme.hairline(context),
                      width: 0.5,
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: _buildActions(context, actions),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            // 取消按钮
            if (cancelButton != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: AppTheme.surface(context),
                    borderRadius: BorderRadius.circular(AppRadius.md + 2),
                    border: Border.all(
                      color: AppTheme.hairline(context),
                      width: 0.5,
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: cancelButton,
                  ),
                ),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildActions(BuildContext context, List<Widget> actions) {
    final result = <Widget>[];
    for (var i = 0; i < actions.length; i++) {
      result.add(actions[i]);
      if (i < actions.length - 1) {
        result.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 0.5,
              color: AppTheme.hairline(context),
            ),
          ),
        );
      }
    }
    return result;
  }
}

/// 选项按钮样式
class CustomActionSheetAction extends StatelessWidget {
  final VoidCallback onPressed;
  final Widget child;
  final bool isDestructive;

  const CustomActionSheetAction({
    super.key,
    required this.onPressed,
    required this.child,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isDestructive
        ? AppTheme.red
        : theme.colorScheme.primary;
    return InkWell(
      onTap: onPressed,
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: DefaultTextStyle(
            style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: color,
                ) ??
                TextStyle(color: color),
            textAlign: TextAlign.center,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

/// 辅助函数：显示全宽底部操作弹窗
Future<T?> showCustomActionSheet<T>({
  required BuildContext context,
  String? title,
  String? message,
  required List<Widget> actions,
  Widget? cancelButton,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: double.infinity),
    builder: (context) => CustomActionSheet(
      title: title,
      message: message,
      actions: actions,
      cancelButton: cancelButton,
    ),
  );
}
