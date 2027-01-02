import 'pro_controller.dart';
import 'pro_offer.dart';

/// Every answer to "is this part of Pro?", in one place.
class ProGate {
  const ProGate({required this.access, required this.offer});

  final Access access;
  final ProOffer offer;

  bool get isPro => access == Access.pro;

  /// Whether one more album fits next to the [existing] ones.
  bool canAddAlbum(int existing) => isPro || existing < offer.freeAlbums;

  /// Free videos carry the Glowlapse mark.
  bool get marksVideos => !isPro;
}
