/// The phone's store, reduced to what Pro needs, so the rules can be
/// tested without one.
abstract interface class ProStore {
  /// Every purchase update the store sends: new ones, restored ones, and
  /// on Android the ones already owned once [sync] asks for them.
  Stream<List<StorePurchase>> get purchases;

  /// The product with its price as the store shows it, or null when the
  /// store can't be reached.
  Future<StoreProduct?> product(String id);

  Future<void> buy(StoreProduct product);

  /// Asks the store to send back what this account already owns.
  Future<void> restore();

  /// Quietly re-reads owned purchases at launch, where the store can do
  /// that without asking anything (Android). Does nothing elsewhere.
  Future<void> sync();
}

class StoreProduct {
  const StoreProduct({required this.id, required this.price});

  final String id;

  /// Localized by the store, such as "$6.99" or "٢٤٫٩٩ ر.س". Never built
  /// or reformatted here.
  final String price;
}

enum StorePurchaseStatus { pending, purchased, restored, failed, cancelled }

class StorePurchase {
  const StorePurchase({
    required this.productId,
    required this.status,
    this.error,
    this.finish,
  });

  final String productId;
  final StorePurchaseStatus status;
  final String? error;

  /// Tells the store the purchase was delivered; null when it needs no
  /// answer. Until it is called, iOS keeps re-sending the purchase and
  /// Android refunds it after three days.
  final Future<void> Function()? finish;
}
