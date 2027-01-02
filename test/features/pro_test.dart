import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glowlapse/features/pro/pro_controller.dart';
import 'package:glowlapse/features/pro/pro_deps.dart';
import 'package:glowlapse/features/pro/pro_gate.dart';
import 'package:glowlapse/features/pro/pro_offer.dart';
import 'package:glowlapse/features/pro/pro_store.dart';

import '../support/fake_pro_store.dart';

void main() {
  late FakeProStore store;
  late MemoryAccessCache cache;
  late ProviderContainer container;

  ProviderContainer start() {
    container = ProviderContainer(overrides: fakePro(store: store, cache: cache));
    addTearDown(container.dispose);
    container.listen(ProDeps.pro, (_, _) {});
    return container;
  }

  ProState state() => container.read(ProDeps.pro);
  ProController pro() => container.read(ProDeps.pro.notifier);

  setUp(() {
    store = FakeProStore();
    cache = MemoryAccessCache();
  });

  test('someone who paid is Pro at launch, before the store answers', () async {
    cache.unlocked = true;
    store.price = null;
    start();
    await pro().ready;
    expect(state().isPro, isTrue);
  });

  test('buying unlocks Pro, remembers it, and tells the store', () async {
    start();
    await pumpEventQueue();
    await pro().buy();
    await pumpEventQueue();

    expect(state().isPro, isTrue);
    expect(cache.unlocked, isTrue);
    expect(store.finished, 1);
  });

  test('a failed purchase stays free and says nothing was charged', () async {
    store.nextBuy = StorePurchaseStatus.failed;
    start();
    await pumpEventQueue();
    await pro().buy();
    await pumpEventQueue();

    expect(state().isPro, isFalse);
    expect(cache.unlocked, isFalse);
    expect(state().problem, contains("haven't been charged"));
    expect(state().activity, ProActivity.idle);
    // Still acknowledged, or the store keeps sending it.
    expect(store.finished, 1);
  });

  test('cancelling stays free without an error', () async {
    store.nextBuy = StorePurchaseStatus.cancelled;
    start();
    await pumpEventQueue();
    await pro().buy();
    await pumpEventQueue();

    expect(state().isPro, isFalse);
    expect(state().problem, isNull);
    expect(state().activity, ProActivity.idle);
  });

  test('a purchase of some other product unlocks nothing', () async {
    start();
    await pumpEventQueue();
    store.send('com.glowlapse.something_else', StorePurchaseStatus.purchased);
    await pumpEventQueue();
    expect(state().isPro, isFalse);
  });

  test('restoring brings Pro back for an account that bought it', () {
    fakeAsync((async) {
      store.owned = true;
      start();
      async.flushMicrotasks();
      pro().restore();
      async.elapse(ProController.restoreWait);

      expect(state().isPro, isTrue);
      expect(state().problem, isNull);
      expect(state().activity, ProActivity.idle);
    });
  });

  test('restoring with nothing bought says so', () {
    fakeAsync((async) {
      start();
      async.flushMicrotasks();
      pro().restore();
      async.elapse(ProController.restoreWait);

      expect(state().isPro, isFalse);
      expect(state().problem, contains('No Glowlapse Pro purchase'));
      expect(state().activity, ProActivity.idle);
    });
  });

  test('buying waits for the price, so nothing is sold unpriced', () async {
    store.price = null;
    start();
    await pumpEventQueue();
    await pro().buy();
    expect(state().activity, ProActivity.idle);
    expect(store.owned, isFalse);
  });

  group('gate', () {
    const offer = ProOffer(freeAlbums: 2);

    test('free keeps two albums, Pro any number', () {
      const free = ProGate(access: Access.free, offer: offer);
      const paid = ProGate(access: Access.pro, offer: offer);
      expect(free.canAddAlbum(1), isTrue);
      expect(free.canAddAlbum(2), isFalse);
      expect(paid.canAddAlbum(40), isTrue);
    });

    test('only free videos carry the mark', () {
      expect(const ProGate(access: Access.free, offer: offer).marksVideos, isTrue);
      expect(const ProGate(access: Access.pro, offer: offer).marksVideos, isFalse);
    });
  });
}
