import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pro_deps.dart';
import 'pro_store.dart';

enum Access { free, pro }

/// What the store is doing for the person right now.
enum ProActivity { idle, buying, restoring }

class ProState {
  const ProState({
    this.access = Access.free,
    this.product,
    this.activity = ProActivity.idle,
    this.problem,
  });

  final Access access;

  /// Null until the store answers, and when it can't be reached.
  final StoreProduct? product;
  final ProActivity activity;

  /// Something to tell the person about the last thing they tried.
  final String? problem;

  bool get isPro => access == Access.pro;

  ProState copyWith({
    Access? access,
    StoreProduct? product,
    ProActivity? activity,
    String? Function()? problem,
  }) =>
      ProState(
        access: access ?? this.access,
        product: product ?? this.product,
        activity: activity ?? this.activity,
        problem: problem == null ? this.problem : problem(),
      );
}

/// The Pro unlock: remembered on the phone, confirmed by the store.
class ProController extends Notifier<ProState> {
  /// How long a restore waits for the store to send back purchases after
  /// it says it is done; the two arrive separately.
  static const restoreWait = Duration(seconds: 2);

  final _ready = Completer<void>();

  /// Completes once the remembered unlock has been read, so a gate asked
  /// right after launch doesn't answer Free for someone who paid.
  Future<void> get ready => _ready.future;

  ProStore get _store => ref.read(ProDeps.store);
  String get _productId => ref.read(ProDeps.offer).productId;

  @override
  ProState build() {
    final updates = _store.purchases.listen(_onPurchases);
    ref.onDispose(updates.cancel);
    Future.microtask(_load);
    return const ProState();
  }

  Future<void> _load() async {
    final unlocked = await ref.read(ProDeps.cache).read();
    if (!ref.mounted) return;
    if (unlocked) state = state.copyWith(access: Access.pro);
    _ready.complete();
    final product = await _store.product(_productId);
    if (!ref.mounted) return;
    if (product != null) state = state.copyWith(product: product);
    await _store.sync();
  }

  Future<void> buy() async {
    final product = state.product;
    if (product == null || state.activity != ProActivity.idle) return;
    state = state.copyWith(activity: ProActivity.buying, problem: () => null);
    try {
      await _store.buy(product);
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(
          activity: ProActivity.idle,
          problem: () => "Couldn't reach the store. Please try again.",
        );
      }
    }
  }

  Future<void> restore() async {
    if (state.activity != ProActivity.idle) return;
    state = state.copyWith(activity: ProActivity.restoring, problem: () => null);
    try {
      await _store.restore();
      await Future<void>.delayed(restoreWait);
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(
          activity: ProActivity.idle,
          problem: () => "Couldn't reach the store. Please try again.",
        );
      }
      return;
    }
    if (!ref.mounted || state.activity != ProActivity.restoring) return;
    state = state.copyWith(
      activity: ProActivity.idle,
      problem: state.isPro
          ? () => null
          : () => 'No Glowlapse Pro purchase found for this account.',
    );
  }

  Future<void> _onPurchases(List<StorePurchase> purchases) async {
    for (final purchase in purchases) {
      if (purchase.productId != _productId) continue;
      switch (purchase.status) {
        case StorePurchaseStatus.purchased || StorePurchaseStatus.restored:
          // Saved before the store is told, so a crash in between can't
          // leave someone who paid without Pro.
          await ref.read(ProDeps.cache).write(unlocked: true);
          if (!ref.mounted) return;
          state = state.copyWith(
            access: Access.pro,
            activity: ProActivity.idle,
            problem: () => null,
          );
        case StorePurchaseStatus.pending:
          state = state.copyWith(
            activity: ProActivity.idle,
            problem: () => 'Your purchase is waiting for approval. '
                'Pro unlocks as soon as it goes through.',
          );
        case StorePurchaseStatus.failed:
          state = state.copyWith(
            activity: ProActivity.idle,
            problem: () => "The purchase didn't go through. "
                "You haven't been charged.",
          );
        case StorePurchaseStatus.cancelled:
          state = state.copyWith(activity: ProActivity.idle, problem: () => null);
      }
      await purchase.finish?.call();
    }
  }
}
