import 'package:puzzle_core/puzzle_core.dart';
import 'package:test/test.dart';

void main() {
  // Expected values come from the reference JavaScript Mulberry32.
  test('Mulberry32 matches the reference sequence', () {
    List<int> first4(int seed) {
      final random = Mulberry32(seed);
      return [for (var i = 0; i < 4; i++) random.nextUint32()];
    }

    expect(first4(0), [1144304738, 1416247, 958946056, 627933444]);
    expect(first4(1), [2693262067, 11749833, 2265367787, 4213581821]);
    expect(first4(123456789), [1107202814, 4169434471, 3372958138, 885470128]);
    expect(first4(0xFFFFFFFF), [3850105811, 813802916, 3073704848, 4054706436]);
  });

  test('fnv1a32 matches the published test vectors', () {
    expect(fnv1a32(''), 0x811C9DC5);
    expect(fnv1a32('a'), 0xE40C292C);
    expect(fnv1a32('foobar'), 0xBF9CF968);
  });

  test('dailySeed hashes "daily:" plus the zero-padded date', () {
    expect(dailySeed(DateTime(2026, 12, 13)), 117431977);
    expect(dailySeed(DateTime(2026, 1, 5)), fnv1a32('daily:2026-01-05'));
  });
}
