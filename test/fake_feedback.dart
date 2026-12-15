import 'package:tile_toy/core/feedback/audio_service.dart';
import 'package:tile_toy/core/feedback/game_feedback.dart';
import 'package:tile_toy/core/feedback/haptic_service.dart';
import 'package:tile_toy/core/progress/save_service.dart';

class FakeAudioService implements AudioService {
  final calls = <String>[];

  @override
  void click() => calls.add('click');

  @override
  void clack() => calls.add('clack');

  @override
  void stuck() => calls.add('stuck');

  @override
  void snap() => calls.add('snap');
}

class FakeHapticService implements HapticService {
  final calls = <String>[];

  @override
  void light() => calls.add('light');

  @override
  void medium() => calls.add('medium');

  @override
  void winPattern() => calls.add('winPattern');
}

/// The real [GameFeedback] over fakes, reading the Settings of [save].
GameFeedback fakeFeedback(
  SaveService save, {
  FakeAudioService? audio,
  FakeHapticService? haptics,
}) => GameFeedback(
  audio: audio ?? FakeAudioService(),
  haptics: haptics ?? FakeHapticService(),
  settings: () => save.settings,
);
