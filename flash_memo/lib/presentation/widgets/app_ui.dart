import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// ---------------------------------------------------------------------------
/// 全局 UI 组件库
/// 统一卡片的圆角、描边、投影、内边距与列表行结构；
/// 所有页面优先复用这里的组件，避免各页手写 BoxDecoration。
/// ---------------------------------------------------------------------------

/// 标准卡片
/// 明亮：白底 + 极轻描边 + 极轻投影；暗黑：表面色 + 轻描边
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? color;
  final double radius;
  final bool bordered;
  final bool shadow;
  final Color? borderColor;
  final double borderWidth;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.onLongPress,
    this.color,
    this.radius = AppRadius.lg,
    this.bordered = true,
    this.shadow = true,
    this.borderColor,
    this.borderWidth = 0.5,
  });

  @override
  Widget build(BuildContext context) {
    final bg = color ?? AppTheme.surface(context);
    final border = bordered
        ? Border.all(
            color: borderColor ?? AppTheme.hairline(context),
            width: borderWidth,
          )
        : null;
    final shade = shadow ? AppTheme.cardShadow(context) : const <BoxShadow>[];

    final Widget content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: onTap == null && onLongPress == null ? bg : null,
        borderRadius: BorderRadius.circular(radius),
        border: border,
        boxShadow: onTap == null && onLongPress == null ? shade : null,
      ),
      child: child,
    );

    if (onTap == null && onLongPress == null) {
      return Padding(padding: margin, child: content);
    }

    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: shade,
        ),
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                border: border,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// 分组标题（灰底小标题，替代彩色大标题）
class AppSectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const AppSectionHeader(
    this.title, {
    super.key,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(4, 20, 4, 8),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: AppTheme.textSecondary(context),
                letterSpacing: 0.2,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Tab 页大标题（左对齐大号标题 + 副标题 + 可选右侧挂件）
class AppPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const AppPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(4, 8, 4, 18),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: theme.textTheme.displayMedium?.copyWith(
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// 顶部导航栏（子页面统一使用）
/// 居中标题 + 左侧圆形返回键 + 右侧可选操作区
class AppTopBar extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final VoidCallback? onBack;
  final bool showBack;
  final bool divider;

  const AppTopBar({
    super.key,
    required this.title,
    this.trailing,
    this.onBack,
    this.showBack = true,
    this.divider = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.background(context),
        border: divider
            ? Border(
                bottom: BorderSide(
                  color: AppTheme.hairline(context),
                  width: 0.5,
                ),
              )
            : null,
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (showBack)
                Positioned(
                  left: 12,
                  child: AppCircleButton(
                    icon: CupertinoIcons.chevron_back,
                    onTap: onBack ?? () => Navigator.of(context).maybePop(),
                  ),
                ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: showBack ? 60 : 16,
                ),
                child: Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(fontSize: 17),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (trailing != null)
                Positioned(
                  right: 12,
                  child: trailing!,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 子页面脚手架：统一导航栏 + 内容区
class AppSubPageScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final Widget? trailing;
  final VoidCallback? onBack;
  final bool resizeToAvoidBottomInset;
  final Color? backgroundColor;

  const AppSubPageScaffold({
    super.key,
    required this.title,
    required this.body,
    this.trailing,
    this.onBack,
    this.resizeToAvoidBottomInset = true,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTopBar(title: title, trailing: trailing, onBack: onBack),
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// 圆形图标按钮（返回、分享、更多等）
class AppCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color? color;
  final Color? backgroundColor;
  final double size;
  final double iconSize;

  const AppCircleButton({
    super.key,
    required this.icon,
    this.onTap,
    this.color,
    this.backgroundColor,
    this.size = 36,
    this.iconSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor ?? AppTheme.fill(context),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            size: iconSize,
            color: color ?? AppTheme.textPrimary(context),
          ),
        ),
      ),
    );
  }
}

/// 图标底块：统一 12 圆角 + 12%/20% 透明底
class AppIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final double radius;

  const AppIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 36,
    this.iconSize = 18,
    this.radius = AppRadius.md,
  });

  @override
  Widget build(BuildContext context) {
    final isLight = AppTheme.isLight(context);
    // 亮色图标（如亮黄）在白底上对比度太低，浅色模式下把图标本身压深一档，底色仍用原色浅底
    var iconColor = color;
    if (isLight && color.computeLuminance() > 0.6) {
      final hsl = HSLColor.fromColor(color);
      iconColor = hsl
          .withLightness((hsl.lightness - 0.16).clamp(0.0, 1.0))
          .toColor();
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: isLight ? 0.12 : 0.2),
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: iconColor, size: iconSize),
    );
  }
}

/// 设置 / 个人中心统一列表行
/// 放在 AppCard 内使用，行间用 hairline 分隔
class AppListRow extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showDivider;
  final bool showChevron;
  final double verticalPadding;

  const AppListRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.showDivider = true,
    this.showChevron = true,
    this.verticalPadding = 13,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: verticalPadding),
      decoration: showDivider
          ? BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: AppTheme.hairline(context),
                  width: 0.5,
                ),
              ),
            )
          : null,
      child: Row(
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ] else if (onTap != null && showChevron) ...[
            const SizedBox(width: 6),
            Icon(
              CupertinoIcons.chevron_right,
              size: 15,
              color: AppTheme.textTertiary(context),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}

/// 主按钮（全宽胶囊感圆角，统一高度）
class AppPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final double height;

  const AppPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.loading = false,
    this.height = 52,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final onSurface = theme.colorScheme.onSurface;
    final flat = theme.extension<AppFlatTheme>()?.flat ?? false;
    final disabled = onPressed == null || loading;

    // 简约风格主按钮改用浅底强调色；禁用态统一用中性灰，避免白字压在浅灰底上看不清
    final bg = flat ? primary.withValues(alpha: 0.12) : primary;
    final fg = flat ? primary : theme.colorScheme.onPrimary;
    final disabledBg = onSurface.withValues(alpha: 0.08);
    final disabledFg = onSurface.withValues(alpha: 0.38);
    final contentColor = disabled ? disabledFg : fg;

    final child = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (loading)
          SizedBox(
            width: 18,
            height: 18,
            child: CupertinoActivityIndicator(
              color: contentColor,
              radius: 9,
            ),
          )
        else if (icon != null)
          Icon(icon, size: 18, color: contentColor),
        if (loading || icon != null) const SizedBox(width: 8),
        Text(
          label,
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: 16,
            color: contentColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );

    return SizedBox(
      width: double.infinity,
      height: height,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: disabledBg,
          disabledForegroundColor: disabledFg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md + 2),
          ),
          padding: EdgeInsets.zero,
        ),
        child: child,
      ),
    );
  }
}

/// 次按钮（中性填充，用于「修改计划」「取消」等）
class AppSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  const AppSecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.height = 50,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      height: height,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppTheme.surface(context),
          foregroundColor: AppTheme.textPrimary(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md + 2),
            side: BorderSide(color: AppTheme.hairline(context)),
          ),
          padding: EdgeInsets.zero,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 16,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 强调色浅底按钮（用于弹窗中的主操作）
class AppTonalButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;
  final double height;

  const AppTonalButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.color,
    this.height = 50,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = color ?? theme.colorScheme.primary;
    final disabled = onPressed == null;
    final disabledFg = AppTheme.textTertiary(context);
    final contentColor = disabled ? disabledFg : tone;
    return SizedBox(
      width: double.infinity,
      height: height,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: tone.withValues(alpha: 0.12),
          foregroundColor: tone,
          disabledBackgroundColor: tone.withValues(alpha: 0.06),
          disabledForegroundColor: disabledFg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md + 2),
          ),
          padding: EdgeInsets.zero,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: contentColor),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 16,
                color: contentColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 胶囊标签 / 选项片
class AppChip extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final IconData? icon;
  final Color? color;
  final EdgeInsetsGeometry padding;

  const AppChip({
    super.key,
    required this.label,
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.icon,
    this.color,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = color;
    final bg = selected
        ? (tone ?? theme.colorScheme.primary)
        : (tone != null
            ? tone.withValues(alpha: 0.12)
            : AppTheme.fill(context));
    final fg = selected
        ? Colors.white
        : (tone ?? AppTheme.textSecondary(context));

    final child = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 13,
              color: fg,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              height: 1.2,
            ),
          ),
        ],
      ),
    );

    if (onTap == null && onLongPress == null) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPress: onLongPress,
      child: child,
    );
  }
}

/// 底部弹窗容器（统一圆角、把手、标题层级）
class AppSheetSurface extends StatelessWidget {
  final Widget child;
  final String? title;
  final String? subtitle;
  final EdgeInsetsGeometry padding;

  const AppSheetSurface({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 16),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = AppTheme.isLight(context);
    return Container(
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightBackground : AppTheme.darkSurface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      padding: padding,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                color: (isLight ? Colors.black : Colors.white)
                    .withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
            if (title != null) ...[
              const SizedBox(height: 14),
              Text(
                title!,
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
            ],
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
            if (title != null || subtitle != null) const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }
}

/// 统一底部弹窗入口
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isDismissible = true,
  bool enableDrag = true,
  bool isScrollControlled = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    isScrollControlled: isScrollControlled,
    constraints: const BoxConstraints(maxWidth: double.infinity),
    builder: builder,
  );
}

/// 细分隔线（卡片内）
class AppHairline extends StatelessWidget {
  final double indent;
  final double endIndent;

  const AppHairline({super.key, this.indent = 0, this.endIndent = 0});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: indent, right: endIndent),
      child: Container(
        height: 0.5,
        color: AppTheme.hairline(context),
      ),
    );
  }
}

/// 细进度条
class AppProgressBar extends StatelessWidget {
  final double value;
  final double height;
  final Color? color;
  final Color? backgroundColor;

  const AppProgressBar({
    super.key,
    required this.value,
    this.height = 6,
    this.color,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height,
        backgroundColor: backgroundColor ?? AppTheme.fill(context),
        valueColor: AlwaysStoppedAnimation<Color>(
          color ?? Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

/// 底部导航栏（选中项使用胶囊底 + 实心图标，未选中使用描边图标）
class AppNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const AppNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class AppNavBar extends StatelessWidget {
  final List<AppNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final inactive = AppTheme.textSecondary(context);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.surface(context).withValues(alpha: 0.88),
            border: Border(
              top: BorderSide(
                color: AppTheme.hairline(context),
                width: 0.5,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 60,
              child: Row(
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final selected = index == currentIndex;
                  return Expanded(
                    child: InkResponse(
                      onTap: () => onTap(index),
                      radius: 36,
                      containedInkWell: false,
                      highlightShape: BoxShape.rectangle,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            width: 54,
                            height: 28,
                            decoration: BoxDecoration(
                              color: selected
                                  ? primary.withValues(alpha: 0.12)
                                  : Colors.transparent,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              selected ? item.activeIcon : item.icon,
                              size: 20,
                              color: selected ? primary : inactive,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 11,
                              fontWeight:
                                  selected ? FontWeight.w600 : FontWeight.w500,
                              color: selected ? primary : inactive,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
