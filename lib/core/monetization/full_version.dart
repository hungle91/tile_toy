import 'dart:async';

import 'package:flutter/foundation.dart';

import '../analytics/analytics_event.dart';
import '../analytics/analytics_service.dart';
import '../config.dart';
import '../progress/save_service.dart';
import 'store.dart';

/// What the store is doing for the Shop.
enum PurchaseState { idle, buying, pending, restoring }

/// The outcome the Shop tells the player about.
enum PurchaseMessage { unlocked, failed, restored, notRestored }

/// The Full Version as the store sells it: its price, the purchase in
/// flight, and the grant in the save. It lives as long as the app, so a
/// purchase that completes later is never missed.
class FullVersion extends ChangeNotifier {
  FullVersion({
    required this.store,
    required this.save,
    required this.announce,
    this.analytics = const NoopAnalyticsService(),
  }) {
    _updates = store.updates.listen(_onUpdate);
  }

  final Store store;
  final SaveService save;
  final AnalyticsService analytics;

  /// Tells the player the Full Version is unlocked, when the Shop is not the
  /// one telling them.
  final void Function() announce;

  late final StreamSubscription<StoreUpdate> _updates;
  String? _price;
  bool _loadingPrice = false;
  PurchaseState _state = PurchaseState.idle;
  PurchaseMessage? _message;

  /// The store's localized price, or null while it is unknown.
  String? get price => _price;
  bool get loadingPrice => _loadingPrice;
  PurchaseState get state => _state;
  PurchaseMessage? get message => _message;

  /// Runs on each cold launch: loads the price, and asks the store whether
  /// the player owns the Full Version. A purchase the save lacks is granted;
  /// a check that finds nothing keeps the saved state.
  Future<void> launch() => Future.wait([_loadPrice(), _check()]);

  Future<void> _check() async {
    if (await store.ownsFullVersion()) await _grant();
  }

  /// Clears the last message, and loads the price if it is still unknown.
  /// Called before the Shop builds, so it notifies only once loaded.
  Future<void> openShop() {
    _message = null;
    return _loadPrice();
  }

  Future<void> _loadPrice() async {
    if (_price != null || _loadingPrice) return;
    _loadingPrice = true;
    _price = await store.price();
    _loadingPrice = false;
    notifyListeners();
  }

  /// Starts a purchase, unless one is already in flight or waiting.
  Future<void> buy() async {
    if (_state != PurchaseState.idle) return;
    _state = PurchaseState.buying;
    _message = null;
    notifyListeners();
    await store.buy();
  }

  /// Asks the store whether the player owns the Full Version, for Restore
  /// Purchases.
  Future<void> restore() async {
    if (_state != PurchaseState.idle) return;
    _state = PurchaseState.restoring;
    _message = null;
    notifyListeners();
    final found = await store.restore();
    if (found) await _grant();
    // A pending purchase reported meanwhile keeps its state.
    if (_state == PurchaseState.restoring) _state = PurchaseState.idle;
    _message = found ? PurchaseMessage.restored : PurchaseMessage.notRestored;
    notifyListeners();
  }

  void _onUpdate(StoreUpdate update) {
    final waiting =
        _state == PurchaseState.buying || _state == PurchaseState.pending;
    switch (update) {
      case StoreUpdate.purchased:
        if (!save.fullVersion) {
          analytics.log(
            AnalyticsEvent.iapPurchase(
              productId: AppConfig.fullVersionProductId,
            ),
          );
        }
        if (_state == PurchaseState.buying) {
          _message = PurchaseMessage.unlocked;
        }
        _grant();
        if (waiting) _state = PurchaseState.idle;
      case StoreUpdate.pending:
        _state = PurchaseState.pending;
      case StoreUpdate.canceled when waiting:
        _state = PurchaseState.idle;
      case StoreUpdate.error when waiting:
        _state = PurchaseState.idle;
        _message = PurchaseMessage.failed;
      case StoreUpdate.canceled || StoreUpdate.error:
        return;
    }
    notifyListeners();
  }

  /// Grants the Full Version once. Outside a purchase or restore the Shop
  /// started, [announce] tells the player.
  Future<void> _grant() async {
    if (save.fullVersion) return;
    if (_state != PurchaseState.buying && _state != PurchaseState.restoring) {
      announce();
    }
    await save.grantFullVersion();
  }

  @override
  void dispose() {
    _updates.cancel();
    super.dispose();
  }
}
