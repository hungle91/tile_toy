import 'dart:math';

/// Picks the click of each Slide: a variant other than the last one, at a
/// slightly different pitch, so the toy never sounds the same twice in a row.
class ClickVariants {
  ClickVariants(this._random, {required this.count});

  static const minSpeed = 0.95;
  static const maxSpeed = 1.05;

  final Random _random;
  final int count;
  int? _last;

  ({int index, double speed}) next() {
    var index = _random.nextInt(_last == null ? count : count - 1);
    if (index == _last) index = count - 1;
    _last = index;
    return (
      index: index,
      speed: minSpeed + _random.nextDouble() * (maxSpeed - minSpeed),
    );
  }
}
