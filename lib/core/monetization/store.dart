/// The outcome of a purchase, as the store reports it.
enum StoreUpdate { purchased, pending, canceled, error }

/// The app store that sells the Full Version. No member throws: a failure
/// reads as no price, not owned, or an error update.
abstract interface class Store {
  /// Purchase outcomes, including ones that complete after the app restarts.
  Stream<StoreUpdate> get updates;

  /// The store's localized price of the Full Version, or null when the store
  /// cannot sell it.
  Future<String?> price();

  /// Starts a purchase; its outcome arrives on [updates].
  Future<void> buy();

  /// Whether the player owns the Full Version, asked without any prompt.
  Future<bool> ownsFullVersion();

  /// Whether the player owns the Full Version, asked for Restore Purchases.
  /// It may prompt the player to sign in to the store.
  Future<bool> restore();
}
