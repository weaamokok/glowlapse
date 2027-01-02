import 'dart:io';

import 'package:in_app_purchase/in_app_purchase.dart';

import 'pro_store.dart';

/// [ProStore] on the App Store and Google Play.
class DeviceProStore implements ProStore {
  DeviceProStore([InAppPurchase? store]) : _store = store ?? InAppPurchase.instance;

  final InAppPurchase _store;
  final _details = <String, ProductDetails>{};

  @override
  Stream<List<StorePurchase>> get purchases => _store.purchaseStream.map(
        (updates) => [
          for (final update in updates)
            StorePurchase(
              productId: update.productID,
              status: switch (update.status) {
                PurchaseStatus.pending => StorePurchaseStatus.pending,
                PurchaseStatus.purchased => StorePurchaseStatus.purchased,
                PurchaseStatus.restored => StorePurchaseStatus.restored,
                PurchaseStatus.error => StorePurchaseStatus.failed,
                PurchaseStatus.canceled => StorePurchaseStatus.cancelled,
              },
              error: update.error?.message,
              finish: update.pendingCompletePurchase
                  ? () => _store.completePurchase(update)
                  : null,
            ),
        ],
      );

  @override
  Future<StoreProduct?> product(String id) async {
    try {
      if (!await _store.isAvailable()) return null;
      final response = await _store.queryProductDetails({id});
      final details = response.productDetails
          .where((product) => product.id == id)
          .firstOrNull;
      if (details == null) return null;
      _details[id] = details;
      return StoreProduct(id: id, price: details.price);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> buy(StoreProduct product) async {
    final details = _details[product.id];
    if (details == null) throw StateError('Load ${product.id} before buying it');
    await _store.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: details),
    );
  }

  @override
  Future<void> restore() => _store.restorePurchases();

  @override
  Future<void> sync() async {
    // On iOS a restore can ask for the Apple ID password, so it only runs
    // when the person taps Restore.
    if (Platform.isAndroid) await _store.restorePurchases();
  }
}
