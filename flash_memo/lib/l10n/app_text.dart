import 'package:flutter/widgets.dart';

import 'app_text_data.dart';

/// 轻量文案本地化工具
///
/// 以简体中文原文作为 key，按当前界面语言从 [appTextData] 取译文：
/// - 简体中文：直接返回原文（仅有少量显示名覆盖，如内置「收藏单词本」显示为「单词本」）
/// - 繁体中文 / 英文：查表返回译文，缺失时自动回退到简体中文原文
///
/// 使用全局 [tr] 而不是依赖 BuildContext，便于在 Widget、弹窗、SnackBar、
/// 分享文案与后台通知等任意位置复用。
class AppText {
  AppText._();

  static String _lang = 'zh';

  /// 当前界面语言：zh / zh_Hant / en
  static String get lang => _lang;

  /// 根据系统解析出的 Locale 更新当前语言
  static void setLocale(Locale locale) {
    if (locale.languageCode == 'zh') {
      final isHant = locale.scriptCode == 'Hant' ||
          const ['TW', 'HK', 'MO'].contains(locale.countryCode);
      _lang = isHant ? 'zh_Hant' : 'zh';
    } else {
      _lang = 'en';
    }
  }

  /// 取当前语言下 [zh] 对应的译文
  static String t(String zh) {
    final table = appTextData[_lang];
    if (table == null) return zh;
    return table[zh] ?? zh;
  }
}

/// 翻译界面文案
///
/// - [zh]：简体中文原文（同时作为文案 key）
/// - [args]：占位符替换表，如 `tr('{count} 个单词', {'count': '10'})`
String tr(String zh, [Map<String, String>? args]) {
  var s = AppText.t(zh);
  if (args != null && args.isNotEmpty) {
    args.forEach((key, value) {
      s = s.replaceAll('{$key}', value);
    });
  }
  return s;
}
