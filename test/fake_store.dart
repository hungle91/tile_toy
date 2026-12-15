import 'dart:async';

import 'package:tile_toy/core/monetization/full_version.dart';
import 'package:tile_toy/core/monetization/store.dart';
import 'package:tile_toy/core/progress/save_service.dart';

/// A store whose answers the test sets. Purchase outcomes are sent with
/// [send].
class FakeStore implements Store {
  final _updates = StreamController<StoreUpdate>();

  String? priceText = r'$2.99';
  bool owned = false;
  int buys = 0;

  void send(StoreUpdate update) => _updates.add(update);

  @override
  Stream<StoreUpdate> get updates => _updates.stream;

  @override
  Future<String?> price() async => priceText;

  @override
  Future<void> buy() async => buys++;

  @override
  Future<bool> ownsFullVersion() async => owned;

  @override
  Future<bool> restore() async => owned;
}

/// A Full Version over a [FakeStore], for tests that only need the app up.
FullVersion fakeFullVersion(SaveService save) =>
    FullVersion(store: FakeStore(), save: save, announce: () {});
