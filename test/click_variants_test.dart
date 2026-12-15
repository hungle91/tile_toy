import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/core/feedback/click_variants.dart';

void main() {
  test('a click never repeats the one before and uses every variant', () {
    final variants = ClickVariants(Random(1), count: 5);
    final picks = [for (var i = 0; i < 500; i++) variants.next()];
    for (var i = 1; i < picks.length; i++) {
      expect(picks[i].index, isNot(picks[i - 1].index));
    }
    expect(picks.map((p) => p.index).toSet(), {0, 1, 2, 3, 4});
  });

  test('the pitch shift stays slight', () {
    final variants = ClickVariants(Random(2), count: 5);
    for (var i = 0; i < 500; i++) {
      expect(variants.next().speed, inInclusiveRange(0.95, 1.05));
    }
  });

  test('the same seed gives the same clicks', () {
    List<(int, double)> run(int seed) {
      final variants = ClickVariants(Random(seed), count: 5);
      return [
        for (var i = 0; i < 20; i++)
          (variants.next().index, variants.next().speed),
      ];
    }

    expect(run(3), run(3));
    expect(run(3), isNot(run(4)));
  });
}
