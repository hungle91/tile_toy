import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/core/monetization/full_version.dart';
import 'package:tile_toy/core/monetization/store.dart';
import 'package:tile_toy/core/progress/save_service.dart';

import 'fake_analytics_service.dart';
import 'fake_file_store.dart';
import 'fake_store.dart';

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeStore store;
  late SaveService save;
  late FullVersion fullVersion;
  late int toasts;
  late FakeAnalyticsService analytics;

  setUp(() async {
    store = FakeStore();
    save = await FileSaveService.load(FakeFileStore());
    toasts = 0;
    analytics = FakeAnalyticsService();
    fullVersion = FullVersion(
      store: store,
      save: save,
      announce: () => toasts++,
      analytics: analytics,
    );
    addTearDown(fullVersion.dispose);
  });

  test('a purchase grants the Full Version and says so in the Shop', () async {
    await fullVersion.openShop();
    expect(fullVersion.price, r'$2.99');

    await fullVersion.buy();
    expect(store.buys, 1);
    expect(fullVersion.state, PurchaseState.buying);

    store.send(StoreUpdate.purchased);
    await settle();
    expect(save.fullVersion, isTrue);
    expect(fullVersion.state, PurchaseState.idle);
    expect(fullVersion.message, PurchaseMessage.unlocked);
    expect(toasts, 0);
  });

  test(
    'only a purchase is logged, once, not a restore or a launch check',
    () async {
      store.owned = true;
      await fullVersion.launch();
      expect(save.fullVersion, isTrue);
      expect(analytics.events, isEmpty);

      store.send(StoreUpdate.purchased);
      await settle();
      expect(analytics.events, isEmpty);
    },
  );

  test('a purchase is logged with the product', () async {
    await fullVersion.buy();
    store.send(StoreUpdate.purchased);
    await settle();
    expect(analytics.last('iap_purchase').params, {
      'product_id': 'full_version',
    });
  });

  test('a canceled purchase grants nothing and says nothing', () async {
    await fullVersion.buy();
    store.send(StoreUpdate.canceled);
    await settle();
    expect(save.fullVersion, isFalse);
    expect(fullVersion.state, PurchaseState.idle);
    expect(fullVersion.message, isNull);
  });

  test('a failed purchase grants nothing and says it did not go '
      'through', () async {
    await fullVersion.buy();
    store.send(StoreUpdate.error);
    await settle();
    expect(save.fullVersion, isFalse);
    expect(fullVersion.state, PurchaseState.idle);
    expect(fullVersion.message, PurchaseMessage.failed);

    await fullVersion.openShop();
    expect(fullVersion.message, isNull);
  });

  test('a pending purchase waits, then completing it later grants the Full '
      'Version with a toast', () async {
    await fullVersion.buy();
    store.send(StoreUpdate.pending);
    await settle();
    expect(save.fullVersion, isFalse);
    expect(fullVersion.state, PurchaseState.pending);

    await fullVersion.buy();
    expect(store.buys, 1);

    store.send(StoreUpdate.purchased);
    await settle();
    expect(save.fullVersion, isTrue);
    expect(fullVersion.state, PurchaseState.idle);
    expect(toasts, 1);

    store.send(StoreUpdate.purchased);
    await settle();
    expect(toasts, 1);
  });

  test('Restore Purchases that finds nothing grants nothing and says '
      'so', () async {
    final restoring = fullVersion.restore();
    expect(fullVersion.state, PurchaseState.restoring);
    await restoring;
    expect(save.fullVersion, isFalse);
    expect(fullVersion.state, PurchaseState.idle);
    expect(fullVersion.message, PurchaseMessage.notRestored);
  });

  test('Restore Purchases that finds the Full Version grants it and says '
      'so', () async {
    store.owned = true;
    await fullVersion.restore();
    expect(save.fullVersion, isTrue);
    expect(fullVersion.state, PurchaseState.idle);
    expect(fullVersion.message, PurchaseMessage.restored);
    expect(toasts, 0);
  });

  test('the launch check grants a Full Version the save lacks, with a '
      'toast', () async {
    store.owned = true;
    await fullVersion.launch();
    expect(save.fullVersion, isTrue);
    expect(toasts, 1);
  });

  test('a launch check that finds nothing keeps the saved Full '
      'Version', () async {
    await save.grantFullVersion();
    await fullVersion.launch();
    expect(save.fullVersion, isTrue);
    expect(toasts, 0);
  });

  test('a price that failed to load at launch loads when the Shop '
      'opens', () async {
    store.priceText = null;
    await fullVersion.launch();
    expect(fullVersion.price, isNull);

    store.priceText = r'$2.99';
    var notified = 0;
    fullVersion.addListener(() => notified++);
    await fullVersion.openShop();
    expect(fullVersion.price, r'$2.99');
    expect(notified, greaterThan(0));
  });
}
