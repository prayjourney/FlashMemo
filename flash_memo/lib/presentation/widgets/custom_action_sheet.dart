import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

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
    final isLight = theme.brightness == Brightness.light;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isLight ? const Color(0xFFF2F2F7) : const Color(0xFF1C1C1E),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 顶部拖动指示条（iOS 风格：36×5pt，20% 透明度）
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                color: isLight
                    ? const Color(0xFF000000).withOpacity(0.20)
                    : const Color(0xFFFFFFFF).withOpacity(0.20),
                borderRadius: BorderRadius.circular(2.5),
              ),
            ),
            const SizedBox(height: 12),
            // 标题区域（iOS 风格：小号、常规字重、浅灰色）
            if (title != null || message != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(
                  children: [
                    if (title != null)
                      Text(
                        title!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w400,
                          color: isLight ? Colors.black54 : Colors.white60,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    if (message != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        message!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w400,
                          color: isLight ? Colors.black38 : Colors.white38,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            // 选项列表（圆角卡片）
            if (actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isLight ? Colors.white : const Color(0xFF2C2C2E),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: _buildActions(actions, isLight),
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
                  decoration: BoxDecoration(
                    color: isLight ? Colors.white : const Color(0xFF2C2C2E),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: cancelButton,
                ),
              ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildActions(List<Widget> actions, bool isLight) {
    final result = <Widget>[];
    for (var i = 0; i < actions.length; i++) {
      result.add(actions[i]);
      if (i < actions.length - 1) {
        result.add(
          Divider(
            height: 1,
            indent: 16,
            endIndent: 16,
            color: isLight
                ? const Color(0xFFC6C6C8)
                : const Color(0xFF38383A),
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
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(vertical: 16),
      onPressed: onPressed,
      child: DefaultTextStyle(
        style: theme.textTheme.bodyLarge?.copyWith(
              fontSize: 17,
              color: isDestructive
                  ? const Color(0xFFFF3B30)
                  : theme.colorScheme.primary,
              fontWeight: FontWeight.w400,
            ) ??
            const TextStyle(),
        child: child,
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
