import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/core/monetization/ads_service.dart';
import 'package:tile_toy/core/progress/save_service.dart';

import 'fake_ad_platform.dart';
import 'fake_file_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final firstLaunch = DateTime(2026, 12, 1);
  late DateTime now;
  late FakeAdPlatform platform;
  late SaveService save;
  late AdsService ads;

  setUp(() async {
    now = DateTime(2026, 12, 5);
    platform = FakeAdPlatform();
    save = await FileSaveService.load(FakeFileStore(), now: () => firstLaunch);
    ads = AdsService(platform: platform, save: save, now: () => now);
  });

  Future<void> solveAndLeave(int games) async {
    for (var n = 0; n < games; n++) {
      ads.gameSolved();
      await ads.beforeLeavingResults();
    }
  }

  test('nothing loads before consent allows ads', () async {
    platform.consent = false;
    await ads.start();
    expect(platform.loads, 0);
    await solveAndLeave(4);
    expect(platform.shown, 0);
  });

  test('the 4th solved Game shows the loaded interstitial, then the next '
      'one loads', () async {
    await ads.start();
    expect(platform.loads, 1);
    await solveAndLeave(3);
    expect(platform.shown, 0);
    await solveAndLeave(1);
    expect(platform.shown, 1);
    expect(platform.loads, 2);
  });

  test('an interstitial that is not ready is skipped and the next leave '
      'tries again', () async {
    await ads.start();
    platform.dropInterstitial();
    await solveAndLeave(4);
    expect(platform.shown, 0);
    expect(platform.loads, 2);

    await solveAndLeave(1);
    expect(platform.shown, 1);
  });

  test('a failing SDK neither throws nor counts as an ad', () async {
    await ads.start();
    platform.failing = true;
    await solveAndLeave(4);
    platform.failing = false;
    await solveAndLeave(1);
    expect(platform.shown, 1);
  });

  test('on iOS the tracking prompt takes the place of the first '
      'interstitial', () async {
    platform.trackingAsked = false;
    await ads.start();
    await solveAndLeave(4);
    expect(platform.trackingRequests, 1);
    expect(platform.shown, 0);

    await solveAndLeave(2);
    now = now.add(const Duration(minutes: 4));
    await solveAndLeave(1);
    expect(platform.shown, 1);
    expect(platform.trackingRequests, 1);
  });

  test('the Full Version loads nothing and drops a loaded '
      'interstitial', () async {
    await ads.start();
    expect(platform.loaded, isTrue);
    await save.grantFullVersion();
    expect(platform.loaded, isFalse);
    await solveAndLeave(4);
    expect(platform.shown, 0);
    expect(platform.loads, 1);
  });

  group('rewarded ads', () {
    test('one asked for before consent loads once consent allows '
        'ads', () async {
      ads.loadRewarded();
      expect(platform.rewardedLoads, 0);
      await ads.start();
      expect(ads.rewardedReady.value, isTrue);
    });

    test('none loads without consent', () async {
      platform.consent = false;
      await ads.start();
      ads.loadRewarded();
      expect(platform.rewardedLoads, 0);
      expect(ads.rewardedReady.value, isFalse);
    });

    test('none loads before it is asked for', () async {
      await ads.start();
      expect(platform.rewardedLoads, 0);
    });

    test('a watched ad rewards once, then the next one loads', () async {
      await ads.start();
      ads.loadRewarded();
      var rewards = 0;
      expect(await ads.showRewarded(() => rewards++), isTrue);
      expect(rewards, 1);
      expect(platform.rewardedLoads, 2);
    });

    test('a skipped, failed or missing ad rewards nothing', () async {
      await ads.start();
      var rewards = 0;
      expect(await ads.showRewarded(() => rewards++), isFalse);

      ads.loadRewarded();
      platform.watched = false;
      expect(await ads.showRewarded(() => rewards++), isFalse);

      platform.failing = true;
      expect(await ads.showRewarded(() => rewards++), isFalse);
      expect(rewards, 0);
    });

    test('one that was shown restarts the 4 minutes before the next '
        'interstitial', () async {
      await ads.start();
      ads.loadRewarded();
      await ads.showRewarded(() {});
      await solveAndLeave(4);
      expect(platform.shown, 0);
      now = now.add(const Duration(minutes: 4));
      await solveAndLeave(1);
      expect(platform.shown, 1);
    });

    test('offline, a loaded one is not offered until the network is '
        'back', () async {
      await ads.start();
      ads.loadRewarded();
      platform.online.value = false;
      expect(ads.rewardedReady.value, isFalse);
      platform.online.value = true;
      expect(ads.rewardedReady.value, isTrue);
    });

    test('the Full Version still loads them, for Streak freezes', () async {
      await save.grantFullVersion();
      await ads.start();
      ads.loadRewarded();
      expect(ads.rewardedReady.value, isTrue);
    });
  });

  test('the consent entry follows the SDK', () async {
    platform.privacyOptions = true;
    expect(ads.privacyOptionsRequired.value, isFalse);
    await ads.start();
    expect(ads.privacyOptionsRequired.value, isTrue);
    await ads.showPrivacyOptions();
    expect(platform.privacyForms, 1);
  });
}
