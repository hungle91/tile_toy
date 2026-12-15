import '../progress/settings.dart';
import 'audio_service.dart';
import 'haptic_service.dart';

/// What the player hears and feels during a Game. It reads the Settings on
/// every event, so a switch counts from the next one.
class GameFeedback {
  GameFeedback({
    required this.audio,
    required this.haptics,
    required this.settings,
  });

  final AudioService audio;
  final HapticService haptics;
  final Settings Function() settings;

  void slid() => _give(audio.click, haptics.light);

  void bounced() => _give(audio.clack, haptics.medium);

  void stuck() => _give(audio.stuck, haptics.medium);

  void won() => _give(audio.snap, haptics.winPattern);

  void _give(void Function() sound, void Function() vibration) {
    final current = settings();
    if (current.sound) sound();
    if (current.haptics) vibration();
  }
}
