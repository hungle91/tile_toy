import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/core/feedback/game_feedback.dart';
import 'package:tile_toy/core/progress/settings.dart';

import 'fake_feedback.dart';

void main() {
  late FakeAudioService audio;
  late FakeHapticService haptics;
  late Settings settings;
  late GameFeedback feedback;

  setUp(() {
    audio = FakeAudioService();
    haptics = FakeHapticService();
    settings = const Settings();
    feedback = GameFeedback(
      audio: audio,
      haptics: haptics,
      settings: () => settings,
    );
  });

  test('each event has its own sound and vibration', () {
    feedback.slid();
    feedback.bounced();
    feedback.stuck();
    feedback.won();
    expect(audio.calls, ['click', 'clack', 'stuck', 'snap']);
    expect(haptics.calls, ['light', 'medium', 'medium', 'winPattern']);
  });

  test('sound and haptics switch off separately', () {
    settings = const Settings(sound: false);
    feedback.slid();
    feedback.won();
    expect(audio.calls, isEmpty);
    expect(haptics.calls, ['light', 'winPattern']);

    audio.calls.clear();
    haptics.calls.clear();
    settings = const Settings(haptics: false);
    feedback.slid();
    feedback.stuck();
    expect(audio.calls, ['click', 'stuck']);
    expect(haptics.calls, isEmpty);
  });

  test('a changed setting counts from the next event on', () {
    feedback.slid();
    settings = const Settings(sound: false, haptics: false);
    feedback.slid();
    settings = const Settings();
    feedback.slid();
    expect(audio.calls, ['click', 'click']);
    expect(haptics.calls, ['light', 'light']);
  });
}
