# iOS 风格彩色图标设计规范

## 概述

设置页列表项左侧的彩色圆角图标设计，参考 iOS 系统设置的经典风格（彩色圆角方块 + 纯色图标），用于功能快速识别和视觉层次区分。

## 实现代码

```dart
Widget _buildIcon(
  IconData icon, {
  required Color iconColor,
  required Color iconBgColor,
}) {
  return Container(
    width: 32,
    height: 32,
    decoration: BoxDecoration(
      color: iconBgColor,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Icon(
      icon,
      color: iconColor,
      size: 18,
    ),
  );
}
```

## 设计参数

| 参数 | 值 | 说明 |
|------|-----|------|
| 容器尺寸 | 32 × 32 | 固定方形 |
| 圆角 | 8 | 与列表卡片圆角比例协调 |
| 图标尺寸 | 18 | 在 32 容器内居中，留白舒适 |
| 背景透明度 | 12% (0.12) | 浅色底，不抢注意力 |
| 图标颜色 | 100% 纯色 | 与背景同色系的饱和色 |

## 配色方案

| 功能 | 图标 | 主色 | 背景色 |
|------|------|------|--------|
| 每日复习上限 | `CupertinoIcons.repeat` | `#FF3B30` | `#FF3B30` @ 12% |
| 每日新词目标 | `CupertinoIcons.number` | `#007AFF` | `#007AFF` @ 12% |
| 学习提醒 | `CupertinoIcons.bell_fill` | `#FF9500` | `#FF9500` @ 12% |
| 主题设置 | `CupertinoIcons.paintbrush_fill` | `#FF9500` | `#FF9500` @ 12% |
| 动画风格 | `CupertinoIcons.wand_stars` | `#AF52DE` | `#AF52DE` @ 12% |
| 语音设置 | `CupertinoIcons.speaker_2_fill` | `#34C759` | `#34C759` @ 12% |
| 数据导入 | `CupertinoIcons.arrow_up_doc_fill` | `#5856D6` | `#5856D6` @ 12% |

## 使用示例

```dart
_buildSettingItem(
  context,
  icon: CupertinoIcons.repeat,
  iconColor: const Color(0xFFFF3B30),
  iconBgColor: const Color(0xFFFF3B30).withOpacity(0.12),
  title: '每日复习上限',
  value: '50 个',
  onTap: () => _showNumberInput(...),
)
```

## 要点

1. **同色双态**：图标和背景使用同一主色，背景仅 12% 透明度，形成微妙的层次感
2. **功能色区分**：不同功能使用不同主题色，用户可快速定位
3. **尺寸固定**：所有图标统一 32×32，保持列表行高一致
4. **避免黑色**：图标不使用默认黑色，全部使用彩色，整体更活泼现代
