import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/core/monetization/ad_pacing.dart';

void main() {
  final firstLaunch = DateTime(2026, 12, 1, 8);
  var now = DateTime(2026, 12, 5, 20);
  late AdSession session;

  setUp(() {
    now = DateTime(2026, 12, 5, 20);
    session = AdSession(now: () => now);
  });

  bool due({bool fullVersion = false, DateTime? launch}) => isInterstitialDue(
    session,
    now: now,
    firstLaunch: launch ?? firstLaunch,
    fullVersion: fullVersion,
  );

  void solve(int games) {
    for (var n = 0; n < games; n++) {
      session.gameSolved();
    }
  }

  test('the first interstitial waits for the 4th solved Game', () {
    solve(3);
    expect(due(), isFalse);
    solve(1);
    expect(due(), isTrue);
  });

  test('the next one needs both 3 more Games and 4 minutes', () {
    solve(4);
    session.interstitialShown();

    solve(3);
    now = now.add(const Duration(minutes: 3, seconds: 59));
    expect(due(), isFalse, reason: '3 Games but under 4 minutes');

    now = now.add(const Duration(seconds: 1));
    expect(due(), isTrue);
  });

  test('4 minutes alone are not enough', () {
    solve(4);
    session.interstitialShown();
    solve(2);
    now = now.add(const Duration(minutes: 30));
    expect(due(), isFalse);
    solve(1);
    expect(due(), isTrue);
  });

  test('a rewarded ad restarts the 4 minutes', () {
    solve(4);
    now = now.add(const Duration(minutes: 1));
    session.rewardedShown();
    now = now.add(const Duration(minutes: 3));
    expect(due(), isFalse);
    now = now.add(const Duration(minutes: 1));
    expect(due(), isTrue);
  });

  test('none in the 24 hours after the first launch', () {
    solve(10);
    expect(due(launch: now.subtract(const Duration(hours: 23))), isFalse);
    expect(due(launch: now.subtract(const Duration(hours: 24))), isTrue);
  });

  test('none with the Full Version', () {
    solve(10);
    expect(due(fullVersion: true), isFalse);
  });

  test('a short trip to the background keeps the Session', () {
    solve(3);
    session.appHidden();
    now = now.add(const Duration(minutes: 30));
    session.appShown();
    solve(1);
    expect(due(), isTrue);
  });

  test('over 30 minutes in the background starts a new Session', () {
    solve(4);
    session.interstitialShown();
    solve(3);
    session.appHidden();
    now = now.add(const Duration(minutes: 31));
    session.appShown();
    expect(due(), isFalse);
    solve(3);
    expect(due(), isFalse);
    solve(1);
    expect(due(), isTrue);
  });

  group('the Shop wiggle', () {
    test('is due once a Session', () {
      expect(session.takeShopWiggle(), isTrue);
      expect(session.takeShopWiggle(), isFalse);
    });

    test('is due again after the app stayed hidden over 30 minutes', () {
      session.takeShopWiggle();
      session.appHidden();
      now = now.add(const Duration(minutes: 30));
      session.appShown();
      expect(session.takeShopWiggle(), isFalse, reason: 'still the Session');

      session.appHidden();
      now = now.add(const Duration(minutes: 30, seconds: 1));
      session.appShown();
      expect(session.takeShopWiggle(), isTrue);
    });
  });
}
