import 'dart:io' show Platform;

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
      // iOS: 音频会话设为 playback，发音不受静音拨片影响（只要音量不为 0 就有声）
      if (Platform.isIOS || Platform.isMacOS) {
        await _flutterTts.setSharedInstance(true);
        await _flutterTts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          [IosTextToSpeechAudioCategoryOptions.mixWithOthers],
        );
      }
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
  ///
  /// 如果文本包含换行符（如例句带中文翻译），只朗读换行符前的英文部分
  Future<void> speak(String text, {String? overrideVoice}) async {
    if (!_isInitialized) {
      await initialize();
    }

    final voice = overrideVoice ?? _voice;
    final language = voice == 'us' ? 'en-US' : 'en-GB';

    // 例句可能包含英文+换行+中文翻译，只取英文部分朗读
    final speakText = text.contains('\n') ? text.split('\n').first.trim() : text;

    try {
      await _flutterTts.stop();
      await _flutterTts.setLanguage(language);
      await _flutterTts.speak(speakText);
      AppLogger.i('TTS 朗读: $speakText, 语言: $language');
    } catch (e, stackTrace) {
      AppLogger.e('TTS 朗读失败: $speakText', error: e, stackTrace: stackTrace);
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
