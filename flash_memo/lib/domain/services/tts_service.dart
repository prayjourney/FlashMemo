import 'dart:io' show Platform;

import 'package:flutter_tts/flutter_tts.dart';

import '../../core/utils/logger.dart';

/// TTS 语音服务
/// 封装 flutter_tts，支持英式/美式发音切换
///
/// 自动挑选设备上音质最好的语音：
/// - iOS: 优先 premium > enhanced > 知名默认声（Samantha 等）
/// - Android: 优先 Google network 声（质量高于 legacy 声）
class TtsService {
  TtsService._();

  static final TtsService instance = TtsService._();

  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;

  /// 当前语音偏好：uk=英式, us=美式
  String _voice = 'uk';

  /// 已解析语音的缓存: language -> 选中的 voice name（null 表示用默认）
  final Map<String, String?> _resolvedVoice = {};

  /// iOS 上口碑较好的默认语音名
  static const List<String> _preferredIosNames = [
    'Samantha', 'Karen', 'Daniel', 'Serena', 'Moira', 'Tessa',
    'Ava', 'Zoe', 'Allison', 'Nicky', 'Aria', 'Kate', 'Sonia',
  ];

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
      // 0.45 比默认 0.5 略慢一点，单词发音更清晰自然
      await _flutterTts.setSpeechRate(0.45);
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

  /// 为指定语言挑选设备上音质最好的语音并应用
  ///
  /// 命中任意候选返回 true；设备没有可用列表或未找到则返回 false（保持默认声）。
  Future<bool> _selectBestVoice(String language) async {
    if (_resolvedVoice.containsKey(language)) {
      final cached = _resolvedVoice[language];
      if (cached == null) return false;
      try {
        await _flutterTts.setVoice({'name': cached, 'locale': language});
      } catch (_) {
        return false;
      }
      return true;
    }

    List<dynamic> voices = const [];
    try {
      voices = await _flutterTts.getVoices;
    } catch (e) {
      AppLogger.w('获取语音列表失败: $e');
    }

    int scoreVoice(Map<dynamic, dynamic> v, {required bool allowSameLang}) {
      final name = (v['name'] ?? '').toString();
      final quality = (v['quality'] ?? '').toString().toLowerCase();
      final locale = (v['locale'] ?? '').toString().toLowerCase();
      final n = name.toLowerCase();
      final langCode = language.toLowerCase().split('-').first;
      final localeLang = locale.split('-').first;
      // 精确匹配地区, 或(兜底时)只匹配语言且排除明显不相关语言
      if (allowSameLang) {
        if (localeLang != langCode) return -1;
      } else {
        if (locale != language.toLowerCase()) return -1;
      }
      if (quality == 'premium') return 100;
      if (quality == 'enhanced') return 90;
      if (n.contains('natural')) return 85; // Windows 自然语音 (Win11 在线声)
      if (n.contains('network')) return 80; // Google TTS 高质量声
      // Windows SAPI 声音中 Mark/Zira 相对更自然
      if (n.contains('mark')) return 45;
      if (n.contains('zira')) return 40;
      if (n.contains('david')) return 35;
      if (n.contains('compact')) return 5;
      if (_preferredIosNames.any((p) => name.toLowerCase() == p.toLowerCase())) {
        return 50;
      }
      return 20;
    }

    String? bestName;
    int bestScore = -1;
    String? bestLocale;
    // 第一轮: 精确匹配地区 (en-US / en-GB)
    for (final v in voices) {
      if (v is! Map) continue;
      final s = scoreVoice(v, allowSameLang: false);
      if (s > bestScore) {
        bestScore = s;
        bestName = (v['name'] ?? '').toString();
        bestLocale = (v['locale'] ?? '').toString();
      }
    }
    // 第二轮兜底: 该地区没有语音时, 退到同语言的其他口音
    // (如 Windows 未装英式声时退用美音 Mark, 避免用中文声念英文)
    if (bestName == null || bestName.isEmpty) {
      for (final v in voices) {
        if (v is! Map) continue;
        final s = scoreVoice(v, allowSameLang: true);
        if (s > bestScore) {
          bestScore = s;
          bestName = (v['name'] ?? '').toString();
          bestLocale = (v['locale'] ?? '').toString();
        }
      }
    }

    _resolvedVoice[language] = bestName;
    if (bestName == null || bestName.isEmpty) return false;
    try {
      await _flutterTts.setVoice({'name': bestName, 'locale': bestLocale ?? language});
      AppLogger.i('TTS 使用语音: $bestName ($bestLocale, 评分 $bestScore)');
      return true;
    } catch (e) {
      AppLogger.w('设置语音 $bestName 失败: $e');
      _resolvedVoice[language] = null;
      return false;
    }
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
      // 尝试切换到音质更好的语音；失败则保持系统默认
      await _selectBestVoice(language);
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
