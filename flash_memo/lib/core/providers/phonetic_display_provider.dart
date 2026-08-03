import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/settings_repository.dart';

/// 音标显示格式管理器
/// 控制音标是否用 [] 包裹
class PhoneticDisplayNotifier extends StateNotifier<bool> {
  final SettingsRepository _settingsRepository = SettingsRepository();

  PhoneticDisplayNotifier() : super(false) {
    _load();
  }

  Future<void> _load() async {
    final value = await _settingsRepository.getSetting('phonetic_bracket');
    state = value == '1';
  }

  Future<void> setValue(bool value) async {
    state = value;
    await _settingsRepository.setSetting('phonetic_bracket', value ? '1' : '0');
  }
}

/// 音标括号显示 Provider
final phoneticDisplayProvider = StateNotifierProvider<PhoneticDisplayNotifier, bool>(
  (ref) => PhoneticDisplayNotifier(),
);

/// 根据设置格式化音标文本
String formatPhonetic(String? phonetic, bool useBracket) {
  if (phonetic == null || phonetic.isEmpty) return '';
  return useBracket ? '[$phonetic]' : phonetic;
}
