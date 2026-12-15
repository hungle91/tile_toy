import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/features/daily/daily_image.dart';

void main() {
  test('the Daily pool rotates over 30 days from the epoch', () {
    expect(dailyImageId('1970-01-01'), 'daily_01');
    expect(dailyImageId('1970-01-30'), 'daily_30');
    expect(dailyImageId('1970-01-31'), 'daily_01');
  });

  test('a date maps to its image across leap day and month ends', () {
    expect(dailyImageId('2024-02-29'), 'daily_13');
    expect(dailyImageId('2024-03-01'), 'daily_14');
    expect(dailyImageId('2026-12-15'), 'daily_13');
    expect(dailyImageId('2026-12-16'), 'daily_14');
    expect(dailyImageId('2027-01-01'), 'daily_30');
  });

  test('daylight saving does not shift the image', () {
    expect(dailyImageId('2026-03-29'), 'daily_22');
    expect(dailyImageId('2026-03-30'), 'daily_23');
  });
}
