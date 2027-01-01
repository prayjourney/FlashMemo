import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 首页底部导航当前选中的 Tab 索引
/// 0 = 学习，1 = 单词本，2 = 查词，3 = 我的
///
/// 独立成 Provider 是为了支持外部跳转：
/// 例如点击每日学习通知后，需要从任意 Tab 切回学习页（索引 0）。
final homeTabProvider = StateProvider<int>((ref) => 0);

/// 学习 Tab 的索引常量，避免魔法数字
const int homeTabStudy = 0;
