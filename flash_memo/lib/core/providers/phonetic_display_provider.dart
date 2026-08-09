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
/// useBracket=false（默认）→ 方括号 [wɪð]
/// useBracket=true（开启）→ 斜杠 /wɪð/
String formatPhonetic(String? phonetic, bool useBracket) {
  if (phonetic == null || phonetic.isEmpty) return '';
  // 去除原始数据中已有的 [] 或 // 包裹
  var cleaned = phonetic;
  if (cleaned.startsWith('[') && cleaned.endsWith(']')) {
    cleaned = cleaned.substring(1, cleaned.length - 1);
  } else if (cleaned.startsWith('/') && cleaned.endsWith('/')) {
    cleaned = cleaned.substring(1, cleaned.length - 1);
  }
  return useBracket ? '/$cleaned/' : '[$cleaned]';
}

/// 获取列表项显示用的音标文本
/// 默认显示美音，格式为 "US: xxx" 或 "UK: xxx"
String getListPhoneticText({
  required String ttsVoice,
  required String? phonetic,
  required String? phoneticUs,
  required bool useBracket,
}) {
  final isUk = ttsVoice == 'uk';
  final raw = isUk ? phonetic : (phoneticUs ?? phonetic);
  if (raw == null || raw.isEmpty) return '';
  final formatted = formatPhonetic(raw, useBracket);
  return '${isUk ? 'UK' : 'US'}: $formatted';
}
