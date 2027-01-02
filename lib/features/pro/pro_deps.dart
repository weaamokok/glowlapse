import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'access_cache.dart';
import 'device_pro_store.dart';
import 'pro_controller.dart';
import 'pro_gate.dart';
import 'pro_offer.dart';
import 'pro_store.dart';

abstract final class ProDeps {
  static final offer = Provider<ProOffer>(
    (ref) => const ProOffer(),
    name: 'proOffer',
  );

  static final store = Provider<ProStore>(
    (ref) => DeviceProStore(),
    name: 'proStore',
  );

  static final cache = Provider<AccessCache>(
    (ref) => PreferencesAccessCache(),
    name: 'proCache',
  );

  static final pro = NotifierProvider<ProController, ProState>(
    ProController.new,
    name: 'pro',
  );

  static final gate = Provider<ProGate>(
    (ref) => ProGate(
      access: ref.watch(pro.select((state) => state.access)),
      offer: ref.watch(offer),
    ),
    name: 'proGate',
  );
}
