import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

import '../config.dart';
import 'store.dart';

/// [Store] over the in_app_purchase plugin, with StoreKit 2 on iOS.
///
/// The plugin's restorePurchases() is not used: on Android it reports pending
/// purchases as restored and hides billing errors behind an empty list, and
/// on iOS its result can arrive after its Future completes.
class InAppPurchaseStore implements Store {
  /// Listens to the plugin at once, so purchases from an earlier run that
  /// complete at launch are not missed.
  InAppPurchaseStore() {
    _plugin.purchaseStream.listen(_onPurchases);
  }

  static const _id = AppConfig.fullVersionProductId;

  final _plugin = InAppPurchase.instance;
  final _updates = StreamController<StoreUpdate>();
  ProductDetails? _product;

  bool get _iOS => defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Stream<StoreUpdate> get updates => _updates.stream;

  void _onPurchases(List<PurchaseDetails> purchases) {
    for (final purchase in purchases) {
      final update = switch (purchase.status) {
        PurchaseStatus.purchased ||
        PurchaseStatus.restored => StoreUpdate.purchased,
        PurchaseStatus.pending => StoreUpdate.pending,
        PurchaseStatus.canceled => StoreUpdate.canceled,
        PurchaseStatus.error => StoreUpdate.error,
      };
      // Canceled and error events on Android can carry an empty product id.
      if (update == StoreUpdate.purchased || update == StoreUpdate.pending) {
        if (purchase.productID != _id) continue;
      }
      // On Android a pending purchase is also pending completion; completing
      // it would fail, so only owned ones are completed.
      if (update == StoreUpdate.purchased) _complete(purchase);
      _updates.add(update);
    }
  }

  /// Finishes the transaction; on Android it acknowledges the purchase, which
  /// Play refunds when left unacknowledged for 3 days.
  Future<void> _complete(PurchaseDetails purchase) async {
    if (!purchase.pendingCompletePurchase) return;
    try {
      await _plugin.completePurchase(purchase);
    } on Exception catch (error, stack) {
      // The next launch check tries again.
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack, library: 'store'),
      );
    }
  }

  Future<ProductDetails?> _details() async {
    if (_product case final product?) return product;
    try {
      if (!await _plugin.isAvailable()) return null;
      final response = await _plugin.queryProductDetails({_id});
      return _product = response.productDetails
          .where((product) => product.id == _id)
          .firstOrNull;
    } on Exception {
      return null;
    }
  }

  @override
  Future<String?> price() async => (await _details())?.price;

  @override
  Future<void> buy() async {
    final product = await _details();
    if (product == null) return _updates.add(StoreUpdate.error);
    try {
      final started = await _plugin.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
      if (!started) _updates.add(StoreUpdate.error);
    } on Exception {
      // StoreKit 2 throws purchase errors instead of sending them.
      _updates.add(StoreUpdate.error);
    }
  }

  @override
  Future<bool> ownsFullVersion() async {
    try {
      if (_iOS) {
        final entitlements = await SK2Transaction.currentEntitlements();
        return entitlements.any((transaction) => transaction.productId == _id);
      }
      if (!await _plugin.isAvailable()) return false;
      final response = await _plugin
          .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
          .queryPastPurchases();
      final owned = response.pastPurchases.where(
        (purchase) =>
            purchase.productID == _id &&
            purchase.status == PurchaseStatus.purchased,
      );
      owned.forEach(_complete);
      return owned.isNotEmpty;
    } on Exception {
      return false;
    }
  }

  @override
  Future<bool> restore() async {
    if (_iOS) {
      try {
        // Shows the Apple ID sign-in; meant only for a restore the player
        // asks for.
        await _plugin
            .getPlatformAddition<InAppPurchaseStoreKitPlatformAddition>()
            .sync();
      } on Exception {
        return false;
      }
    }
    return ownsFullVersion();
  }
}
