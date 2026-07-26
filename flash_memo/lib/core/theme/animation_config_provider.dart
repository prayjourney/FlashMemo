import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/settings_repository.dart';
import 'animation_config.dart';

/// 动画配置状态
class AnimationConfigState {
  final AnimationConfig config;

  const AnimationConfigState({required this.config});

  AnimationConfigState copyWith({AnimationConfig? config}) {
    return AnimationConfigState(config: config ?? this.config);
  }
}

/// 动画配置 Notifier
class AnimationConfigNotifier extends StateNotifier<AnimationConfigState> {
  final SettingsRepository _repository = SettingsRepository();

  AnimationConfigNotifier() : super(const AnimationConfigState(config: AnimationConfig.basic)) {
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    final value = await _repository.getSettingWithDefault('animation_style');
    state = state.copyWith(config: AnimationConfig.fromString(value));
  }

  /// 刷新配置（设置变更后调用）
  Future<void> refresh() async {
    await _loadConfig();
  }
}

/// 动画配置 Provider
final animationConfigProvider = StateNotifierProvider<AnimationConfigNotifier, AnimationConfigState>(
  (ref) => AnimationConfigNotifier(),
);
