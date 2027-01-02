import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:glowlapse/features/pro/access_cache.dart';
import 'package:glowlapse/features/pro/pro_deps.dart';
import 'package:glowlapse/features/pro/pro_store.dart';

/// A store that answers at once and can be told what to send. Buying
/// succeeds unless [nextBuy] says otherwise. Also used by the integration
/// tests and the simulator build.
class FakeProStore implements ProStore {
  FakeProStore({this.price = r'$6.99', this.owned = false});

  /// Null plays a store that can't be reached.
  String? price;

  /// Whether this account already bought Pro, for restores.
  bool owned;

  StorePurchaseStatus nextBuy = StorePurchaseStatus.purchased;

  /// How many purchases were acknowledged back to the store.
  int finished = 0;

  final _updates = StreamController<List<StorePurchase>>.broadcast();

  @override
  Stream<List<StorePurchase>> get purchases => _updates.stream;

  @override
  Future<StoreProduct?> product(String id) async =>
      price == null ? null : StoreProduct(id: id, price: price!);

  @override
  Future<void> buy(StoreProduct product) async {
    if (nextBuy == StorePurchaseStatus.purchased) owned = true;
    scheduleMicrotask(() => send(product.id, nextBuy));
  }

  @override
  Future<void> restore() async {
    if (owned) send('com.glowlapse.pro', StorePurchaseStatus.restored);
  }

  @override
  Future<void> sync() async {}

  void send(String productId, StorePurchaseStatus status) => _updates.add([
        StorePurchase(
          productId: productId,
          status: status,
          finish: () async => finished++,
        ),
      ]);
}

class MemoryAccessCache implements AccessCache {
  MemoryAccessCache({this.unlocked = false});

  bool unlocked;

  @override
  Future<bool> read() async => unlocked;

  @override
  Future<void> write({required bool unlocked}) async => this.unlocked = unlocked;
}

/// Pro wired to [store] and [cache], free and reachable by default.
List<Override> fakePro({FakeProStore? store, MemoryAccessCache? cache}) => [
      ProDeps.store.overrideWithValue(store ?? FakeProStore()),
      ProDeps.cache.overrideWithValue(cache ?? MemoryAccessCache()),
    ];
