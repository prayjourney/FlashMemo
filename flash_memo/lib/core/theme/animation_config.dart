import 'package:flutter/material.dart';

/// 动画风格枚举
enum AnimationStyle {
  basic, // 基础：快速、简洁
  fancy, // 华丽：流畅、有弹性
}

/// 动画配置
/// 根据用户选择的动画风格提供不同的动画参数
class AnimationConfig {
  final AnimationStyle style;

  const AnimationConfig._(this.style);

  /// 基础风格（快速、简洁）
  static const AnimationConfig basic = AnimationConfig._(AnimationStyle.basic);

  /// 华丽风格（流畅、有弹性）
  static const AnimationConfig fancy = AnimationConfig._(AnimationStyle.fancy);

  /// 从字符串创建配置
  factory AnimationConfig.fromString(String value) {
    return value == 'fancy' ? fancy : basic;
  }

  bool get isFancy => style == AnimationStyle.fancy;
  bool get isBasic => style == AnimationStyle.basic;

  // ─────────────────────────────────────────────
  // 闪卡翻转动画
  // ─────────────────────────────────────────────

  /// 闪卡翻转时长
  Duration get cardFlipDuration =>
      isFancy ? const Duration(milliseconds: 500) : const Duration(milliseconds: 250);

  /// 闪卡翻转曲线
  Curve get cardFlipCurve =>
      isFancy ? Curves.easeInOutBack : Curves.easeInOut;

  // ─────────────────────────────────────────────
  // 卡片切换动画（点击评级后切换到下一张）
  // ─────────────────────────────────────────────

  /// 卡片切换时长
  Duration get cardSwitchDuration =>
      isFancy ? const Duration(milliseconds: 400) : const Duration(milliseconds: 220);

  /// 卡片切换位移比例（相对于卡片宽度）
  double get cardSwitchSlideOffset => isFancy ? 0.45 : 0.3;

  /// 卡片切换起始缩放比例
  double get cardSwitchScaleBegin => isFancy ? 0.92 : 0.95;

  /// 卡片切换进入曲线
  Curve get cardSwitchInCurve =>
      isFancy ? Curves.easeOutCubic : Curves.easeOut;

  /// 卡片切换退出曲线
  Curve get cardSwitchOutCurve =>
      isFancy ? Curves.easeInCubic : Curves.easeIn;

  // ─────────────────────────────────────────────
  // 评级按钮动画
  // ─────────────────────────────────────────────

  /// 评级按钮淡入时长
  Duration get ratingFadeDuration =>
      isFancy ? const Duration(milliseconds: 300) : const Duration(milliseconds: 150);

  /// 评级按钮按压时长
  Duration get ratingPressDuration =>
      isFancy ? const Duration(milliseconds: 150) : const Duration(milliseconds: 80);

  /// 评级按钮按压缩放比例
  double get ratingPressScale => isFancy ? 0.92 : 0.97;

  /// 评级按钮按压曲线
  Curve get ratingPressCurve =>
      isFancy ? Curves.easeOutBack : Curves.easeInOut;

  /// 评级按钮交错动画延迟（仅华丽模式）
  Duration get ratingStaggerDelay =>
      isFancy ? const Duration(milliseconds: 50) : Duration.zero;

  // ─────────────────────────────────────────────
  // 学习完成页面动画
  // ─────────────────────────────────────────────

  /// 打卡徽章放大时长
  Duration get streakScaleDuration =>
      isFancy ? const Duration(milliseconds: 800) : const Duration(milliseconds: 300);

  /// 打卡徽章放大曲线
  Curve get streakScaleCurve =>
      isFancy ? Curves.elasticOut : Curves.easeOut;

  /// 学习完成页面元素入场延迟
  Duration get completeElementDelay =>
      isFancy ? const Duration(milliseconds: 100) : Duration.zero;

  // ─────────────────────────────────────────────
  // 页面过渡动画
  // ─────────────────────────────────────────────

  /// 页面切换时长
  Duration get pageTransitionDuration =>
      isFancy ? const Duration(milliseconds: 400) : const Duration(milliseconds: 200);

  /// 页面切换曲线
  Curve get pageTransitionCurve =>
      isFancy ? Curves.easeInOutCubic : Curves.easeInOut;

  // ─────────────────────────────────────────────
  // 通用微动画
  // ─────────────────────────────────────────────

  /// 通用微动画时长（按钮高亮、图标切换等）
  Duration get microDuration =>
      isFancy ? const Duration(milliseconds: 250) : const Duration(milliseconds: 120);

  /// 通用微动画曲线
  Curve get microCurve =>
      isFancy ? Curves.easeOutCubic : Curves.easeInOut;

  /// 列表项入场交错延迟
  Duration get listStaggerDelay =>
      isFancy ? const Duration(milliseconds: 30) : Duration.zero;
}
