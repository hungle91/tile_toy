import 'dart:math';

import 'package:flutter_soloud/flutter_soloud.dart';

import 'audio_service.dart';
import 'click_variants.dart';

typedef _Sounds = ({
  List<AudioSource> clicks,
  AudioSource clack,
  AudioSource stuck,
  AudioSource snap,
});

/// Plays the toy's sounds with SoLoud. The sounds load in the background;
/// until they have, and when the audio engine cannot start, nothing plays.
class SoloudAudioService implements AudioService {
  SoloudAudioService({Random? random})
    : _variants = ClickVariants(random ?? Random(), count: _clickCount) {
    _load();
  }

  static const _clickCount = 5;

  final ClickVariants _variants;
  _Sounds? _sounds;

  Future<void> _load() async {
    try {
      final soloud = SoLoud.instance;
      await soloud.init();
      Future<AudioSource> sound(String name) =>
          soloud.loadAsset('assets/sounds/$name.wav');
      _sounds = (
        clicks: [
          for (var i = 1; i <= _clickCount; i++) await sound('click_$i'),
        ],
        clack: await sound('clack'),
        stuck: await sound('stuck'),
        snap: await sound('snap'),
      );
    } catch (_) {
      // Sound is not needed to play.
    }
  }

  @override
  void click() {
    final pick = _variants.next();
    _play(_sounds?.clicks[pick.index], speed: pick.speed);
  }

  @override
  void clack() => _play(_sounds?.clack);

  @override
  void stuck() => _play(_sounds?.stuck);

  @override
  void snap() => _play(_sounds?.snap);

  void _play(AudioSource? sound, {double speed = 1}) {
    if (sound == null) return;
    try {
      final handle = SoLoud.instance.play(sound);
      if (speed != 1) SoLoud.instance.setRelativePlaySpeed(handle, speed);
    } catch (_) {
      // A sound that cannot play is skipped.
    }
  }
}
