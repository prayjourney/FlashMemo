import 'package:flutter_tts/flutter_tts.dart';

import '../../core/utils/logger.dart';

/// TTS 语音服务
/// 封装 flutter_tts，支持英式/美式发音切换
class TtsService {
  TtsService._();

  static final TtsService instance = TtsService._();

  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;

  /// 当前语音偏好：uk=英式, us=美式
  String _voice = 'uk';

  /// 初始化 TTS
  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setPitch(1.0);
      _isInitialized = true;
      AppLogger.i('TTS 服务初始化完成');
    } catch (e, stackTrace) {
      AppLogger.e('TTS 服务初始化失败', error: e, stackTrace: stackTrace);
    }
  }

  /// 设置语音偏好
  Future<void> setVoice(String voice) async {
    _voice = voice;
    AppLogger.i('TTS 语音切换为: $voice');
  }

  /// 朗读文本
  /// [text] 要朗读的文本
  /// [overrideVoice] 临时覆盖当前语音偏好（uk/us）
  Future<void> speak(String text, {String? overrideVoice}) async {
    if (!_isInitialized) {
      await initialize();
    }

    final voice = overrideVoice ?? _voice;
    final language = voice == 'us' ? 'en-US' : 'en-GB';

    try {
      await _flutterTts.setLanguage(language);
      await _flutterTts.speak(text);
      AppLogger.i('TTS 朗读: $text, 语言: $language');
    } catch (e, stackTrace) {
      AppLogger.e('TTS 朗读失败: $text', error: e, stackTrace: stackTrace);
    }
  }

  /// 停止朗读
  Future<void> stop() async {
    try {
      await _flutterTts.stop();
    } catch (e) {
      AppLogger.e('TTS 停止失败', error: e);
    }
  }
}
